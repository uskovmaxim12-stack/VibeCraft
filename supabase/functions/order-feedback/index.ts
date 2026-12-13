import { createClient } from "npm:@supabase/supabase-js@2";
const url = Deno.env.get("SUPABASE_URL") ?? "";
const secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ?? ""; } catch { return ""; } })();
if (!url || !secret) throw new Error("Missing Supabase server credentials");
const db = createClient(url, secret, { auth: { persistSession: false, autoRefreshToken: false } });
const allowedOrigin = "https://uskovmaxim12-stack.github.io";
const cors = { "Access-Control-Allow-Origin": allowedOrigin, "Access-Control-Allow-Headers": "content-type, apikey", "Access-Control-Allow-Methods": "POST, OPTIONS", "Vary": "Origin" };
async function hash(value: string) {
 const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
 return Array.from(new Uint8Array(digest)).map(b => b.toString(16).padStart(2,"0")).join("");
}
Deno.serve(async req => {
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 if(req.method!=="POST") return Response.json({error:"Method not allowed"},{status:405,headers:cors});
 const origin=req.headers.get("origin");
 if(origin&&origin!==allowedOrigin) return Response.json({error:"Forbidden"},{status:403,headers:cors});
 try{
  const raw=await req.text(); if(raw.length>4096) return Response.json({error:"Invalid request"},{status:413,headers:cors});
  const body=JSON.parse(raw);
  const token=typeof body?.token==="string"?body.token:"";
  const message=typeof body?.message==="string"?body.message.trim():"";
  if(!/^[a-f0-9]{64}$/.test(token)||message.length<10||message.length>2000) return Response.json({error:"Проверьте ссылку и текст ответа (10–2000 символов)."},{status:400,headers:cors});
  const tokenHash=await hash(token);
  const {data,error}=await db.from("orders").update({
   client_reply:message,client_replied_at:new Date().toISOString(),
   client_message:"Ответ получен. Заказ вернулся в очередь.",
   pipeline_status:"queued",status:"new",updated_at:new Date().toISOString()
  }).eq("client_token_hash",tokenHash).eq("pipeline_status","needs_info").gt("client_access_expires_at",new Date().toISOString()).select("id").maybeSingle();
  if(error){console.error("order feedback update failed",error.code);return Response.json({error:"Не удалось сохранить ответ. Попробуйте позже."},{status:503,headers:cors});}
  if(!data)return Response.json({error:"Сейчас ответ не ожидается или ссылка истекла."},{status:409,headers:cors});
  return Response.json({ok:true,message:"Ответ принят. Мы вернёмся к сборке сайта."},{headers:{...cors,"Cache-Control":"no-store"}});
 }catch{return Response.json({error:"Некорректный запрос."},{status:400,headers:cors});}
});