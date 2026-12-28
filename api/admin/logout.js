import { sendJson } from '../../lib/catalog.js';
export default function handler(req,res){
  if(req.method!=='POST')return sendJson(res,405,{error:'Method not allowed'});
  res.setHeader('Set-Cookie','wg_admin_session=; HttpOnly; Secure; SameSite=Strict; Path=/; Max-Age=0');
  return sendJson(res,200,{ok:true});
}
