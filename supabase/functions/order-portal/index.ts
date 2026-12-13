import { createClient } from "npm:@supabase/supabase-js@2";
const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const secretKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ?? ""; } catch { return ""; } })();
if (!supabaseUrl || !secretKey) throw new Error("Missing Supabase server credentials");
const db = createClient(supabaseUrl, secretKey, { auth: { persistSession: false, autoRefreshToken: false } });
const allowedOrigin = "https://uskovmaxim12-stack.github.io";
const corsHeaders = { "Access-Control-Allow-Origin": allowedOrigin, "Access-Control-Allow-Headers": "content-type, apikey", "Access-Control-Allow-Methods": "POST, OPTIONS", "Vary": "Origin" };
async function sha256(value: string): Promise<string> {
 const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
 return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}
Deno.serve(async (req: Request) => {
 if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
 if (req.method !== "POST") return Response.json({ error: "Method not allowed" }, { status: 405, headers: corsHeaders });
 const origin = req.headers.get("origin");
 if (origin && origin !== allowedOrigin) return Response.json({ error: "Forbidden" }, { status: 403, headers: corsHeaders });
 try {
  const raw = await req.text();
  if (raw.length > 2048) return Response.json({ error: "Invalid request" }, { status: 413, headers: corsHeaders });
  const body = JSON.parse(raw);
  const token = typeof body?.token === "string" ? body.token : "";
  if (!/^[a-f0-9]{64}$/.test(token)) return Response.json({ error: "Ссылка недействительна или срок её действия истёк." }, { status: 404, headers: corsHeaders });
  const tokenHash = await sha256(token);
  const { data, error } = await db.from("orders").select("pipeline_status, preview_url, delivery_url, deadline_at, service, client_message, created_at, client_access_expires_at").eq("client_token_hash", tokenHash).gt("client_access_expires_at", new Date().toISOString()).maybeSingle();
  if (error) { console.error("order portal lookup failed", error.code); return Response.json({ error: "Не удалось загрузить статус заказа. Попробуйте позже." }, { status: 503, headers: corsHeaders }); }
  if (!data) return Response.json({ error: "Заказ не найден или срок ссылки истёк." }, { status: 404, headers: corsHeaders });
  return Response.json({ pipeline_status: data.pipeline_status, preview_url: data.preview_url, delivery_url: data.delivery_url, deadline_at: data.deadline_at, service: data.service, message: data.client_message, created_at: data.created_at }, { status: 200, headers: { ...corsHeaders, "Cache-Control": "no-store" } });
 } catch { return Response.json({ error: "Некорректный запрос." }, { status: 400, headers: corsHeaders }); }
});