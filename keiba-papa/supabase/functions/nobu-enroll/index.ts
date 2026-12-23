// NOBUKEIBA one-time account setup. No passwords or setup codes in logs.
const cors={"Access-Control-Allow-Origin":"https://happysugar-system.github.io","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
const reply=(s,d)=>new Response(JSON.stringify(d),{status:s,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}});
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(req.method!=="POST")return reply(405,{error:"POSTのみ"});
 try{
 const raw=await req.text();if(raw.length>3000)return reply(413,{error:"入力が長すぎます"});
 let d;try{d=JSON.parse(raw)}catch{return reply(400,{error:"入力を確認してください"})}
 const email=typeof d.email==="string"?d.email.trim().toLowerCase():"",token=typeof d.token==="string"?d.token.trim().toLowerCase():"",password=d.password;
 if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)||email.length>254||!/^[a-f0-9]{32}$/.test(token)||typeof password!=="string"||password.length<12||password.length>72||new TextEncoder().encode(password).length>72)return reply(400,{error:"メール・登録コード・12文字以上72バイト以内のパスワードを確認してください"});
 const url=Deno.env.get("SUPABASE_URL"),svc=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(!url||!svc)return reply(503,{error:"アカウント設定が未完了です"});
 const headers={apikey:svc,Authorization:"Bearer "+svc,"Content-Type":"application/json"};
 const claim=await fetch(url+"/rest/v1/rpc/nobu_claim_enrollment",{method:"POST",headers,body:JSON.stringify({p_email:email,p_token:token})});
 if(!claim.ok)return reply(503,{error:"登録コードの確認に失敗しました"});
 if(await claim.json()!==true)return reply(403,{error:"登録コードが正しくないか、期限切れ・使用済みです"});
 const created=await fetch(url+"/auth/v1/admin/users",{method:"POST",headers,body:JSON.stringify({email,password,email_confirm:true})});
 if(!created.ok)return reply(409,{error:"アカウントを作成できませんでした。コード再発行が必要です"});
 const user=await created.json();if(!user.id)return reply(502,{error:"アカウント確認ができませんでした"});
 const grant=await fetch(url+"/rest/v1/nobu_members",{method:"POST",headers:{...headers,Prefer:"return=minimal"},body:JSON.stringify({user_id:user.id,enabled:true})});
 if(!grant.ok)return reply(503,{error:"利用者登録が完了しませんでした。管理者に連絡してください"});
 return reply(200,{ok:true});
 }catch{return reply(500,{error:"登録処理に失敗しました。管理者へ確認してください"});}
});