import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto';
import { sendJson } from '../../lib/catalog.js';

const attempts = new Map();
function same(a,b){const x=Buffer.from(String(a||'')),y=Buffer.from(String(b||''));return x.length===y.length&&timingSafeEqual(x,y)}
function readBody(req){return new Promise((resolve,reject)=>{let raw='';req.on('data',c=>{raw+=c;if(raw.length>4096)reject(new Error('Request too large'))});req.on('end',()=>{try{resolve(JSON.parse(raw||'{}'))}catch{reject(new Error('Invalid JSON'))}});req.on('error',reject)})}

export default async function handler(req,res){
  if(req.method!=='POST')return sendJson(res,405,{error:'Method not allowed'});
  const ip=String(req.headers['x-forwarded-for']||'unknown').split(',')[0].trim();
  const now=Date.now();const state=attempts.get(ip)||{count:0,until:now+15*60*1000};
  if(state.until<now){state.count=0;state.until=now+15*60*1000}
  if(state.count>=8)return sendJson(res,429,{error:'محاولات كثيرة. انتظر 15 دقيقة ثم حاول مجددًا.'});
  try{
    const body=await readBody(req);
    const expected=process.env.WG_ADMIN_PASSWORD;
    const secret=process.env.WG_ADMIN_SESSION_SECRET;
    if(!expected||!secret)return sendJson(res,503,{error:'إعدادات دخول الإدارة غير مكتملة.'});
    if(!same(body.password,expected)){state.count++;attempts.set(ip,state);return sendJson(res,401,{error:'كلمة المرور غير صحيحة.'})}
    attempts.delete(ip);
    const payload=Buffer.from(JSON.stringify({exp:now+12*60*60*1000,nonce:randomBytes(18).toString('hex')})).toString('base64url');
    const signature=createHmac('sha256',secret).update(payload).digest('base64url');
    res.setHeader('Set-Cookie',`wg_admin_session=${payload}.${signature}; HttpOnly; Secure; SameSite=Strict; Path=/; Max-Age=43200`);
    return sendJson(res,200,{ok:true});
  }catch(error){return sendJson(res,error.message==='Request too large'?413:400,{error:error.message||'تعذر تسجيل الدخول.'})}
}
