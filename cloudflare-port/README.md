# Cinema Signal — Cloudflare port (work in progress)

This isolated package is based on the supplied Cloudflare/Clerk ZIP. It does not use Supabase. It is **not a working ticket notifier yet**: saved preferences are not monitored and no ticket emails are sent.

## Implemented in this port

- Clerk customer identity in the UI and server routes.
- D1-backed preference CRUD. The server derives the owner from Clerk; every query is scoped to that owner. Write requests require a matching Origin and inputs are validated.
- A new additive D1 table in `db/migrations/0001_customer_preferences.sql`, deliberately separate from the existing `alerts` table.
- Provider status explicitly reports not connected. It does not call the legacy Railway service.

## Still required before deploying

1. Inspect the existing Cloudflare Worker, D1 database, queue and cron configuration and back up data. Do not blindly replace an existing production Worker.
2. Verify the target Clerk instance and configure valid `NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY` at build time and `CLERK_SECRET_KEY` server-side. Configure allowed origins and redirect URLs. No Clerk credentials are included.
3. Review and apply the additive D1 migration to the intended database. Then test sign-in, CRUD and cross-user access with real accounts.
4. Implement and test provider-authorized movie/cinema discovery, verified ticket availability, shared target scheduling, queues/consumers, retries, email delivery, idempotency and unsubscribe. Unknown and errors must never imply availability. The existing queue and cron configuration is not evidence that handlers exist.
5. Configure an authorized provider and a verified email sender, and run a complete user-to-notification test.
6. Review dependency security, privacy, rate limiting, observability, and Cloudflare production costs.

## Build verification

Requires Node 22.12+. With dependencies installed, `npm run build` and `npm run cf:build` passed in the review environment. This verifies compilation only; Clerk, D1 and real deployment have not been tested end-to-end.

The inherited `wrangler.jsonc` references existing resources and a production Worker name. **Do not run `cf:deploy` without inspecting the live configuration first.**
