import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};
const respond = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: cors });
const clean = (v: unknown, max: number) =>
  typeof v === "string" ? v.trim().slice(0, max) : "";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (!["GET", "POST"].includes(req.method)) return respond(405, { error: "method_not_allowed" });

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceKey) return respond(503, { error: "support_temporarily_unavailable" });

  const authHeader = req.headers.get("Authorization") || "";
  if (!authHeader.startsWith("Bearer ")) return respond(401, { error: "sign_in_required" });
  const token = authHeader.slice(7);
  const authClient = createClient(url, anonKey, { auth: { persistSession: false }, global: { headers: { Authorization: authHeader } } });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) return respond(401, { error: "invalid_session" });
  const userId = authData.user.id;
  const db = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

  const { data: profile } = await db.from("profiles").select("role").eq("id", userId).maybeSingle();
  const role = profile?.role || "customer";
  const staff = role === "support" || role === "admin";

  if (req.method === "GET") {
    const ticketId = new URL(req.url).searchParams.get("ticket_id");
    if (ticketId) {
      const { data: ticket, error } = await db.from("support_tickets").select("id,ticket_number,subject,category,status,priority,created_at,updated_at,user_id").eq("id", ticketId).maybeSingle();
      if (error) return respond(500, { error: "ticket_lookup_failed" });
      if (!ticket || (!staff && ticket.user_id !== userId)) return respond(404, { error: "ticket_not_found" });
      const { data: messages, error: messageError } = await db.from("support_messages").select("id,author_id,is_staff_reply,body,created_at").eq("ticket_id", ticketId).order("created_at", { ascending: true });
      if (messageError) return respond(500, { error: "message_lookup_failed" });
      return respond(200, { ticket, messages: messages || [] });
    }
    let query = db.from("support_tickets").select("id,ticket_number,subject,category,status,priority,created_at,updated_at,user_id").order("created_at", { ascending: false }).limit(50);
    if (!staff) query = query.eq("user_id", userId);
    const { data, error } = await query;
    if (error) return respond(500, { error: "ticket_list_failed" });
    return respond(200, { tickets: data || [] });
  }

  let payload: Record<string, unknown>;
  try { payload = await req.json(); } catch { return respond(400, { error: "invalid_json" }); }
  const action = clean(payload.action, 24);

  if (action === "create") {
    const subject = clean(payload.subject, 120);
    const category = clean(payload.category, 40) || "general";
    const body = clean(payload.body, 3000);
    if (subject.length < 3 || body.length < 5) return respond(400, { error: "subject_and_message_required" });
    const { count } = await db.from("support_tickets").select("id", { count: "exact", head: true }).eq("user_id", userId).gte("created_at", new Date(Date.now() - 10 * 60 * 1000).toISOString());
    if ((count || 0) >= 3) return respond(429, { error: "ticket_rate_limit" });
    const ticketNumber = "FL-" + new Date().toISOString().slice(0,10).replaceAll("-","") + "-" + crypto.randomUUID().slice(0,6).toUpperCase();
    const { data: ticket, error } = await db.from("support_tickets").insert({ ticket_number: ticketNumber, user_id: userId, subject, category, priority: category === "payment" ? "high" : "normal" }).select("id,ticket_number,subject,category,status,priority,created_at").single();
    if (error || !ticket) return respond(500, { error: "ticket_create_failed" });
    const { error: messageError } = await db.from("support_messages").insert({ ticket_id: ticket.id, author_id: userId, is_staff_reply: false, body });
    if (messageError) {
      await db.from("support_tickets").delete().eq("id", ticket.id).eq("user_id", userId);
      return respond(500, { error: "ticket_message_create_failed" });
    }
    return respond(201, { ticket });
  }

  if (action === "reply") {
    const ticketId = clean(payload.ticket_id, 64);
    const body = clean(payload.body, 3000);
    if (!ticketId || body.length < 1) return respond(400, { error: "ticket_and_message_required" });
    const { data: ticket } = await db.from("support_tickets").select("id,user_id,status").eq("id", ticketId).maybeSingle();
    if (!ticket || (!staff && ticket.user_id !== userId)) return respond(404, { error: "ticket_not_found" });
    if (["resolved", "closed"].includes(ticket.status)) return respond(409, { error: "ticket_closed" });
    const { error: insertError } = await db.from("support_messages").insert({ ticket_id: ticketId, author_id: userId, is_staff_reply: staff, body });
    if (insertError) return respond(500, { error: "reply_failed" });
    const nextStatus = staff ? "waiting_customer" : "in_progress";
    await db.from("support_tickets").update({ status: nextStatus }).eq("id", ticketId);
    if (staff) {
      await db.from("notifications").insert({ user_id: ticket.user_id, title: "رد جديد من خدمة FLOUSY", body: "فريق الدعم أرسل رداً على تذكرتك " + ticketId.slice(0,8), kind: "support" });
    }
    return respond(201, { success: true, status: nextStatus });
  }

  if (action === "resolve") {
    const ticketId = clean(payload.ticket_id, 64);
    if (!ticketId) return respond(400, { error: "ticket_required" });
    const { data: ticket } = await db.from("support_tickets").select("id,user_id,status").eq("id", ticketId).maybeSingle();
    if (!ticket || (!staff && ticket.user_id !== userId)) return respond(404, { error: "ticket_not_found" });
    if (!staff && !["in_progress", "waiting_customer"].includes(ticket.status)) return respond(409, { error: "ticket_cannot_be_closed" });
    const { error } = await db.from("support_tickets").update({ status: staff ? "resolved" : "closed" }).eq("id", ticketId);
    if (error) return respond(500, { error: "ticket_close_failed" });
    return respond(200, { success: true, status: staff ? "resolved" : "closed" });
  }

  return respond(400, { error: "unknown_action" });
});
