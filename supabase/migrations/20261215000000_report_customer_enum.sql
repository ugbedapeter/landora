-- Agents can report customers. A new enum value can't be used in the
-- transaction that adds it, so this lives in its own migration.
alter type public.report_target add value if not exists 'customer';
