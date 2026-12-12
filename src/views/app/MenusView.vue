<template>
  <div class="view active">
    <div class="page-hero">
      <div class="hero-eyebrow">für Gäste und besondere Tage</div>
      <h1 class="hero-title">🍽️ <em>Menüs</em></h1>
      <div class="ornament-rule"><div class="rule-line"></div><div class="rule-diamond"></div><div class="rule-line"></div></div>
    </div>

    <div class="toolbar">
      <button class="btn-save" @click="router.push('/menus/new')">
        <i class="ti ti-plus"></i>Neues Menü
      </button>
      <button class="btn-cancel menu-code-link" @click="router.push('/m')">
        <i class="ti ti-keyboard"></i>Code eingeben
      </button>
    </div>

    <div v-if="loaded && !menus.length" class="empty-state">
      <p class="empty-title">Noch keine Menüs</p>
      <p class="empty-sub">Stell ein Menü für einen Anlass zusammen, zum Beispiel für Heiligabend, und zeig es deinen Gästen per Code.</p>
    </div>

    <div v-else class="menu-list">
      <button
        v-for="m in sorted" :key="m.id"
        class="menu-card" :class="{ past: isPastMenu(m) }"
        @click="router.push(`/menus/${m.id}`)"
      >
        <div v-if="m.cover_image_url" class="menu-card-thumb" :style="{ backgroundImage: `url('${m.cover_image_url}')` }"></div>
        <div v-else class="menu-card-thumb menu-card-thumb-empty"><i class="ti ti-tools-kitchen-2"></i></div>
        <div class="menu-card-main">
          <div class="menu-card-title">{{ m.title }}</div>
          <div class="menu-card-meta">
            <span v-if="m.event_date"><i class="ti ti-calendar"></i>{{ formatMenuDate(m.event_date) }}</span>
            <span><i class="ti ti-list"></i>{{ m.item_count }} {{ m.item_count === 1 ? 'Gang' : 'Gänge' }}</span>
          </div>
        </div>
        <span v-if="m.is_shared" class="chip chip-vis menu-card-code" title="Geteilt">
          <i class="ti ti-share"></i>{{ m.share_code }}
        </span>
        <i class="ti ti-chevron-right menu-card-arrow"></i>
      </button>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../../stores/auth'
import { getMyMenus } from '../../lib/supabase'
import { formatMenuDate, sortMenus, isPastMenu } from '../../lib/menus'
import { showToast } from '../../lib/toast'

const router = useRouter()
const authStore = useAuthStore()

const menus = ref([])
const loaded = ref(false)
const sorted = computed(() => sortMenus(menus.value))

onMounted(async () => {
  try {
    if (!authStore.loaded) await authStore.load()
    menus.value = await getMyMenus(authStore.userId)
  } catch (e) {
    showToast('Menüs konnten nicht geladen werden.', 'error')
  } finally {
    loaded.value = true
  }
})
</script>
