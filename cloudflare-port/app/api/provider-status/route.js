import {NextResponse} from 'next/server';
export const dynamic = 'force-dynamic';
// No Cloudflare provider adapter is wired up yet. Never infer inventory from an old poll.
export async function GET() {
  return NextResponse.json({providers:[], status:'not_connected'}, {headers:{'Cache-Control':'no-store'}});
}
