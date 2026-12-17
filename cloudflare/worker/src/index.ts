interface Env { DB: D1Database; SUPABASE_URL: string; }
export default { async fetch(req:Request,env:Env){ if(req.method==='GET'&&new URL(req.url).pathname==='/health') return Response.json({ok:true,service:'medtrack-worker'}); return new Response('Not implemented',{status:501}); } };
