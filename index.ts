// Supabase Edge Function: translate({ text, from, to }) -> { text, detected }
// Only signed-in users may call it. Uses the Google Cloud Translation API (v2).
import { createClient } from "jsr:@supabase/supabase-js@2";

const MAX_CHARS = 5000;
const LANG_RE = /^[A-Za-z]{2,3}(-[A-Za-z]{2,4})?$/;
const LANG_FIX: Record<string, string> = { "zh-cn": "zh-CN", "zh-tw": "zh-TW" };
const fixLang = (c: string) => LANG_FIX[c.toLowerCase()] ?? c;

function clientKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === "string" && k) return k;
  } catch { /* use the legacy key below */ }
  return Deno.env.get("SUPABASE_ANON_KEY") ?? "";
}

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // The anon key is also a valid JWT, so check that a real user is signed in.
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    clientKey(),
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return json({ error: "Please sign in first." }, 401);

  let body: { text?: unknown; from?: unknown; to?: unknown };
  try { body = await req.json(); } catch { return json({ error: "Invalid request." }, 400); }

  const text = typeof body.text === "string" ? body.text.trim() : "";
  if (!text) return json({ error: "Text is empty." }, 400);
  if (text.length > MAX_CHARS) return json({ error: `Text is too long (max ${MAX_CHARS} characters).` }, 400);
  if (typeof body.to !== "string" || !LANG_RE.test(body.to)) return json({ error: "Invalid target language." }, 400);

  const params = new URLSearchParams({ q: text, target: fixLang(body.to), format: "text" });
  if (typeof body.from === "string" && body.from !== "auto") {
    if (!LANG_RE.test(body.from)) return json({ error: "Invalid source language." }, 400);
    params.set("source", fixLang(body.from));
  }

  const key = Deno.env.get("GOOGLE_TRANSLATE_API_KEY");
  if (!key) return json({ error: "Translation is not configured." }, 500);

  try {
    const r = await fetch(`https://translation.googleapis.com/language/translate/v2?key=${key}`, {
      method: "POST",
      body: params,
    });
    if (!r.ok) return json({ error: "Translation failed. Please try again." }, 502);
    const t = (await r.json())?.data?.translations?.[0];
    return json({ text: t?.translatedText ?? "", detected: t?.detectedSourceLanguage ?? null });
  } catch {
    return json({ error: "Translation failed. Please try again." }, 502);
  }
});
