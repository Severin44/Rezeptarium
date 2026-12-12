-- ══════════════════════════════════════════════════════════════════
--  Migration 21 — Titelbild für Menüs
-- ══════════════════════════════════════════════════════════════════

alter table menus add column if not exists cover_image_url text;

-- get_shared_menu liefert jetzt auch das Titelbild des Menüs.
create or replace function get_shared_menu(p_code text)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select json_build_object(
    'title',           m.title,
    'event_date',      m.event_date,
    'note',            m.note,
    'cover_image_url', m.cover_image_url,
    'items', coalesce((
      select json_agg(
        json_build_object(
          'id',     i.id,
          'course', i.course,
          'note',   i.note,
          'title',  coalesce(
                      case when r.id is not null and (r.user_id = m.user_id or r.visibility = 'public')
                           then r.name end,
                      i.title),
          'recipe', case when r.id is not null and (r.user_id = m.user_id or r.visibility = 'public')
                      then json_build_object(
                        'id',              r.id,
                        'name',            r.name,
                        'category',        r.category,
                        'cover_image_url', r.cover_image_url,
                        'prep_time',       r.prep_time,
                        'cook_time',       r.cook_time,
                        'servings',        r.servings,
                        'ingredients',     r.ingredients,
                        'instructions',    r.instructions,
                        'notes',           r.notes)
                    end
        ) order by i.position)
      from menu_items i
      left join recipes r on r.id = i.recipe_id
      where i.menu_id = m.id
    ), '[]'::json)
  )
  from menus m
  where m.share_code = upper(trim(p_code))
    and m.is_shared;
$$;

revoke all on function get_shared_menu(text) from public;
grant execute on function get_shared_menu(text) to anon, authenticated;
