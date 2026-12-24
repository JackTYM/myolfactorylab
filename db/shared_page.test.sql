-- Run in an isolated migrated database as the table owner with a mock auth.user_id()
-- that returns current_setting('test.uid', true).
BEGIN;
INSERT INTO public.combos(user_id, name) VALUES ('alice', 'A'), ('bob', 'B');
INSERT INTO public.notes(user_id, body) VALUES ('alice', 'Shared'), ('bob', 'Private');
INSERT INTO public.wishlist(user_id, category, note) VALUES ('alice', 'Oil', 'Rose');
SET LOCAL ROLE authenticated;
SET LOCAL test.uid = 'alice';
DO $$ BEGIN
  ASSERT public.shared_page('alice') IS NULL;
  BEGIN
    INSERT INTO public.shared_pages VALUES ('bob');
    RAISE EXCEPTION 'Could enable sharing for another user';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
INSERT INTO public.shared_pages DEFAULT VALUES;
SET LOCAL test.uid = 'bob';
DELETE FROM public.shared_pages WHERE user_id = 'alice';
DO $$ BEGIN
  ASSERT NOT EXISTS (SELECT FROM public.combos WHERE user_id = 'alice');
  ASSERT public.shared_page('alice') IS NOT NULL;
END $$;
SET LOCAL ROLE anonymous;
DO $$ DECLARE page jsonb := public.shared_page('alice');
BEGIN
  ASSERT public.shared_page('bob') IS NULL;
  ASSERT jsonb_array_length(page->'combos') = 1 AND page #>> '{combos,0,name}' = 'A';
  ASSERT jsonb_array_length(page->'notes') = 1 AND page #>> '{notes,0,body}' = 'Shared';
  ASSERT page #>> '{wishlist,Oil}' = 'Rose';
  ASSERT NOT has_table_privilege('public.shared_pages', 'SELECT');
  ASSERT NOT has_table_privilege('public.notes', 'UPDATE');
END $$;
SET LOCAL ROLE authenticated;
SET LOCAL test.uid = 'alice';
DELETE FROM public.shared_pages WHERE user_id = 'alice';
SET LOCAL ROLE anonymous;
DO $$ BEGIN ASSERT public.shared_page('alice') IS NULL; END $$;
ROLLBACK;
