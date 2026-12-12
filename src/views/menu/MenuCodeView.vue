<template>
  <div class="login-wrap menu-public">
    <div class="login-card menu-code-card">
      <div class="login-title"><em>Menü anzeigen</em></div>
      <div class="login-subtitle">gib den Code ein, den du bekommen hast</div>
      <div class="app-divider"><span>❧</span></div>

      <input
        ref="inputEl"
        class="form-input menu-code-input"
        :value="code"
        inputmode="text" autocomplete="off" autocapitalize="characters" spellcheck="false"
        placeholder="K7F2QM"
        aria-label="Menü-Code"
        @input="onInput"
        @keydown.enter="open"
      >
      <button class="btn-save menu-code-btn" :disabled="!isCompleteCode(code)" @click="open">
        <i class="ti ti-arrow-right"></i>Menü öffnen
      </button>
      <p class="menu-code-hint">6 Zeichen, Gross- oder Kleinschreibung egal.</p>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { normalizeCode, isCompleteCode } from '../../lib/menus'

const router = useRouter()
const code = ref('')
const inputEl = ref(null)

function onInput(e) {
  code.value = normalizeCode(e.target.value)
  e.target.value = code.value
}

function open() {
  if (isCompleteCode(code.value)) router.push(`/m/${code.value}`)
}

onMounted(() => inputEl.value?.focus())
</script>
