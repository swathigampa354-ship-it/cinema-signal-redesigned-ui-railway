# Required credentials and access

Provide these through the provider dashboards or an encrypted secret channel. Do not paste service-role keys, API tokens or email-provider keys into source files.

| Item | Where it is used | Required permission |
|---|---|---|
| `CLOUDFLARE_API_TOKEN` | Deploy web Worker | Workers Scripts Edit, Workers Routes Edit, Account Settings Read. Add Zone Read and DNS Edit only for a custom domain. |
| `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Browser auth and user data | Project API access. |
| `SUPABASE_SERVICE_ROLE_KEY` | Railway monitor engine only | Server-only database/Auth admin access. Never expose it to the browser or Worker client. |
| Supabase project access | Apply migrations and configure Auth | SQL editor or migration access plus Auth Site URL/redirect URL edit. |
| `BMS_MONITOR_API_TOKEN` | Server routes and monitor engine | Bearer access to the existing BookMyShow Railway monitor. Rotate any token previously exposed. |
| Railway project access | Deploy shared engine | Service creation, volume inspection, encrypted variables and scheduled job management. |
| District provider credential | Dynamic District provider adapter | A permitted provider API/data-feed key. The supplied fixed District monitor cannot be used for arbitrary customer searches. |
| `RESEND_API_KEY`, `ALERT_FROM_EMAIL` | Email notifications | Resend sending permission and a verified sending domain/address. |
| `CRON_SECRET` | Protect `/run-due` | Random secret shared only by the scheduler and Railway monitor engine. |
