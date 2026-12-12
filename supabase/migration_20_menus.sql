-- ══════════════════════════════════════════════════════════════════
--  Migration 20 — Menüs (Gänge mit Rezepten, teilbar per Code)
-- ══════════════════════════════════════════════════════════════════

-- ── 1. Code-Generator ────────────────────────────────────────────
-- 6 Zeichen aus 32 gut lesbaren Zeichen (ohne 0/O/1/I), Zufall aus
-- gen_random_uuid() (kryptografisch). Wiederholt bei Kollision.
-- security definer, damit die Kollisionsprüfung die Codes aller User
-- sieht (RLS würde sonst nur die eigenen zeigen). Gibt nur einen
-- freien Zufallscode zurück, verrät also nichts.
create or replace function generate_menu_code()
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea;
  code  text;
  i     int;
begin
  loop
    bytes := uuid_send(gen_random_uuid());
    code := '';
    for i in 0..5 loop
      code := code || substr(alphabet, (get_byte(bytes, i) % 32) + 1, 1);
    end loop;
    exit when not exists (select 1 from menus where share_code = code);
  end loop;
  return code;
end;
$$;

-- ── 2. Tabellen ──────────────────────────────────────────────────
create table if not exists menus (
  id          uuid default gen_random_uuid() primary key,
  user_id     uuid references auth.users(id) on delete cascade not null default auth.uid(),
  title       text not null check (char_length(title) between 1 and 120),
  event_date  date,
  note        text check (note is null or char_length(note) <= 500),
  share_code  text not null unique default generate_menu_code(),
  is_shared   boolean not null default false,
  created_at  timestamptz default now(),
  updated_at  timestamptz default now()
);

create index if not exists menus_user_idx on menus (user_id);

create table if not exists menu_items (
  id          uuid default gen_random_uuid() primary key,
  menu_id     uuid references menus(id) on delete cascade not null,
  position    int not null default 0,
  course      text check (course is null or char_length(course) <= 60),
  recipe_id   uuid references recipes(id) on delete set null,
  -- Anzeigename: Freitext oder Schnappschuss des Rezeptnamens
  -- (bleibt stehen, falls das Rezept gelöscht wird)
  title       text check (title is null or char_length(title) <= 120),
  note        text check (note is null or char_length(note) <= 300),
  created_at  timestamptz default now()
);

create index if not exists menu_items_menu_idx on menu_items (menu_id, position);

-- ── 3. RLS: nur der Owner ────────────────────────────────────────
alter table menus      enable row level security;
alter table menu_items enable row level security;

drop policy if exists "Eigene Menüs verwalten" on menus;
create policy "Eigene Menüs verwalten"
  on menus for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Gänge eigener Menüs verwalten" on menu_items;
create policy "Gänge eigener Menüs verwalten"
  on menu_items for all
  using (exists (select 1 from menus m where m.id = menu_id and m.user_id = auth.uid()))
  with check (exists (select 1 from menus m where m.id = menu_id and m.user_id = auth.uid()));

-- ── 4. Gänge speichern (eine Transaktion) ────────────────────────
-- Läuft mit den Rechten des Aufrufers, RLS greift also weiterhin.
create or replace function save_menu_items(p_menu_id uuid, p_items jsonb)
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  if not exists (select 1 from menus where id = p_menu_id and user_id = auth.uid()) then
    raise exception 'Menü nicht gefunden';
  end if;

  delete from menu_items where menu_id = p_menu_id;

  insert into menu_items (menu_id, position, course, recipe_id, title, note)
  select
    p_menu_id,
    (t.ord - 1)::int,
    nullif(trim(t.e->>'course'), ''),
    nullif(t.e->>'recipe_id', '')::uuid,
    nullif(trim(t.e->>'title'), ''),
    nullif(trim(t.e->>'note'), '')
  from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) with ordinality as t(e, ord);

  update menus set updated_at = now() where id = p_menu_id;
end;
$$;

-- ── 5. Neuen Code erzeugen (alter Code funktioniert danach nicht mehr)
create or replace function regenerate_menu_code(p_menu_id uuid)
returns text
language plpgsql
security invoker
set search_path = public
as $$
declare
  new_code text;
begin
  update menus
     set share_code = generate_menu_code(), updated_at = now()
   where id = p_menu_id and user_id = auth.uid()
  returning share_code into new_code;

  if new_code is null then
    raise exception 'Menü nicht gefunden';
  end if;
  return new_code;
end;
$$;

-- ── 6. Öffentlicher Lesezugriff über den Code ────────────────────
-- Einziger Weg für Gäste (ohne Login) an ein Menü. Liefert nur
-- geteilte Menüs. Volles Rezept nur für Rezepte des Menü-Owners
-- oder öffentliche Rezepte; sonst nur der gespeicherte Name.
create or replace function get_shared_menu(p_code text)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select json_build_object(
    'title',      m.title,
    'event_date', m.event_date,
    'note',       m.note,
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

revoke all on function save_menu_items(uuid, jsonb) from public, anon;
grant execute on function save_menu_items(uuid, jsonb) to authenticated;

revoke all on function regenerate_menu_code(uuid) from public, anon;
grant execute on function regenerate_menu_code(uuid) to authenticated;
