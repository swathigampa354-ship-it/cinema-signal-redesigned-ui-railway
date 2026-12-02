import { NextResponse } from 'next/server';

export const dynamic = 'force-dynamic';

export async function GET() {
  try {
    const response = await fetch('https://aculix-ticket-monitor-production.up.railway.app/', {
      signal: AbortSignal.timeout(8000),
      next: { revalidate: 60 },
    });
    if (!response.ok) throw new Error(`Provider returned ${response.status}`);
    const data = await response.json();
    const providers = ['district', 'bookmyshow'].map(name => ({
      name,
      eventId: data.watching?.[name]?.movie ?? null,
      checkedAt: data.lastTick?.[name]?.at ?? null,
      state: data.lastTick?.[name]?.kind ?? 'unknown',
      error: data.lastTick?.[name]?.reason ?? null,
    }));
    return NextResponse.json({ observedAt: data.now, targetDate: data.targetDate, providers }, {
      headers: { 'Cache-Control': 'public, s-maxage=60, stale-while-revalidate=120' },
    });
  } catch {
    return NextResponse.json({ error: 'Monitor status temporarily unavailable' }, { status: 503 });
  }
}
