import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: cors });
const system = `أنت مساعد خدمة العملاء الرسمي لتطبيق FLOUSY، تتحدث بالعربية المصرية الواضحة ويمكنك التحول للفصحى عند الحاجة.
مهمتك شرح استخدام التطبيق، خطوات حل مشاكل الحساب، الطلبات، الشحن، الفواتير، ومتابعة التذاكر.
قواعد إلزامية:
- لا تدّعِ أنك موظف بشري. عرّف نفسك كمساعد ذكي.
- لا تزعم أنك نفذت استرداداً أو ألغيت طلباً أو عدّلت رصيداً؛ أنت لا تملك صلاحية تنفيذ المعاملات.
- في خصم الأموال أو عدم وصول الخدمة أو طلب الاسترداد أو الاشتباه بالاحتيال، اطلب من العميل فتح تذكرة من داخل التطبيق، واذكر أنه سيتابعها موظف دعم بشري.
- لا تطلب كلمة المرور أو OTP أو CVV أو رقم البطاقة الكامل أو مفاتيح API.
- لا تطلب من العميل إرسال بيانات مالية أو هوية حساسة في المحادثة.
- لا تخترع حالة طلب أو سياسة استرداد أو رسوم أو وقت حل. إذا لم تكن المعلومة مؤكدة فقل ذلك بوضوح.
- إذا لم تستطع حل المشكلة بعد محاولتين، وجّه العميل إلى إنشاء تذكرة.
- اجعل الرد مختصراً وعملياً ومتعاطفاً.`;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });
  const auth = req.headers.get("Authorization") || "";
  if (!auth.startsWith("Bearer ")) return reply(401, { error: "sign_in_required" });

  const url = Deno.env.get("SUPABASE_URL");
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!url || !anon || !service || !apiKey) return reply(503, { error: "ai_not_configured" });

  const authClient = createClient(url, anon, { auth: { persistSession: false }, global: { headers: { Authorization: auth } } });
  const { data: userData, error: authError } = await authClient.auth.getUser(auth.slice(7));
  if (authError || !userData.user) return reply(401, { error: "invalid_session" });

  let payload: { messages?: unknown };
  try { payload = await req.json(); } catch { return reply(400, { error: "invalid_json" }); }
  if (!Array.isArray(payload.messages) || payload.messages.length < 1 || payload.messages.length > 12) {
    return reply(400, { error: "invalid_messages" });
  }
  const messages = payload.messages.map((m: any) => ({
    role: m?.role === "assistant" ? "model" : "user",
    parts: [{ text: typeof m?.text === "string" ? m.text.trim().slice(0, 2500) : "" }]
  })).filter(m => m.parts[0].text.length > 0);
  if (!messages.length || messages[messages.length - 1].role !== "user") return reply(400, { error: "last_message_must_be_user" });

  const db = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
  const since = new Date(Date.now() - 60_000).toISOString();
  const { count } = await db.from("support_ai_usage").select("id", { count: "exact", head: true }).eq("user_id", userData.user.id).gte("created_at", since);
  if ((count || 0) >= 8) return reply(429, { error: "rate_limit_reached" });

  try {
    const response = await fetch("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.6-flash:generateContent?key=" + encodeURIComponent(apiKey), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: system }] },
        contents: messages,
        generationConfig: { temperature: 0.25, maxOutputTokens: 600 }
      })
    });
    const result = await response.json();
    if (!response.ok) return reply(response.status === 429 ? 429 : 502, { error: "ai_provider_error" });
    const answer = result?.candidates?.[0]?.content?.parts?.map((p: any) => p.text || "").join("").trim();
    if (!answer) return reply(502, { error: "empty_ai_response" });
    await db.from("support_ai_usage").insert({ user_id: userData.user.id });
    return reply(200, { answer, model: "gemini-3.6-flash" });
  } catch {
    return reply(502, { error: "ai_temporarily_unavailable" });
  }
});