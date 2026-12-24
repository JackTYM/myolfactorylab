CREATE TABLE "shared_pages" (
	"user_id" text PRIMARY KEY DEFAULT (auth.user_id()) NOT NULL
);
--> statement-breakpoint
ALTER TABLE "shared_pages" ENABLE ROW LEVEL SECURITY;--> statement-breakpoint
CREATE POLICY "crud-authenticated-policy-select" ON "shared_pages" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((select auth.user_id() = "shared_pages"."user_id"));--> statement-breakpoint
CREATE POLICY "crud-authenticated-policy-insert" ON "shared_pages" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((select auth.user_id() = "shared_pages"."user_id"));--> statement-breakpoint
CREATE POLICY "crud-authenticated-policy-update" ON "shared_pages" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((select auth.user_id() = "shared_pages"."user_id")) WITH CHECK ((select auth.user_id() = "shared_pages"."user_id"));--> statement-breakpoint
CREATE POLICY "crud-authenticated-policy-delete" ON "shared_pages" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((select auth.user_id() = "shared_pages"."user_id"));
--> statement-breakpoint
GRANT SELECT, INSERT, DELETE ON public.shared_pages TO authenticated;
--> statement-breakpoint
-- Only this function can read across owners. Keep the response fields explicit.
CREATE FUNCTION public.shared_page(owner_id text) RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog
AS $$
  SELECT jsonb_build_object(
    'combos', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'id', id, 'name', name, 'layers', layers, 'season', season, 'highHeat', high_heat,
        'vibe', vibe, 'secondaryVibe', secondary_vibe, 'favorite', favorite, 'rating', rating,
        'longevity', longevity, 'projection', projection, 'note', note, 'history', history, 'photoKey', photo_key
      ) ORDER BY created_at DESC) FROM public.combos WHERE user_id = owner_id
    ), '[]'),
    'notes', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', id, 'title', title, 'body', body, 'updatedOn', updated_on)
        ORDER BY updated_on DESC) FROM public.notes WHERE user_id = owner_id
    ), '[]'),
    'wishlist', COALESCE((
      SELECT jsonb_object_agg(category, note) FROM public.wishlist WHERE user_id = owner_id
    ), '{}'),
    'layers', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', id, 'key', key, 'label', label, 'shortLabel', short_label,
        'sortOrder', sort_order) ORDER BY sort_order) FROM public.layers WHERE user_id = owner_id
    ), '[]'),
    'vibes', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'color', color)
        ORDER BY sort_order) FROM public.vibes WHERE user_id = owner_id
    ), '[]'),
    'wishCategories', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'sortOrder', sort_order)
        ORDER BY sort_order) FROM public.wish_categories WHERE user_id = owner_id
    ), '[]')
  ) FROM public.shared_pages WHERE user_id = owner_id;
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION public.shared_page(text) FROM PUBLIC;
--> statement-breakpoint
GRANT USAGE ON SCHEMA public TO anonymous;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION public.shared_page(text) TO anonymous, authenticated;
