(() => {
  "use strict";
  const SUPABASE_URL = "https://wgsbpgctdxuvyewochjp.supabase.co";
  const SUPABASE_KEY = "sb_publishable_ox3cUDLlqfWtf5C3XVVn2Q_ZPS32h28";
  const client = window.supabase?.createClient(SUPABASE_URL, SUPABASE_KEY, { auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true } });
  const $ = (id) => document.getElementById(id);
  if (!client) { if ($("supportAuthStatus")) $("supportAuthStatus").textContent = "تعذر تحميل خدمة الحسابات. حاول تحديث الصفحة."; return; }
  let session = null, currentTicket = null, staffMode = false;
  const status = (msg, kind = "") => { const el = $("supportAuthStatus"); el.textContent = msg; el.className = "support-auth-status " + kind; };
  const esc = (v) => String(v ?? "").replace(/[&<>"']/g, c => ({ "&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;" }[c]));
  const call = async (method, body, query = "") => {
    const response = await fetch(SUPABASE_URL + "/functions/v1/support-api" + query, {
      method,
      headers: { "Content-Type": "application/json", "apikey": SUPABASE_KEY, "Authorization": "Bearer " + session.access_token },
      ...(body === undefined ? {} : { body: JSON.stringify(body) })
    });
    const data = await response.json().catch(() => ({}));
    if (!response.ok) throw new Error(data.error || "support_request_failed");
    return data;
  };
  async function refreshTickets() {
    if (!session) { $("ticketsList").innerHTML = '<div class="empty-state"><strong>سجّل الدخول لعرض تذاكرك</strong></div>'; return; }
    try {
      const result = await call("GET");
      $("ticketsList").innerHTML = (result.tickets || []).length ? result.tickets.map(t => `
        <div class="support-ticket-row">
          <button type="button" data-open-ticket="${esc(t.id)}"><strong>${esc(t.ticket_number)} · ${esc(t.subject)}</strong><small>${esc(t.category)} · ${esc(t.status)} · ${new Date(t.created_at).toLocaleString("ar-EG")}</small></button>
          <span class="order-state">${esc(t.priority)}</span>
        </div>`).join("") : '<div class="empty-state"><strong>لا توجد تذاكر بعد</strong><small>عند إرسال طلب دعم سيظهر هنا.</small></div>';
    } catch (e) { status("تعذر تحميل التذاكر: " + (e.message || "خطأ اتصال"), "error"); }
  }
  async function openTicket(id) {
    try {
      const result = await call("GET", undefined, "?ticket_id=" + encodeURIComponent(id));
      currentTicket = result.ticket;
      const thread = document.createElement("div");
      thread.className = "support-thread";
      thread.innerHTML = `<h3>${esc(currentTicket.ticket_number)} · ${esc(currentTicket.subject)}</h3>
        <div>${(result.messages || []).map(m => `<div class="support-message ${m.is_staff_reply ? "staff" : ""}">${esc(m.body)}<small>${m.is_staff_reply ? "فريق FLOUSY" : "أنت"} · ${new Date(m.created_at).toLocaleString("ar-EG")}</small></div>`).join("")}</div>
        ${["resolved","closed"].includes(currentTicket.status) ? "<p>تم إغلاق هذه التذكرة.</p>" : `<form class="support-reply-form" id="supportReplyForm"><textarea id="supportReplyText" required maxlength="3000" placeholder="اكتب ردك أو أضف تفاصيل..."></textarea><button class="btn btn-primary" type="submit">إرسال الرد</button></form>`}`;
      $("ticketsList").append(thread);
      thread.scrollIntoView({ behavior: "smooth", block: "nearest" });
      const form = $("supportReplyForm");
      if (form) form.addEventListener("submit", async e => {
        e.preventDefault();
        const body = $("supportReplyText").value.trim();
        if (!body) return;
        try { await call("POST", { action: "reply", ticket_id: id, body }); status("تم إرسال الرد بأمان.", "success"); await refreshTickets(); await openTicket(id); }
        catch (err) { status("لم نتمكن من إرسال الرد. " + (err.message || ""), "error"); }
      });
    } catch (e) { status("تعذر فتح المحادثة.", "error"); }
  }
  async function setSession(next) {
    session = next;
    const signed = !!session;
    $("supportAuthForm").hidden = signed;
    $("supportSignedInActions").hidden = !signed;
    $("supportAuthTitle").textContent = signed ? "حسابك متصل بخدمة الدعم" : "ادخل حسابك للتواصل مع فريق الدعم";
    $("supportAuthHint").textContent = signed ? "يمكنك إرسال تذكرة ومتابعة ردود فريق FLOUSY من أي جهاز." : "تذاكرك محفوظة بأمان في حسابك ويمكنك متابعة الردود من أي جهاز.";
    $("supportSignedInAs").textContent = session?.user?.email || "";
    if (signed) { status("تم تسجيل الدخول. يمكنك الآن التواصل مع الدعم.", "success"); await refreshTickets(); }
    else { status("يمكنك إنشاء حساب مجاني أو تسجيل الدخول."); currentTicket = null; await refreshTickets(); }
  }
  $("supportAuthForm").addEventListener("submit", async e => {
    e.preventDefault();
    const email = $("supportAuthEmail").value.trim(), password = $("supportAuthPassword").value;
    try {
      const { data, error } = await client.auth.signInWithPassword({ email, password });
      if (error) throw error;
      await setSession(data.session);
    } catch (err) { status(err.message || "تعذر تسجيل الدخول.", "error"); }
  });
  $("supportSignUp").addEventListener("click", async () => {
    const email = $("supportAuthEmail").value.trim(), password = $("supportAuthPassword").value;
    if (!email || password.length < 8) { status("أدخل البريد وكلمة مرور من 8 أحرف على الأقل.", "error"); return; }
    try {
      const { data, error } = await client.auth.signUp({ email, password, options: { data: { display_name: email.split("@")[0] }, emailRedirectTo: window.location.origin } });
      if (error) throw error;
      if (data.session) await setSession(data.session);
      else status("أرسلنا رسالة تأكيد إلى بريدك. افتحها لتفعيل الحساب ثم سجّل الدخول.", "success");
    } catch (err) { status(err.message || "تعذر إنشاء الحساب.", "error"); }
  });
  $("supportSignOut").addEventListener("click", async () => { await client.auth.signOut(); await setSession(null); });
  $("supportForm").addEventListener("submit", async e => {
    e.preventDefault(); e.stopImmediatePropagation();
    if (!session) { status("سجّل الدخول أولاً حتى نربط التذكرة بحسابك.", "error"); $("supportAuthEmail").focus(); return; }
    const subject = $("supportTitle").value.trim(), body = $("supportMessage").value.trim();
    if (subject.length < 3 || body.length < 5) { status("اكتب عنواناً وتفاصيل أوضح.", "error"); return; }
    const topic = $("supportTopic").value;
    const category = /دفع|استرداد|خصم/.test(topic + " " + subject) ? "payment" : /حساب/.test(topic) ? "account" : /شحن/.test(topic) ? "fulfillment" : "general";
    try {
      const result = await call("POST", { action: "create", subject, category, body });
      $("supportForm").reset();
      status("تم إنشاء التذكرة " + result.ticket.ticket_number + ". سيظهر رد فريق الدعم هنا.", "success");
      await refreshTickets();
    } catch (err) { status(err.message || "تعذر إرسال التذكرة. حاول مرة أخرى.", "error"); }
  }, true);
  $("ticketsList").addEventListener("click", e => { const b = e.target.closest("[data-open-ticket]"); if (b) openTicket(b.dataset.openTicket); });
  client.auth.getSession().then(({ data }) => setSession(data.session));
  client.auth.onAuthStateChange((_event, next) => { session = next; });
})();