import { NextResponse } from 'next/server';
import { searchProviderMovies } from '../../../../lib/provider-client';

export const dynamic = 'force-dynamic';

export async function GET(request) {
  const { searchParams } = new URL(request.url);
  const query = (searchParams.get('q') || '').trim();
  const city = (searchParams.get('city') || 'hyderabad').trim().toLowerCase();
  if (query.length < 2) return NextResponse.json({ error: 'Enter at least two characters.' }, { status: 400 });
  try {
    const [bookmyshow, district] = await Promise.all([
      searchProviderMovies(query, city, 'bookmyshow'),
      searchProviderMovies(query, city, 'district'),
    ]);
    return NextResponse.json({ city, providers: [bookmyshow, district] });
  } catch (error) {
    return NextResponse.json({ error: error.message }, { status: 502 });
  }
}
