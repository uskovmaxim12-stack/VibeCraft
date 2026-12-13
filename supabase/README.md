# VibeCraft — Supabase access model

## Roles

| Role | Orders and applications | Projects | Tasks | Posts |
|---|---|---|---|---|
| owner | Read and manage | Full management | Full management | Create, edit, publish |
| manager | Read and manage | Full management | Full management | Create, edit, publish |
| member | No access to customer/candidate records | Read only | Read, create, update | Read team drafts |

The public website can only submit validated orders and applications. It cannot read those records. Public visitors can read published posts only.

## Protection

- RLS is enabled on exposed application tables.
- Customer and candidate records are restricted to active owners/managers.
- The invite claim RPC is an invoker wrapper around a private security-definer function. The private function checks the authenticated user, confirmed email, token format, expiry and one-time use.
- The invitation table has no direct RLS policies by design; it is accessed only through the private claim function.
- Public submissions are validated by RLS and rate-limited server-side to one submission per contact per 10 minutes (separate buckets for orders and applications).
- Rate-limit identifiers are SHA-256 hashes. The private rate-limit table has no client-facing policies or grants.
- The browser uses only the Supabase publishable key. Never put a service-role or secret key in index.html or admin.html.

## Current verification

- Public and admin inline JavaScript pass syntax parsing.
- Anonymous test inserts for orders and applications were run inside rolled-back transactions.
- A repeated order submission using the same contact was blocked by the database trigger.
- No test rows remain in orders, applications, or the rate-limit table.
- Supabase advisor checks report no warning or critical findings. Remaining informational findings are intentional: private invitation/rate-limit tables have no client policies, and an activity-log index has not yet been used.

## Migration note

The security-hardening migrations added in this pass are stored in supabase/migrations/. Earlier base-schema migrations are present in the Supabase project history but have not yet been mirrored into this repository, so this folder is not yet a complete clean-install bootstrap.
