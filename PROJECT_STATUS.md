# Cinema Signal implementation status — 2026-12-02

## Latest implementation
- Added secure BookMyShow discovery and showtime server routes. They proxy the existing authenticated Railway service and keep its bearer token on the server.
- Added a District adapter contract. It remains disabled until a permitted dynamic District data provider is supplied.
- Added shared provider targets, alert subscriptions, immutable showtime observations, idempotent notification deliveries and an alert-to-target database trigger.
- Added a Railway monitor engine that checks due BookMyShow targets once, persists observations, de-duplicates delivery events and sends configured Resend email notifications.
- Added Cloudflare Workers/OpenNext configuration. Both the Next.js build and OpenNext Worker bundle completed successfully.

## Implemented and checked
- Preserved the supplied Next.js account, saved preference CRUD, and Supabase row-level-security schema.
- Added `GET /api/provider-status`, a server-side normalized read of the deployed Aculix monitor status. It returns only provider name, configured event ID, target date, last poll time, poll state and error. It does not return the monitor's internal state, `sidsAlerted`, or a force-check capability.
- The website shows real provider status on the overview and coverage views. An `open` monitor poll means its polling operation succeeded. It is not evidence of ticket sales or stock.
- `npm ci` and `npm run build` succeeded. Build emitted CSS autoprefixer warnings for `start` alignment in the inherited stylesheet.
- Aculix root returned a status document containing `district` and `bookmyshow` polling states and one configured date. Python `/healthz` returned HTTP 200. The Python dataset request timed out in this environment. Its API code requires authorized sessions or a bearer token.

## Remaining for product acceptance
- Supabase project URL and anon key are absent from the supplied source. Sign-up and persistent user alert flow are therefore unverified here. The supplied schema must be applied to the target project if not present.
- Monitor status does not supply movie catalogue, venue coordinates, prices, seats, showtimes, booking links, or a public multi-target API. Aculix is scoped to one event/date, and the Python APIs are guarded. Real discovery and ticket comparison require provider-authorized access and an authenticated data integration.
- Saving a customer preference does not enqueue a monitor target or send notifications. No usable notification credentials, verified delivery channel, or shared scheduler have been supplied.
- Pricing, billing, maps, history, administration, analytics, customer wizard, SEO pages and end-to-end production tests are pending. Commercial booking data rights have not been established.
- No production deployment or customer-facing alert claims were made. Deploy only after configuring the real Supabase project, provider permissions, secure monitoring worker, and tested notification sender.

## Local execution
`npm ci && npm run dev` in this directory. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` in `.env.local`. Run the supplied migration in Supabase. The read-only provider-status endpoint works without credentials when the Aculix service is reachable.
