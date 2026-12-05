import { auth } from '@clerk/nextjs/server';
import { getCloudflareContext } from '@opennextjs/cloudflare';
import { NextResponse } from 'next/server';

export const dynamic = 'force-dynamic';
const json = (data, status = 200) => NextResponse.json(data, {status, headers: {'Cache-Control':'no-store'}});
const fields = {movie:160,country:100,region:100,city:100,postal_code:30,theatres:300,formats:100,notes:500};
const required = new Set(['movie','country','city']);

async function context() {
  const {userId} = await auth();
  if (!userId) return {error: json({error:'Please sign in.'},401)};
  try {
    const {env} = await getCloudflareContext({async:true});
    if (!env.DB) throw new Error('D1 binding absent');
    return {userId,db:env.DB};
  } catch { return {error:json({error:'Database is not configured.'},503)}; }
}
function validOrigin(request) {
  const origin=request.headers.get('origin');
  return !!origin && origin === new URL(request.url).origin;
}
async function body(request) {
  const length=Number(request.headers.get('content-length')||0);
  if(length>8192) throw new Error('Request too large.');
  const text=await request.text();
  if(text.length>8192) throw new Error('Request too large.');
  const data=JSON.parse(text);
  if(!data || typeof data !== 'object' || Array.isArray(data)) throw new Error('Invalid request.');
  return data;
}
function validate(data) {
  const out={};
  for(const [key,max] of Object.entries(fields)){
    if(data[key]===undefined && !required.has(key)) {out[key]=key==='formats'?'Any format':'';continue;}
    if(typeof data[key]!=='string') throw new Error(`Invalid ${key}.`);
    const value=data[key].trim();
    if(value.length>max || (required.has(key)&&!value)) throw new Error(`Invalid ${key}.`);
    out[key]=value;
  }
  if(!Number.isInteger(data.radius_km)||data.radius_km<1||data.radius_km>250) throw new Error('Invalid radius.');
  out.radius_km=data.radius_km;
  return out;
}
const clean = row => ({...row, paused: !!row.paused, clerk_user_id:undefined});
export async function GET() {
  const {userId,db,error}=await context();if(error)return error;
  try { const result=await db.prepare('SELECT * FROM customer_preferences WHERE clerk_user_id = ? ORDER BY created_at DESC').bind(userId).all();return json({preferences:result.results.map(clean)}); }
  catch {return json({error:'Could not load preferences.'},500);}
}
export async function POST(request){
  if(!validOrigin(request))return json({error:'Invalid request origin.'},403);
  const {userId,db,error}=await context();if(error)return error;
  let v;try{v=validate(await body(request));}catch(e){return json({error:e.message||'Invalid request.'},400);}
  try{const id=crypto.randomUUID();await db.prepare('INSERT INTO customer_preferences (id,clerk_user_id,movie,country,region,city,postal_code,radius_km,theatres,formats,notes) VALUES (?,?,?,?,?,?,?,?,?,?,?)').bind(id,userId,v.movie,v.country,v.region,v.city,v.postal_code,v.radius_km,v.theatres,v.formats,v.notes).run();return json({id},201);}
  catch{return json({error:'Could not save preference.'},500);}
}
export async function PATCH(request){
  if(!validOrigin(request))return json({error:'Invalid request origin.'},403);
  const {userId,db,error}=await context();if(error)return error;
  let data,v;try{data=await body(request);if(typeof data.id!=='string'||!/^[-a-f0-9]{36}$/i.test(data.id))throw new Error('Invalid preference ID.');if(typeof data.paused!=='boolean')v=validate(data);}catch(e){return json({error:e.message||'Invalid request.'},400);}
  try{let result;if(typeof data.paused==='boolean')result=await db.prepare("UPDATE customer_preferences SET paused=?,updated_at=datetime('now') WHERE id=? AND clerk_user_id=?").bind(data.paused?1:0,data.id,userId).run();else result=await db.prepare("UPDATE customer_preferences SET movie=?,country=?,region=?,city=?,postal_code=?,radius_km=?,theatres=?,formats=?,notes=?,updated_at=datetime('now') WHERE id=? AND clerk_user_id=?").bind(v.movie,v.country,v.region,v.city,v.postal_code,v.radius_km,v.theatres,v.formats,v.notes,data.id,userId).run();return result.meta.changes?json({ok:true}):json({error:'Preference not found.'},404);}
  catch{return json({error:'Could not update preference.'},500);}
}
export async function DELETE(request){
  if(!validOrigin(request))return json({error:'Invalid request origin.'},403);
  const {userId,db,error}=await context();if(error)return error;
  let data;try{data=await body(request);if(typeof data.id!=='string'||!/^[-a-f0-9]{36}$/i.test(data.id))throw new Error('Invalid preference ID.');}catch(e){return json({error:e.message||'Invalid request.'},400);}
  try{const result=await db.prepare('DELETE FROM customer_preferences WHERE id=? AND clerk_user_id=?').bind(data.id,userId).run();return result.meta.changes?json({ok:true}):json({error:'Preference not found.'},404);}
  catch{return json({error:'Could not delete preference.'},500);}
}
