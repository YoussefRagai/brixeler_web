# Recovered `register-agent` source

This directory is an archival copy of the deployed production Edge Function version 5, recovered read-only with `supabase functions download`. It is intentionally outside `supabase/functions`, so Supabase CLI deployment discovery will not include it.

Do not deploy this source. It currently exposes unauthenticated service-role account creation, auto-confirms email, scans only the first 1,000 Auth users, has no abuse/rate limit, and generates a short random referral code. Harden and independently review it before creating any deployable function directory.
