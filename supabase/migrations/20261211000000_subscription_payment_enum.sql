-- Agents pay for their monthly subscription through the `payments` Edge
-- Function. Kept apart from the next migration because PostgreSQL can't use
-- a new enum value in the transaction that adds it.
alter type public.payment_purpose add value if not exists 'subscription';
