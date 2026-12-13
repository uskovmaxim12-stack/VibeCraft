# VibeCraft — Supabase access and automated order pipeline

## Customer access

- Public visitors may submit a new order; they cannot read or modify orders.
- Order inserts are validated by RLS and a server-side 10-minute contact rate limit.
- Each order receives a random 256-bit client token generated in the browser. Only its SHA-256 hash is stored in `orders.client_token_hash`.
- The customer portal calls the `order-portal` Edge Function. It verifies the token hash and expiry, then returns only the public status, deadline, message, preview and delivery URLs.
- The raw client token is kept in the URL fragment, not sent in the HTTP request path or referrer. Customers should save their personal order link. Access expires after 90 days.
- The Edge Function uses a server-side Supabase secret. No service-role/secret key is included in browser files.

## Production pipeline

Order fields:
- `pipeline_status`: queued, analyzing, building, testing, preview_ready, delivered, needs_info, blocked.
- `deadline_at`: target first-delivery deadline, 24 hours after order creation.
- `preview_url` and `delivery_url`: separate static website path under `/previews/<order-uuid>/index.html`.
- `generation_report`, `generation_error`, `generated_commit`, `pipeline_attempts`, `last_processed_at`: operational audit data.
- `client_message`: customer-safe status text shown in their private portal.\n- `client_reply` / `client_replied_at`: customer clarification submitted through the personal portal. The feedback Edge Function accepts replies only while the order is waiting for clarification, then requeues it.

Two daily ChatGPT automations (morning and evening, Europe/Warsaw) inspect the queue and use Supabase + GitHub to create individual static sites. They process up to two orders per run, oldest first, and can recover stale/failed jobs. The sites are published under the GitHub Pages repository path and embedded in the customer portal and admin order detail view.

This is a scheduled AI production workflow, not an always-on server-side LLM. New requests are queued immediately; generation begins at the next scheduled run. The 24-hour deadline is a target, not a hard guarantee. The workflow does not send email yet: the customer receives a private portal link immediately after submitting the form and must save it. If more information is required, the customer can answer securely from that same portal; the next scheduled run sees the reply and resumes the job.

Generated customer websites must not contain private customer email/name/contact data, fabricated testimonials, invented business facts, unsafe forms, payment collection or secret credentials. Brief text is untrusted input.

## Team access

| Role | Orders/applications | Projects | Tasks | Posts |
|---|---|---|---|---|
| owner / manager | Read and manage | Full management | Full management | Create, edit, publish |
| member | No customer/candidate records | Read only | Read/create/update | Read team drafts |

The public-facing site no longer displays individual team members or vacancies. Existing database tables and records are retained; they are not deleted.

## Protection

- RLS is enabled on exposed application tables.
- Customer and candidate records are restricted to active owners/managers.
- The invite claim RPC is an invoker wrapper around a private security-definer function. The private function checks authenticated user, confirmed email, token format, expiry and one-time use.
- The invitation table has no direct client policies; it is accessed only through the private claim function.
- Rate-limit identifiers are SHA-256 hashes. The private rate-limit table has no client-facing policies or grants.
- Browser code uses only the Supabase publishable key.

## Verification notes

- Public site, admin panel and customer portal inline JavaScript passed syntax parsing.
- Anonymous order/application inserts were tested in rolled-back transactions.
- Repeated order submissions from the same contact were blocked by the database trigger.
- No test rows remain from those tests.
- The `order-portal` and `order-feedback` Edge Functions are deployed and active.
- GitHub Pages live rendering and a real end-to-end customer order have not yet been verified.
- Earlier base-schema migrations are present in Supabase project history but are not all mirrored in this repository; this migration folder is not yet a complete clean-install bootstrap.
