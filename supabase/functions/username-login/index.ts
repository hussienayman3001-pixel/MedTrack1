import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const cors={ 'Access-Control-Allow-Origin':'*', 'Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods':'POST, OPTIONS' };
Deno.serve(async(req)=>{
  if(req.method==='OPTIONS') return new Response('ok',{headers:cors});
  if(req.method!=='POST') return new Response('Method not allowed',{status:405,headers:cors});
  try {
    const {username,password}=await req.json();
    if(typeof username!=='string'||typeof password!=='string'||username.length<2||password.length<8) return Response.json({error:'اسم المستخدم أو كلمة المرور غير صحيحة'},{status:400,headers:cors});
    const url=Deno.env.get('SUPABASE_URL')!;
    const serviceKey=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const anonKey=Deno.env.get('SUPABASE_ANON_KEY')!;
    const admin=createClient(url,serviceKey);
    const {data:profile,error}=await admin.from('profiles').select('id').eq('username',username.trim().toLowerCase()).eq('is_active',true).maybeSingle();
    if(error||!profile) return Response.json({error:'اسم المستخدم أو كلمة المرور غير صحيحة'},{status:401,headers:cors});
    const {data:user}=await admin.auth.admin.getUserById(profile.id);
    const email=user.user?.email;
    if(!email) return Response.json({error:'الحساب غير مكتمل'},{status:401,headers:cors});
    const authResponse=await fetch(`${url}/auth/v1/token?grant_type=password`,{method:'POST',headers:{'Content-Type':'application/json','apikey':anonKey},body:JSON.stringify({email,password})});
    const session=await authResponse.json();
    if(!authResponse.ok) return Response.json({error:'اسم المستخدم أو كلمة المرور غير صحيحة'},{status:401,headers:cors});
    return Response.json({access_token:session.access_token,refresh_token:session.refresh_token},{headers:cors});
  } catch { return Response.json({error:'طلب غير صالح'},{status:400,headers:cors}); }
});
