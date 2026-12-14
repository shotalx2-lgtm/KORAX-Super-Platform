(() => {
  "use strict";
  const URL = "https://wgsbpgctdxuvyewochjp.supabase.co";
  const KEY = "sb_publishable_ox3cUDLlqfWtf5C3XVVn2Q_ZPS32h28";
  const client = window.supabase?.createClient(URL, KEY, { auth: { persistSession: true, autoRefreshToken: true } });
  const $ = id => document.getElementById(id);
  const form = $("chatForm"), input = $("chatInput"), box = $("chatMessages");
  if (!form || !client) return;
  const history = [];
  let busy = false;
  const add = (text, who, pending = false) => {
    const el = document.createElement("div");
    el.className = "chat-message " + who + (pending ? " pending" : "");
    el.textContent = text;
    box.appendChild(el); box.scrollTop = box.scrollHeight;
    return el;
  };
  async function send(text) {
    if (busy || !text.trim()) return;
    const { data } = await client.auth.getSession();
    const session = data.session;
    if (!session) { add("سجّل الدخول أولاً من قسم خدمة العملاء حتى نتمكن من حماية المحادثة.", "bot"); return; }
    busy = true; form.querySelector("button").disabled = true;
    add(text, "user"); history.push({ role: "user", text });
    const wait = add("بفكر في سؤالك...", "bot", true);
    try {
      const res = await fetch(URL + "/functions/v1/ai-support", {
        method: "POST",
        headers: { "Content-Type": "application/json", "apikey": KEY, "Authorization": "Bearer " + session.access_token },
        body: JSON.stringify({ messages: history.slice(-12) })
      });
      const data = await res.json().catch(() => ({}));
      wait.remove();
      if (!res.ok) {
        const message = data.error === "ai_not_configured" ? "المساعد الذكي جاهز برمجياً، لكن يلزم إضافة مفتاح Gemini السري على الخادم قبل تشغيله." :
          data.error === "rate_limit_reached" ? "وصلت للحد المؤقت للرسائل. انتظر دقيقة ثم حاول." :
          "حصل عطل مؤقت. جرّب مرة أخرى أو افتح تذكرة لفريق الدعم.";
        add(message, "bot"); return;
      }
      history.push({ role: "assistant", text: data.answer });
      add(data.answer, "bot");
    } catch { wait.remove(); add("تعذر الاتصال الآن. افتح تذكرة إذا كانت المشكلة عاجلة.", "bot"); }
    finally { busy = false; form.querySelector("button").disabled = false; input.focus(); }
  }
  form.addEventListener("submit", e => { e.preventDefault(); const v = input.value.trim(); if (!v) return; input.value = ""; send(v); });
  document.querySelectorAll("[data-question]").forEach(b => b.addEventListener("click", () => send(b.dataset.question)));
})();