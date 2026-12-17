# Cloudflare Worker (Phase 2)
D1 is intentionally reserved for derived daily metrics and idempotency receipts.
Do not put passwords, Supabase service-role keys, or primary user records in D1.
The Worker must validate the Supabase JWT server-side before accepting user-scoped events.
A concrete Worker implementation will be added after the Supabase schema and auth flow are configured.
