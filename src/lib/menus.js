// ─────────────────────────────────────────────
//  Menüs: kleine Helfer für Ansichten
// ─────────────────────────────────────────────

export const COURSE_SUGGESTIONS = [
  'Apéro', 'Vorspeise', 'Suppe', 'Salat', 'Zwischengang',
  'Hauptgang', 'Beilage', 'Dessert', 'Käse', 'Getränke',
]

// Gleiche Zeichen wie generate_menu_code() in der DB (ohne 0/O/1/I).
const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

export function normalizeCode(input) {
  return String(input || '')
    .toUpperCase()
    .split('')
    .filter(c => CODE_ALPHABET.includes(c))
    .join('')
    .slice(0, 6)
}

export function isCompleteCode(code) {
  return code.length === 6
}

export function menuLink(code) {
  return `${window.location.origin}/m/${code}`
}

// "2026-12-24" → "Donnerstag, 24. Dezember 2026"
export function formatMenuDate(isoDate, { weekday = true } = {}) {
  if (!isoDate) return ''
  const d = new Date(`${isoDate}T00:00:00`)
  if (Number.isNaN(d.getTime())) return ''
  return d.toLocaleDateString('de-CH', {
    ...(weekday ? { weekday: 'long' } : {}),
    day: 'numeric', month: 'long', year: 'numeric',
  })
}

function todayIso() {
  const d = new Date()
  const pad = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

// Reihenfolge: kommende Anlässe (nächster zuerst), dann ohne Datum
// (zuletzt bearbeitet zuerst), dann vergangene (neuester zuerst).
export function sortMenus(menus) {
  const today = todayIso()
  const upcoming = menus.filter(m => m.event_date && m.event_date >= today)
    .sort((a, b) => a.event_date.localeCompare(b.event_date))
  const undated = menus.filter(m => !m.event_date)
    .sort((a, b) => (b.updated_at || '').localeCompare(a.updated_at || ''))
  const past = menus.filter(m => m.event_date && m.event_date < today)
    .sort((a, b) => b.event_date.localeCompare(a.event_date))
  return [...upcoming, ...undated, ...past]
}

export function isPastMenu(menu) {
  return !!menu.event_date && menu.event_date < todayIso()
}
