-- ══════════════════════════════════════════════════════════════════
--  Migration 23 — Eigenes Profil: nur harmlose Spalten änderbar
-- ══════════════════════════════════════════════════════════════════
-- Vorher: jeder eingeloggte User konnte am eigenen Profil jede Spalte
-- ändern, auch is_admin, und sich so selbst zum Admin machen (die
-- Policy "Eigenes Profil bearbeiten" prüft nur die Zeile, nicht die
-- Spalte). Jetzt: nur die Felder, die ProfileEditView schreibt.
-- Neue änderbare Profil-Spalten müssen hier explizit ergänzt werden.
-- Admins werden nur noch direkt im Supabase-Dashboard gesetzt.

revoke update on public.profiles from anon, authenticated;

grant update (username, bio, avatar_url, avatar_color)
  on public.profiles to authenticated;
