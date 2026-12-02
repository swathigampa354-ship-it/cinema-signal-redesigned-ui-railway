const bmsBase = process.env.BMS_MONITOR_URL?.replace(/\/$/, '');
const districtBase = process.env.DISTRICT_PROVIDER_URL?.replace(/\/$/, '');

function bearer(token) {
  return token ? { Authorization: `Bearer ${token}` } : {};
}

async function readJson(response) {
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const detail = body.detail || body.message || `Provider returned ${response.status}`;
    throw new Error(detail);
  }
  return body;
}

function bmsShow(show, movie) {
  return {
    provider: 'bookmyshow',
    cinema: show.venue_name || 'Unknown cinema',
    cinemaId: show.venue_code || null,
    showtime: show.time || null,
    date: show.date_code || null,
    format: show.screen_attr || null,
    categories: (show.categories || []).map(category => ({
      name: category.name || 'Standard',
      price: Number(category.price || 0),
      currency: 'INR',
      availability: category.status || 'UNKNOWN',
    })),
    officialBookingUrl: movie?.url || null,
  };
}

export async function searchProviderMovies(query, city, provider = 'bookmyshow') {
  if (provider === 'district') {
    if (!districtBase || !process.env.DISTRICT_PROVIDER_API_TOKEN) {
      return { provider, configured: false, movies: [] };
    }
    const url = new URL('/movies/search', districtBase);
    url.searchParams.set('q', query);
    url.searchParams.set('city', city);
    const payload = await readJson(await fetch(url, { headers: bearer(process.env.DISTRICT_PROVIDER_API_TOKEN), cache: 'no-store' }));
    return { provider, configured: true, movies: payload.movies || payload || [] };
  }
  if (!bmsBase || !process.env.BMS_MONITOR_API_TOKEN) {
    return { provider: 'bookmyshow', configured: false, movies: [] };
  }
  const url = new URL('/api/v1/movies/search', bmsBase);
  url.searchParams.set('q', query);
  url.searchParams.set('city', city);
  const payload = await readJson(await fetch(url, { headers: bearer(process.env.BMS_MONITOR_API_TOKEN), cache: 'no-store' }));
  return { provider: 'bookmyshow', configured: true, movies: payload.map(movie => ({
    id: movie.event_code,
    title: movie.title,
    slug: movie.slug,
    city: movie.city,
    officialBookingUrl: movie.url,
  })) };
}

export async function bmsShowtimes({ movie, city, theatre = '', dates = '', periods = '' }) {
  if (!bmsBase || !process.env.BMS_MONITOR_API_TOKEN) {
    return { configured: false, provider: 'bookmyshow', shows: [], cinemas: [], status: 'UNCONFIGURED' };
  }
  const payload = await readJson(await fetch(`${bmsBase}/api/v1/run-sync`, {
    method: 'POST', cache: 'no-store',
    headers: { 'content-type': 'application/json', ...bearer(process.env.BMS_MONITOR_API_TOKEN) },
    body: JSON.stringify({ movie, city, theatre, dates, periods }),
  }));
  return {
    configured: true,
    provider: 'bookmyshow',
    status: payload.status,
    detail: payload.detail,
    movie: payload.movie,
    cinemas: (payload.all_venues || []).map(name => ({ name })),
    shows: (payload.shows || []).map(show => bmsShow(show, payload.movie)),
    scannedDates: payload.scanned || [],
    formats: payload.formats || [],
    checkedAt: new Date().toISOString(),
  };
}
