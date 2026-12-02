# Cinema Signal — product foundation

Cinema Signal is a preview foundation for a movie-alert service, **not yet a ticket-monitoring product**. Saved preferences are not monitored and no ticket emails are sent. Movie titles and theatre names are free text; featured titles are examples, not a live catalogue. Date filters, automatic discovery, seat state, booking links, scheduling, subscriptions/billing, a worker, and notification delivery are not implemented.

## Running locally

1. Install Node.js, then run `npm ci`.
2. Copy `.env.example` to `.env.local` and populate with the Supabase project's URL and **publishable/anon** key from Project Settings → API. Never use a service-role/secret key in browser code or `NEXT_PUBLIC_` variables.
3. The SQL migration in `supabase/migrations/` is already applied to the associated project. Only apply it to a new project if recreating the schema.
4. Add your local URL to Supabase Auth redirect URLs, then run `npm run dev` and visit http://localhost:3000.

The associated Supabase project is `cinema-signal`, ref `vwponpjnfljfwaysurnq`; the separate Vercel project is also named `cinema-signal`. The current temporary preview host is configured as Supabase's site URL; replace it and add the real deployment URL to the redirect allowlist when hosting changes.

## Authentication and database

Email/password confirmation is enabled. Without custom SMTP, Supabase's default email sender has restrictions and may deliver only to project team members. Configure a verified sender and custom SMTP before broader signup, then test signup, confirmation and sign-in. RLS was verified as enabled: alert CRUD is scoped to the authenticated owner and notification event reads to the owner of the related alert. End-to-end signup, CRUD and cross-account authorization have not been tested.

## Deployment

A Vercel project exists, but a connector-based deployment attempt failed (`NEXT_NO_VERSION`); there is no usable Vercel deployment. To deploy, connect this source to the separate Vercel project via Git or Vercel CLI. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` on that project, then rebuild and deploy. Configure the final URL in Supabase Auth (site URL and redirect allowlist) and test the complete email confirmation and data flow. The Vercel team uses default deployment SSO protection and a Hobby plan; Hobby is for non-commercial usage.

A public `cinema-signal-assets` bucket was created during an unsuccessful static deployment attempt. It contains a public static build and public images; it is not needed by this current local version and should be reviewed/cleaned up. Do not put private data or secrets in it.

## Before launch

- Rotate the project service-role credential: it was exposed in an assistant tool command during the asset-upload attempt. Review Supabase's current key rotation procedure, replace any affected server-side consumers and invalidate the old credential.
- Address `npm audit` findings, rerun tests and review current dependency advisories before launch.
- Perform browser accessibility/responsive checks, real confirmation/sign-in, CRUD and cross-user RLS tests.
- Obtain an authorized provider and verify specific territories, on-sale/seat-state semantics, official links, latency and rights. A showtime feed alone does not establish seat availability.
- Build deterministic shared checks, transition logic, durable jobs/idempotent outbox, email delivery and health/error reporting. Keep unknown separate from sold out. Respect access restrictions, rate limits and Retry-After.
- Add security, observability, privacy, account recovery/deletion, abuse prevention and appropriate commercial hosting before production.
