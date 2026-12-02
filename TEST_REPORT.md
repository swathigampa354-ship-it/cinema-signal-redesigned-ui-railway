# Test report — 2026-12-02

| Check | Result | Evidence |
|---|---|---|
| Next.js production build | Passed | `npm run build` completed with discovery endpoints included. |
| Cloudflare OpenNext build | Passed | `npm run cf:build` generated `.open-next/worker.js`. |
| Monitor worker syntax | Passed | `python -m py_compile services/monitor-engine/app.py`. |
| Shared-monitor migration structure | Passed | Required shared-target, observation, delivery and enqueue identifiers checked. |
| Cloudflare deployment | Blocked | Wrangler reported no `CLOUDFLARE_API_TOKEN` in this environment. |
| Supabase auth and RLS runtime | Pending | Project URL, publishable key, service-role key and project access were not supplied. |
| BookMyShow discovery/showtimes runtime | Pending | Existing Railway API requires its bearer token. |
| District discovery/showtimes runtime | Pending | Supplied District service is single-target only. A permitted dynamic provider adapter is required. |
| Shared-target persistence and email delivery | Pending | Requires deployed migration, Supabase service key, BMS token, Resend key and verified sending domain. |

No test has been represented as passed unless it ran in this workspace.
