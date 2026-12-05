# API status

`GET/POST/PATCH/DELETE /api/preferences` handles Clerk-authenticated customer preferences in D1. This stores preferences only. It does not create monitoring jobs.

`GET /api/provider-status` reports that no provider is connected. It does not call Railway or claim live ticket availability.

Future work: authorized movie and cinema discovery, location verification, provider adapters, availability checks, shared targets, durable queue consumers, idempotent notification dispatch and email. Unknown/error must not generate ticket availability alerts.
