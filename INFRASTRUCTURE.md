# Infrastructure decision

| Concern | Service | Decision |
|---|---|---|
| Web application | Cloudflare Workers with OpenNext | One global Next.js deployment for UI and server routes. |
| Customer identity and relational data | Supabase Postgres/Auth | Existing schema and row-level security already use Supabase. |
| Shared monitoring and notifications | Railway Python service | The existing BookMyShow monitor needs Python, a persistent browser profile, and longer-running polling. |
| Scheduler | Railway Cron or Cloudflare Cron HTTP call | Invokes `/run-due` with `X-Cron-Secret`. |
| Large assets | R2 only if needed | Avoid a second object store until poster or user-upload volume needs it. |
| Public cache | Cloudflare Cache API, then KV if profiling shows a need | Postgres remains the source of truth. |
| Delivery queue | Cloudflare Queues after volume requires it | The worker currently uses idempotent delivery rows in Postgres. |

## Why Neon and Convex are deferred

Supabase already supplies the database, authentication and row-level security needed by this product. Neon would duplicate the primary database. Convex would duplicate data and access rules. Neither provides a measured benefit before Supabase capacity or operational requirements change.

## Cloudflare deployment

1. Create a Workers project in the user’s Cloudflare account.
2. Set `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `BMS_MONITOR_URL`, `BMS_MONITOR_API_TOKEN`, `DISTRICT_PROVIDER_URL`, and `DISTRICT_PROVIDER_API_TOKEN` as environment secrets.
3. Run `npm ci`, `npm run cf:build`, and `npm run cf:deploy`.
4. Add the deployed URL to Supabase Auth Site URL and redirect URLs.

Workers is appropriate for the web application and lightweight server APIs. Keep Playwright-based provider access on Railway because Workers Free has strict CPU limits for cron work.

## Access needed to launch

- Cloudflare API token with Workers Scripts Edit, Workers Routes Edit, Account Settings Read, Zone Read, and DNS Edit only if a custom domain is used.
- Supabase project URL, publishable key, server-only service-role key, SQL migration permission, and Auth redirect configuration permission.
- Railway project access to deploy the monitor-engine service, preserve the BookMyShow monitor volume, add encrypted environment variables, and create a scheduled request.
- Existing BookMyShow monitor bearer token, rotated by its Railway owner.
- A permitted District data-feed/API URL and server-to-server credential. The supplied District monitor only exposes a single configured target, so it cannot serve dynamic city/movie discovery.
- Resend API key, verified sending domain/address and DNS access for notification email.
