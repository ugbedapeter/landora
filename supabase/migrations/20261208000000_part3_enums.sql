-- =============================================================================
-- Landora — Part 3, step 1: enum changes
--
-- Kept in its own migration because PostgreSQL won't let a transaction use
-- an enum value added in that same transaction. The next migration uses
-- these values.
-- =============================================================================

-- Inspection lifecycle: Pending → Accepted / Declined / Rescheduled →
-- Completed / Cancelled. Existing rows keep their meaning:
-- 'requested' becomes 'pending' and 'confirmed' becomes 'accepted'.
alter type public.inspection_status rename value 'requested' to 'pending';
alter type public.inspection_status rename value 'confirmed' to 'accepted';
alter type public.inspection_status add value if not exists 'declined';
alter type public.inspection_status add value if not exists 'rescheduled';

-- Notification centre categories (match NotificationType in the app).
create type public.notification_type as enum (
  'message', 'listing', 'inspection', 'verification', 'subscription', 'system'
);

-- Advertisement placements (match AdPlacement in the app).
create type public.ad_placement as enum ('home_banner', 'explore_top');

-- Payment records written by the (future) Paystack webhook.
create type public.payment_status as enum ('pending', 'succeeded', 'failed', 'refunded');
