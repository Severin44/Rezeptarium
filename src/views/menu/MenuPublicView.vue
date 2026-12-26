<template>
  <div ref="stageEl" class="menu-public menu-stage">
    <div class="menu-stage-tools">
      <button v-if="canFullscreen" class="btn-icon" :title="isFullscreen ? 'Vollbild beenden' : 'Vollbild'" @click="toggleFullscreen">
        <i :class="isFullscreen ? 'ti ti-minimize' : 'ti ti-maximize'"></i>
      </button>
    </div>

    <div v-if="state === 'loading'" class="menu-stage-msg">
      <i class="ti ti-loader-2 spin"></i>
    </div>

    <div v-else-if="state === 'missing'" class="menu-stage-msg">
      <h1 class="menu-stage-title"><em>Kein Menü gefunden</em></h1>
      <p class="menu-stage-note">Den Code „{{ code }}" gibt es nicht, oder das Menü wird nicht mehr geteilt.</p>
      <button class="btn-save menu-stage-btn" @click="router.push('/m')"><i class="ti ti-keyboard"></i>Anderen Code eingeben</button>
    </div>

    <div v-else-if="state === 'error'" class="menu-stage-msg">
      <h1 class="menu-stage-title"><em>Das hat nicht geklappt</em></h1>
      <p class="menu-stage-note">Das Menü konnte nicht geladen werden. Prüf die Internetverbindung und versuch es nochmals.</p>
      <button class="btn-save menu-stage-btn" @click="load"><i class="ti ti-refresh"></i>Nochmals versuchen</button>
    </div>

    <!-- ── Rezept eines Gangs ──────────────────── -->
    <article v-else-if="activeItem" class="menu-recipe">
      <button class="back-link menu-back" @click="closeRecipe"><i class="ti ti-arrow-left"></i>zurück zum Menü</button>

      <div v-if="activeItem.recipe.cover_image_url" class="menu-recipe-cover"
        :style="{ backgroundImage: `url('${activeItem.recipe.cover_image_url}')` }"></div>

      <div class="menu-recipe-eyebrow">{{ activeItem.course || menu.title }}</div>
      <h1 class="menu-recipe-title">{{ activeItem.recipe.name }}</h1>

      <div class="detail-chips menu-recipe-chips">
        <span v-if="activeItem.recipe.prep_time" class="chip"><i class="ti ti-clock"></i>{{ activeItem.recipe.prep_time }} Min. Vorbereitung</span>
        <span v-if="activeItem.recipe.cook_time" class="chip"><i class="ti ti-flame"></i>{{ activeItem.recipe.cook_time }} Min. {{ activeItem.recipe.category === 'Backen' ? 'Backen' : 'Kochen' }}</span>
        <span v-if="activeItem.recipe.servings" class="chip"><i class="ti ti-users"></i>{{ activeItem.recipe.servings }} Portionen</span>
      </div>

      <div class="ornament-rule"><div class="rule-line"></div><div class="rule-diamond"></div><div class="rule-line"></div></div>

      <div class="menu-recipe-body">
        <section class="detail-section">
          <h3 class="sec-title">Zutaten</h3>
          <div class="ing-list" v-html="renderIngredients(activeItem.recipe.ingredients)"></div>
        </section>
        <section class="detail-section">
          <h3 class="sec-title">Zubereitung</h3>
          <div class="inst-content" v-html="renderInstructions(activeItem.recipe.instructions, {})"></div>
        </section>
        <section v-if="activeItem.recipe.notes" class="detail-section">
          <h3 class="sec-title">Tipps & Notizen</h3>
          <div class="inst-content" v-html="renderNotes(activeItem.recipe.notes)"></div>
        </section>
      </div>
    </article>

    <!-- ── Menükarte ───────────────────────────── -->
    <main v-else class="menu-card-sheet">
      <div v-if="menu.cover_image_url" class="menu-sheet-cover"
        :style="{ backgroundImage: `url('${menu.cover_image_url}')` }"></div>
      <div class="menu-sheet-eyebrow">{{ menu.event_date ? formatMenuDate(menu.event_date) : 'Menü' }}</div>
      <h1 class="menu-stage-title"><em>{{ menu.title }}</em></h1>
      <div class="app-divider"><span>❧</span></div>
      <p v-if="menu.note" class="menu-stage-note">{{ menu.note }}</p>

      <ol class="menu-courses">
        <li v-for="item in menu.items" :key="item.id">
          <component
            :is="item.recipe ? 'button' : 'div'"
            class="menu-course" :class="{ clickable: !!item.recipe }"
            @click="item.recipe && openRecipe(item)"
          >
            <span v-if="item.course" class="menu-course-label">{{ item.course }}</span>
            <span class="menu-course-title">{{ item.title }}</span>
            <span v-if="item.note" class="menu-course-note">{{ item.note }}</span>
            <span v-if="item.recipe" class="menu-course-hint"><i class="ti ti-book"></i>Rezept ansehen</span>
          </component>
        </li>
      </ol>

      <p v-if="!menu.items.length" class="menu-stage-note">Noch keine Gänge eingetragen.</p>

      <div class="menu-stage-footer"><em>Rezeptarium</em></div>
    </main>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onBeforeUnmount, watch, nextTick } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { getSharedMenu } from '../../lib/supabase'
import { formatMenuDate, normalizeCode } from '../../lib/menus'
import { renderIngredients, renderInstructions, renderNotes } from '../../lib/parser'

const route = useRoute()
const router = useRouter()

const state = ref('loading') // loading | ready | missing | error
const menu = ref(null)
const code = computed(() => normalizeCode(route.params.code))

// Geöffneter Gang steht in der URL (?gang=<id>), damit "Zurück" im
// Browser bzw. auf dem Gerät zum Menü führt.
const activeItem = computed(() => {
  const id = route.query.gang
  if (!id || !menu.value) return null
  return menu.value.items.find(i => i.id === id && i.recipe) || null
})

async function load() {
  state.value = 'loading'
  try {
    const data = await getSharedMenu(code.value)
    if (!data) { state.value = 'missing'; return }
    menu.value = data
    document.title = `${data.title} · Rezeptarium`
    state.value = 'ready'
  } catch (e) {
    state.value = 'error'
  }
}

function openRecipe(item) {
  router.push({ query: { gang: item.id } })
  window.scrollTo({ top: 0 })
}
function closeRecipe() {
  router.push({ query: {} })
  window.scrollTo({ top: 0 })
}

// ── Vollbild ─────────────────────────────────
const canFullscreen = !!document.documentElement.requestFullscreen
const isFullscreen = ref(false)
function onFullscreenChange() { isFullscreen.value = !!document.fullscreenElement; scheduleFit() }
async function toggleFullscreen() {
  try {
    if (document.fullscreenElement) await document.exitFullscreen()
    else await document.documentElement.requestFullscreen()
  } catch { /* vom Gerät nicht erlaubt */ }
}

// ── Menükarte passt auf einen Bildschirm ─────
// Ab Tablet-/TV-Breite: ist die Karte höher als der Bildschirm, zuerst
// einspaltig schrittweise verkleinern (ab 4 Gängen bis 75 %, sonst bis
// 55 %). Reicht das nicht: zwei Spalten, wieder ab voller Grösse.
// Auf dem Handy im Hochformat bleibt es einspaltig und scrollt.
const stageEl = ref(null)
const FIT_MIN_WIDTH = 700
const FIT_MIN_SCALE = 0.55
const FIT_MIN_SCALE_ONE_COL = 0.75 // ab 4 Gängen
let fitFrame = 0

function fitToScreen() {
  const el = stageEl.value
  if (!el) return
  el.classList.remove('two-cols')
  el.style.setProperty('--menu-scale', '1')
  if (state.value !== 'ready' || activeItem.value || window.innerWidth < FIT_MIN_WIDTH) return

  const overflows = () => el.scrollHeight > window.innerHeight + 1
  const shrinkTo = (min) => {
    let scale = 1
    el.style.setProperty('--menu-scale', '1')
    while (overflows() && scale > min) {
      scale = Math.round((scale - 0.05) * 100) / 100
      el.style.setProperty('--menu-scale', String(scale))
    }
    return !overflows()
  }

  const count = menu.value?.items?.length || 0
  if (shrinkTo(count > 3 ? FIT_MIN_SCALE_ONE_COL : FIT_MIN_SCALE) || count < 2) return
  el.classList.add('two-cols')
  shrinkTo(FIT_MIN_SCALE)
}
function scheduleFit() {
  cancelAnimationFrame(fitFrame)
  fitFrame = requestAnimationFrame(() => nextTick(fitToScreen))
}
watch([state, activeItem, menu], scheduleFit)

// ── Bildschirm wach halten (Fernseher, Küche) ─
let wakeLock = null
async function requestWakeLock() {
  try {
    if ('wakeLock' in navigator && document.visibilityState === 'visible') {
      wakeLock = await navigator.wakeLock.request('screen')
    }
  } catch { /* nicht unterstützt oder abgelehnt */ }
}
function onVisibilityChange() {
  if (document.visibilityState === 'visible') requestWakeLock()
}

onMounted(() => {
  load()
  requestWakeLock()
  document.addEventListener('visibilitychange', onVisibilityChange)
  document.addEventListener('fullscreenchange', onFullscreenChange)
  window.addEventListener('resize', scheduleFit)
  document.fonts?.ready?.then(scheduleFit)
})
onBeforeUnmount(() => {
  wakeLock?.release?.()
  document.removeEventListener('visibilitychange', onVisibilityChange)
  document.removeEventListener('fullscreenchange', onFullscreenChange)
  window.removeEventListener('resize', scheduleFit)
  cancelAnimationFrame(fitFrame)
  document.title = 'Rezeptarium'
})
watch(() => route.params.code, (c, old) => { if (c && c !== old) load() })
</script>
