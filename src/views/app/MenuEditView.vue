<template>
  <div class="view active menu-edit">
    <button class="back-link" @click="router.push('/menus')"><i class="ti ti-arrow-left"></i>zurück zu den Menüs</button>

    <div class="page-hero">
      <div class="hero-eyebrow">{{ isNew ? 'neues Menü' : 'Menü bearbeiten' }}</div>
      <h1 class="hero-title"><em>{{ form.title.trim() || 'Ohne Titel' }}</em></h1>
      <div class="ornament-rule"><div class="rule-line"></div><div class="rule-diamond"></div><div class="rule-line"></div></div>
    </div>

    <template v-if="ready">
      <!-- ── Grunddaten ───────────────────────── -->
      <section class="menu-edit-section">
        <div v-if="!coverPreview" class="upload-area menu-cover-upload" @click="coverInput?.click()">
          <i class="ti ti-photo-plus"></i><span>Titelbild hochladen</span>
        </div>
        <div v-else class="menu-cover-edit">
          <img :src="coverPreview" class="cover-preview" alt="Titelbild" @click="coverInput?.click()">
          <div class="menu-cover-buttons">
            <button class="inst-tool-btn" @click="coverInput?.click()"><i class="ti ti-photo-edit"></i>Ändern</button>
            <button class="inst-tool-btn" @click="removeCover"><i class="ti ti-trash"></i>Entfernen</button>
          </div>
        </div>
        <input ref="coverInput" type="file" accept="image/*" style="display:none" @change="onCoverChange">

        <div class="form-group">
          <label class="form-label" for="menu-title">Titel</label>
          <input id="menu-title" class="form-input" v-model="form.title" maxlength="120" placeholder="z.B. Heiligabend 2026">
        </div>
        <div class="menu-edit-row">
          <div class="form-group">
            <label class="form-label" for="menu-date">Datum <span class="form-optional">(optional)</span></label>
            <input id="menu-date" class="form-input" type="date" v-model="form.event_date">
          </div>
        </div>
        <div class="form-group">
          <label class="form-label" for="menu-note">Notiz für die Gäste <span class="form-optional">(optional)</span></label>
          <textarea id="menu-note" class="form-textarea" rows="2" v-model="form.note" maxlength="500" placeholder="z.B. Apéro ab 18 Uhr"></textarea>
        </div>
      </section>

      <!-- ── Gänge ────────────────────────────── -->
      <section class="menu-edit-section">
        <h3 class="sec-title">Gänge</h3>

        <p v-if="!items.length" class="menu-empty-hint">Noch keine Gänge. Füg den ersten hinzu.</p>

        <Draggable
          v-model="items"
          :item-key="i => i._key"
          handle=".course-drag-handle"
          animation="150"
          class="course-list"
        >
          <template #item="{ element: item, index }">
            <div class="course-row">
              <i class="ti ti-grip-vertical course-drag-handle" title="Ziehen zum Sortieren"></i>

              <div class="course-fields">
                <input
                  class="form-input course-label-input" v-model="item.course"
                  list="course-suggestions" maxlength="60" placeholder="Gang, z.B. Vorspeise"
                >

                <div v-if="item.recipe_id" class="course-recipe">
                  <i class="ti ti-book"></i>
                  <span class="course-recipe-name">{{ recipeMap[item.recipe_id]?.name || item.title }}</span>
                  <button class="btn-icon course-recipe-clear" title="Rezept entfernen" @click="clearRecipe(item)">
                    <i class="ti ti-x"></i>
                  </button>
                </div>
                <div v-else class="course-free">
                  <input class="form-input" v-model="item.title" maxlength="120" placeholder="Gericht (Freitext) …">
                  <button class="inst-tool-btn" @click="openPicker(index)"><i class="ti ti-book"></i>Rezept wählen</button>
                </div>

                <p v-if="isForeignHidden(item)" class="course-warn">
                  <i class="ti ti-lock"></i>Nicht dein Rezept und nicht öffentlich: Gäste sehen nur den Namen.
                </p>

                <input
                  v-if="item.showNote || item.note" class="form-input course-note-input" v-model="item.note"
                  maxlength="300" placeholder="Notiz zum Gang, z.B. vegetarische Variante"
                >
              </div>

              <div class="course-actions">
                <button v-if="!item.showNote && !item.note" class="btn-icon" title="Notiz hinzufügen" @click="item.showNote = true">
                  <i class="ti ti-note"></i>
                </button>
                <button class="btn-icon danger" title="Gang entfernen" @click="removeItem(index)">
                  <i class="ti ti-trash"></i>
                </button>
              </div>
            </div>
          </template>
        </Draggable>

        <datalist id="course-suggestions">
          <option v-for="c in COURSE_SUGGESTIONS" :key="c" :value="c"></option>
        </datalist>

        <button class="nav-item-add menu-add-course" @click="addItem">
          <i class="ti ti-plus"></i>Gang hinzufügen
        </button>
      </section>

      <div class="form-actions menu-edit-actions">
        <button v-if="!isNew" class="btn-cancel menu-delete-btn" @click="deleteModalOpen = true">
          <i class="ti ti-trash"></i>Löschen
        </button>
        <span class="menu-edit-spacer"></span>
        <button class="btn-save" :disabled="saving || !form.title.trim()" @click="save">
          <i class="ti ti-check"></i>{{ saving ? 'Wird gespeichert…' : 'Speichern' }}
        </button>
      </div>

      <!-- ── Teilen ───────────────────────────── -->
      <section class="menu-edit-section menu-share">
        <h3 class="sec-title">Teilen</h3>

        <p v-if="isNew" class="menu-empty-hint">Speichere das Menü zuerst, dann kannst du es teilen.</p>

        <template v-else>
          <label class="menu-share-toggle">
            <input type="checkbox" :checked="menu.is_shared" :disabled="shareBusy" @change="toggleShare">
            <span>Menü per Code teilen</span>
          </label>
          <p class="form-hint">Wer den Code oder Link hat, sieht das Menü ohne Login. Deine eigenen Rezepte darin auch komplett.</p>

          <div v-if="menu.is_shared" class="menu-share-box">
            <div class="menu-share-code">{{ menu.share_code }}</div>
            <div class="menu-share-link">{{ link }}</div>
            <div class="menu-share-buttons">
              <button class="inst-tool-btn" @click="copyLink"><i class="ti ti-copy"></i>Link kopieren</button>
              <a class="inst-tool-btn" :href="link" target="_blank" rel="noopener"><i class="ti ti-external-link"></i>Gäste-Ansicht öffnen</a>
              <button class="inst-tool-btn" :disabled="shareBusy" @click="newCode"><i class="ti ti-refresh"></i>Neuer Code</button>
            </div>
          </div>
        </template>
      </section>
    </template>

    <!-- Rezept-Auswahl -->
    <div v-if="pickerIndex !== null" class="modal-overlay" @click.self="closePicker">
      <div class="modal">
        <div class="modal-header">
          <h3>Rezept wählen</h3>
          <button class="btn-icon" @click="closePicker"><i class="ti ti-x"></i></button>
        </div>
        <div class="modal-body">
          <div class="search-box" style="margin-bottom:12px">
            <i class="ti ti-search"></i>
            <input ref="pickerSearchEl" type="text" v-model="pickerSearch" placeholder="Rezept suchen…">
          </div>
          <div v-if="!pickerResults.length" class="empty-state" style="padding:20px">
            <p class="empty-sub">{{ recipes.length ? 'Keine Treffer.' : 'Keine Rezepte in deiner Sammlung.' }}</p>
          </div>
          <div v-else class="picker-list">
            <button v-for="r in pickerResults" :key="r.id" class="picker-item" @click="pickRecipe(r)">
              <span class="picker-name">{{ r.name }}</span>
              <span class="picker-meta">
                {{ r.category || '' }}<template v-if="r.user_id !== authStore.userId"> · von {{ authStore.usernameById(r.user_id) || 'jemand anderem' }}</template>
              </span>
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Löschen bestätigen -->
    <div v-if="deleteModalOpen" class="modal-overlay" @click.self="deleteModalOpen = false">
      <div class="modal confirm-modal">
        <div class="confirm-modal-body">
          <i class="ti ti-trash confirm-modal-icon"></i>
          <h3 class="confirm-modal-title">Menü löschen?</h3>
          <p class="confirm-modal-text">„{{ menu?.title }}" wird unwiderruflich gelöscht. Der Code funktioniert danach nicht mehr.</p>
        </div>
        <div class="confirm-modal-actions">
          <button class="btn-cancel" @click="deleteModalOpen = false">Abbrechen</button>
          <button class="btn-danger" @click="confirmDelete"><i class="ti ti-trash"></i>Löschen</button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted, nextTick } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Draggable from 'vuedraggable'
import { useAuthStore } from '../../stores/auth'
import {
  getMenu, createMenu, updateMenu, deleteMenu, saveMenuItems, regenerateMenuCode,
  getOwnAndSavedRecipes, uploadImage,
} from '../../lib/supabase'
import { COURSE_SUGGESTIONS, menuLink } from '../../lib/menus'
import { showToast } from '../../lib/toast'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()

const isNew = computed(() => !route.params.id)
const ready = ref(false)
const saving = ref(false)
const shareBusy = ref(false)
const deleteModalOpen = ref(false)

const menu = ref(null)
const form = reactive({ title: '', event_date: '', note: '' })
const items = ref([])
const recipes = ref([])
const recipeMap = computed(() => Object.fromEntries(recipes.value.map(r => [r.id, r])))

let keySeq = 0
function newItem(fields = {}) {
  return { _key: `k${++keySeq}`, course: '', recipe_id: null, title: '', note: '', showNote: false, ...fields }
}

const link = computed(() => menu.value ? menuLink(menu.value.share_code) : '')

// ── Titelbild ────────────────────────────────
const coverInput = ref(null)
const coverFile = ref(null)
const coverPreview = ref('')

function onCoverChange(e) {
  const file = e.target.files[0]
  if (!file) return
  coverFile.value = file
  coverPreview.value = URL.createObjectURL(file)
  e.target.value = ''
}
function removeCover() {
  coverFile.value = null
  coverPreview.value = ''
}

onMounted(async () => {
  try {
    if (!authStore.loaded) await authStore.load()
    const [loadedRecipes, loadedMenu] = await Promise.all([
      getOwnAndSavedRecipes(authStore.userId),
      isNew.value ? Promise.resolve(null) : getMenu(route.params.id),
    ])
    recipes.value = loadedRecipes || []
    if (loadedMenu) applyMenu(loadedMenu)
    else items.value = [newItem({ course: 'Vorspeise' }), newItem({ course: 'Hauptgang' }), newItem({ course: 'Dessert' })]
    ready.value = true
  } catch (e) {
    showToast('Menü konnte nicht geladen werden.', 'error')
    router.push('/menus')
  }
})

function applyMenu(m) {
  menu.value = m
  form.title = m.title || ''
  form.event_date = m.event_date || ''
  form.note = m.note || ''
  coverFile.value = null
  coverPreview.value = m.cover_image_url || ''
  items.value = (m.menu_items || []).map(i => newItem({
    course: i.course || '', recipe_id: i.recipe_id, title: i.title || '', note: i.note || '',
  }))
}

function isForeignHidden(item) {
  const r = item.recipe_id && recipeMap.value[item.recipe_id]
  return !!r && r.user_id !== authStore.userId && r.visibility !== 'public'
}

function addItem() { items.value.push(newItem()) }
function removeItem(index) { items.value.splice(index, 1) }
function clearRecipe(item) { item.recipe_id = null; item.title = '' }

// ── Rezept-Auswahl ───────────────────────────
const pickerIndex = ref(null)
const pickerSearch = ref('')
const pickerSearchEl = ref(null)
const pickerResults = computed(() => {
  const q = pickerSearch.value.trim().toLowerCase()
  const list = q
    ? recipes.value.filter(r => r.name?.toLowerCase().includes(q) || (r.tags || []).some(t => t.toLowerCase().includes(q)))
    : recipes.value
  return [...list].sort((a, b) => a.name.localeCompare(b.name, 'de')).slice(0, 60)
})

async function openPicker(index) {
  pickerIndex.value = index
  pickerSearch.value = items.value[index]?.title || ''
  await nextTick()
  pickerSearchEl.value?.focus()
}
function closePicker() { pickerIndex.value = null }
function pickRecipe(r) {
  const item = items.value[pickerIndex.value]
  if (item) { item.recipe_id = r.id; item.title = r.name }
  closePicker()
}

// ── Speichern ────────────────────────────────
async function save() {
  if (!form.title.trim()) return
  saving.value = true
  try {
    // Neues Bild erst beim Speichern hochladen (wie beim Rezept-Titelbild).
    let coverUrl = coverPreview.value || null
    if (coverFile.value) {
      const path = `menus/${Date.now()}-${coverFile.value.name.replace(/\s/g, '_')}`
      coverUrl = await uploadImage(coverFile.value, path)
    }
    const fields = {
      title: form.title.trim(),
      event_date: form.event_date || null,
      note: form.note.trim() || null,
      cover_image_url: coverUrl,
    }
    const wasNew = isNew.value
    const saved = wasNew
      ? await createMenu(authStore.userId, fields)
      : await updateMenu(menu.value.id, fields)

    // Leere Zeilen (weder Rezept noch Gericht) fallen weg.
    const toSave = items.value
      .filter(i => i.recipe_id || i.title.trim())
      .map(i => ({ ...i, title: i.recipe_id ? (recipeMap.value[i.recipe_id]?.name || i.title) : i.title.trim() }))
    await saveMenuItems(saved.id, toSave)

    showToast('Menü gespeichert.')
    // /menus/new und /menus/:id nutzen dieselbe Komponente, Vue verwendet
    // sie weiter (kein neues onMounted) — darum hier selbst neu laden.
    if (wasNew) await router.replace(`/menus/${saved.id}`)
    applyMenu(await getMenu(saved.id))
  } catch (e) {
    showToast('Menü konnte nicht gespeichert werden.', 'error')
  } finally {
    saving.value = false
  }
}

// ── Teilen ───────────────────────────────────
async function toggleShare() {
  shareBusy.value = true
  try {
    const updated = await updateMenu(menu.value.id, { is_shared: !menu.value.is_shared })
    menu.value = { ...menu.value, ...updated }
    showToast(updated.is_shared ? 'Menü wird geteilt.' : 'Teilen beendet, der Code funktioniert nicht mehr.')
  } catch (e) {
    showToast('Konnte nicht geändert werden.', 'error')
  } finally {
    shareBusy.value = false
  }
}

async function newCode() {
  shareBusy.value = true
  try {
    const code = await regenerateMenuCode(menu.value.id)
    menu.value = { ...menu.value, share_code: code }
    showToast('Neuer Code erstellt, der alte funktioniert nicht mehr.')
  } catch (e) {
    showToast('Neuer Code konnte nicht erstellt werden.', 'error')
  } finally {
    shareBusy.value = false
  }
}

async function copyLink() {
  try {
    await navigator.clipboard.writeText(link.value)
    showToast('Link kopiert.')
  } catch {
    showToast('Kopieren nicht möglich, bitte von Hand markieren.', 'error')
  }
}

// ── Löschen ──────────────────────────────────
async function confirmDelete() {
  deleteModalOpen.value = false
  try {
    await deleteMenu(menu.value.id)
    showToast('Menü gelöscht.')
    router.push('/menus')
  } catch (e) {
    showToast('Menü konnte nicht gelöscht werden.', 'error')
  }
}
</script>
