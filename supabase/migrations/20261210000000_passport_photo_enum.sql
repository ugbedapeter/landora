-- Agents add a passport photograph to their verification application.
-- Kept in its own migration: a new enum value can't be used in the same
-- transaction that adds it.
alter type public.verification_document_type add value if not exists 'passport_photo';
