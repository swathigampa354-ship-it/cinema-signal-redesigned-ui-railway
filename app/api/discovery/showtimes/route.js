import { NextResponse } from 'next/server';
import { bmsShowtimes } from '../../../../lib/provider-client';

export const dynamic = 'force-dynamic';

export async function POST(request) {
  const body = await request.json().catch(() => ({}));
  const movie = String(body.movie || '').trim();
  const city = String(body.city || '').trim().toLowerCase();
  if (!movie || !city) return NextResponse.json({ error: 'Movie and city are required.' }, { status: 400 });
  try {
    return NextResponse.json(await bmsShowtimes({ movie, city, theatre: body.theatre || '', dates: body.dates || '', periods: body.periods || '' }));
  } catch (error) {
    return NextResponse.json({ error: error.message }, { status: 502 });
  }
}
