-- ══════════════════════════════════════════════════════════════════
--  Migration 22 — Bilder nur vom Eigentümer löschbar
-- ══════════════════════════════════════════════════════════════════
-- Vorher: jeder eingeloggte User konnte jede Datei im Bucket
-- 'recipe-images' löschen (Policy prüfte nur bucket + eingeloggt).
-- Jetzt: nur wer die Datei hochgeladen hat (storage.objects.owner_id,
-- von Supabase beim Upload automatisch gesetzt). Die App selbst
-- löscht aktuell keine Bilder, das ändert also nichts am Verhalten.

drop policy if exists "Bilder löschen nur Auth" on storage.objects;
drop policy if exists "Eigene Bilder löschen" on storage.objects;

create policy "Eigene Bilder löschen"
  on storage.objects for delete
  using (bucket_id = 'recipe-images' and owner_id = auth.uid()::text);
