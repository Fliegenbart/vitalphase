import { useState, useEffect, useCallback, useRef, useMemo } from "react";

// ═══════════════════════════════════════════════════════════════
// VitalPhase — Kraftvoll durch den Wandel
// Menopause nutrition companion: bone health, hot flash tracking,
// phytoestrogen awareness, sleep/mood logging, hormone support
// ═══════════════════════════════════════════════════════════════

const V = {
  name: "VitalPhase",
  tagline: "Kraftvoll durch den Wandel",
  accent: "#B45309",
  accentRGB: "180,83,9",
  accentLight: "#FEF3C7",
  accentDark: "#92400E",
  accentDeep: "#78350F",
  warm: "#DC2626",
  warmLight: "#FEE2E2",
  warmMid: "#F87171",
  terra: "#C2410C",
  terraLight: "#FFEDD5",
  gold: "#D97706",
  goldLight: "#FEF9C3",
  sage: "#4D7C0F",
  sageLight: "#ECFCCB",
  gradient: "linear-gradient(135deg, #D97706 0%, #B45309 40%, #92400E 100%)",
  gradientWarm: "linear-gradient(135deg, #FDE68A 0%, #FBBF24 30%, #D97706 100%)",
  gradientSoft: "linear-gradient(135deg, #FFFBEB 0%, #FEF3C7 50%, #FDE68A 100%)",
  gradientRose: "linear-gradient(135deg, #FEF3C7 0%, #FFEDD5 50%, #FEE2E2 100%)",
  bg: "#FFFDF7",
  surface: "#FFFFFF",
  surfaceAlt: "#FFFBEB",
  surfaceWarm: "#FFF7ED",
  surfaceGlass: "rgba(255,253,247,0.88)",
  text: "#1C1917",
  textMuted: "#78716C",
  textLight: "#A8A29E",
  border: "#F5E6D0",
  borderLight: "#FBF3E8",
  success: "#16A34A",
  successLight: "#DCFCE7",
  warning: "#D97706",
  warningLight: "#FEF3C7",
  danger: "#DC2626",
  dangerLight: "#FEE2E2",
  protein: "#B45309",
  proteinLight: "#FDE68A",
  carbs: "#D97706",
  carbsLight: "#FEF3C7",
  fat: "#C2410C",
  fatLight: "#FFEDD5",
  fiber: "#4D7C0F",
  fiberLight: "#ECFCCB",
  calcium: "#0369A1",
  calciumLight: "#E0F2FE",
  bone: "#7C3AED",
  boneLight: "#EDE9FE",
};

// ─── MENOPAUSE PHASES ────────────────────────────────────────
const MENO_PHASES = [
  { id: "peri_early", name: "Frühe Perimenopause", icon: "🌤️", color: "#D97706", colorLight: "#FEF3C7", desc: "Erste Zyklusunregelmäßigkeiten. Östrogen schwankt stark.", nutrition: "Phytoöstrogene einführen, Kalzium steigern, Omega-3 für Stimmung.", calAdj: 0 },
  { id: "peri_late", name: "Späte Perimenopause", icon: "🌅", color: "#C2410C", colorLight: "#FFEDD5", desc: "Häufigere Symptome. Hitzewallungen, Schlafstörungen.", nutrition: "Blutzucker stabilisieren, Magnesium für Schlaf, kühlende Lebensmittel.", calAdj: -50 },
  { id: "meno", name: "Menopause", icon: "🔥", color: "#DC2626", colorLight: "#FEE2E2", desc: "12 Monate ohne Periode. Östrogen dauerhaft niedrig.", nutrition: "Knochengesundheit priorisieren, Protein erhöhen, Vitamin D sichern.", calAdj: -100 },
  { id: "post", name: "Postmenopause", icon: "✨", color: "#16A34A", colorLight: "#DCFCE7", desc: "Symptome lassen nach. Langfristige Gesundheit im Fokus.", nutrition: "Herzgesundheit, Knochenerhalt, kognitive Funktion unterstützen.", calAdj: -100 },
];

// ─── FOOD DATABASE — BONE + HORMONE FOCUS ────────────────────
const FOODS = [
  { id: 1, name: "Lachs (150g)", cal: 312, protein: 30, carbs: 0, fat: 19.5, fiber: 0, calcium: 18, vitD: 16, phyto: false, emoji: "🐟", tags: ["omega3", "vitamin d", "protein"], benefit: "Omega-3 + Vitamin D" },
  { id: 2, name: "Sardinen (100g)", cal: 208, protein: 24.6, carbs: 0, fat: 11.5, fiber: 0, calcium: 382, vitD: 4.8, phyto: false, emoji: "🐟", tags: ["kalzium", "omega3", "protein"], benefit: "Kalzium-Bombe + Omega-3" },
  { id: 3, name: "Tofu (150g)", cal: 114, protein: 12, carbs: 2.9, fat: 7.2, fiber: 0.5, calcium: 525, vitD: 0, phyto: true, emoji: "🫘", tags: ["phytoöstrogen", "kalzium", "protein"], benefit: "Isoflavone + Kalzium" },
  { id: 4, name: "Edamame (150g)", cal: 188, protein: 18, carbs: 8, fat: 9, fiber: 8, calcium: 98, vitD: 0, phyto: true, emoji: "🫛", tags: ["phytoöstrogen", "protein", "ballaststoffe"], benefit: "Soja-Isoflavone" },
  { id: 5, name: "Leinsamen (20g)", cal: 107, protein: 3.6, carbs: 0.6, fat: 8.4, fiber: 5.4, calcium: 51, vitD: 0, phyto: true, emoji: "🌰", tags: ["phytoöstrogen", "omega3", "ballaststoffe"], benefit: "Lignane + Omega-3" },
  { id: 6, name: "Brokkoli (200g)", cal: 68, protein: 5.6, carbs: 14, fat: 0.7, fiber: 5.2, calcium: 94, vitD: 0, phyto: false, emoji: "🥦", tags: ["kalzium", "vitamin k", "ballaststoffe"], benefit: "Kalzium + Vitamin K" },
  { id: 7, name: "Grünkohl (150g)", cal: 75, protein: 6.8, carbs: 9, fat: 1.5, fiber: 6, calcium: 232, vitD: 0, phyto: false, emoji: "🥬", tags: ["kalzium", "vitamin k", "antioxidantien"], benefit: "Kalzium + Knochenaufbau" },
  { id: 8, name: "Mandeln (30g)", cal: 173, protein: 6.3, carbs: 2, fat: 15, fiber: 3.5, calcium: 76, vitD: 0, phyto: false, emoji: "🌰", tags: ["magnesium", "vitamin e", "kalzium"], benefit: "Magnesium für Schlaf" },
  { id: 9, name: "Griech. Joghurt (200g)", cal: 194, protein: 18, carbs: 8, fat: 10, fiber: 0, calcium: 220, vitD: 0, phyto: false, emoji: "🥣", tags: ["kalzium", "protein", "probiotisch"], benefit: "Kalzium + Probiotika" },
  { id: 10, name: "Eier (2 Stück)", cal: 143, protein: 12.6, carbs: 0.7, fat: 9.5, fiber: 0, calcium: 56, vitD: 2, phyto: false, emoji: "🥚", tags: ["vitamin d", "protein", "cholin"], benefit: "Vitamin D + Cholin" },
  { id: 11, name: "Süßkartoffel (200g)", cal: 172, protein: 3.2, carbs: 40, fat: 0.2, fiber: 6, calcium: 60, vitD: 0, phyto: false, emoji: "🍠", tags: ["komplexe carbs", "beta-carotin"], benefit: "Blutzucker-stabil" },
  { id: 12, name: "Tempeh (150g)", cal: 288, protein: 30, carbs: 11.4, fat: 16.5, fiber: 0, calcium: 166, vitD: 0, phyto: true, emoji: "🫘", tags: ["phytoöstrogen", "protein", "kalzium"], benefit: "Fermentierte Isoflavone" },
  { id: 13, name: "Hähnchenbrust (150g)", cal: 248, protein: 46.5, carbs: 0, fat: 5.4, fiber: 0, calcium: 15, vitD: 0.2, phyto: false, emoji: "🍗", tags: ["protein"], benefit: "Mageres Protein" },
  { id: 14, name: "Sesam (15g)", cal: 87, protein: 2.7, carbs: 1.1, fat: 7.5, fiber: 1.8, calcium: 146, vitD: 0, phyto: true, emoji: "🌾", tags: ["kalzium", "phytoöstrogen"], benefit: "Lignane + Kalzium" },
  { id: 15, name: "Kichererbsen (150g)", cal: 248, protein: 14.7, carbs: 40.5, fat: 3.8, fiber: 10.5, calcium: 75, vitD: 0, phyto: true, emoji: "🫘", tags: ["phytoöstrogen", "protein", "ballaststoffe"], benefit: "Isoflavone + Ballaststoffe" },
  { id: 16, name: "Dunkle Schokolade 85% (25g)", cal: 146, protein: 2.4, carbs: 8, fat: 12, fiber: 2.8, calcium: 18, vitD: 0, phyto: false, emoji: "🍫", tags: ["magnesium", "antioxidantien"], benefit: "Magnesium + Stimmung" },
  { id: 17, name: "Quinoa (150g gek.)", cal: 180, protein: 6.6, carbs: 31.5, fat: 2.85, fiber: 4.2, calcium: 32, vitD: 0, phyto: false, emoji: "🌾", tags: ["komplett protein", "eisen"], benefit: "Pflanzliches Komplett-Protein" },
  { id: 18, name: "Walnüsse (30g)", cal: 196, protein: 4.6, carbs: 2, fat: 19.6, fiber: 2, calcium: 28, vitD: 0, phyto: false, emoji: "🌰", tags: ["omega3", "kognition"], benefit: "Omega-3 für Gehirn" },
  { id: 19, name: "Haferflocken (60g)", cal: 234, protein: 10.1, carbs: 39.6, fat: 4.1, fiber: 6.4, calcium: 32, vitD: 0, phyto: false, emoji: "🥣", tags: ["ballaststoffe", "blutzucker"], benefit: "Blutzucker-Stabilisator" },
  { id: 20, name: "Sojamilch angereich. (250ml)", cal: 80, protein: 7, carbs: 4, fat: 3.5, fiber: 0.5, calcium: 300, vitD: 2.5, phyto: true, emoji: "🥛", tags: ["kalzium", "vitamin d", "phytoöstrogen"], benefit: "Kalzium + D + Isoflavone" },
  { id: 21, name: "Spinat (200g)", cal: 46, protein: 5.7, carbs: 7.2, fat: 0.8, fiber: 4.4, calcium: 198, vitD: 0, phyto: false, emoji: "🥬", tags: ["kalzium", "eisen", "magnesium"], benefit: "Mineralstoff-Paket" },
  { id: 22, name: "Salbei-Tee", cal: 4, protein: 0, carbs: 1, fat: 0, fiber: 0, calcium: 0, vitD: 0, phyto: false, emoji: "🍵", tags: ["hitzewallungen", "schweiß"], benefit: "Reduziert Schwitzen" },
  { id: 23, name: "Ingwer-Kurkuma-Shot", cal: 15, protein: 0.2, carbs: 3, fat: 0.1, fiber: 0, calcium: 4, vitD: 0, phyto: false, emoji: "🧃", tags: ["entzündungshemmend", "verdauung"], benefit: "Anti-inflammatorisch" },
];

const MEAL_KEYS = [
  { key: "breakfast", label: "Frühstück", icon: "🌅", time: "7–10 Uhr" },
  { key: "lunch", label: "Mittagessen", icon: "☀️", time: "12–14 Uhr" },
  { key: "dinner", label: "Abendessen", icon: "🌙", time: "18–20 Uhr" },
  { key: "snacks", label: "Snacks", icon: "🍎", time: "Zwischendurch" },
];

const BASE_TARGETS = { cal: 1700, protein: 100, carbs: 140, fat: 60, fiber: 30, calcium: 1200, vitD: 20 };
const pct = (v, t) => t ? Math.min(Math.round((v / t) * 100), 100) : 0;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const today = () => new Date().toISOString().slice(0, 10);

async function loadData(k, fb) { try { const r = await window.storage.get(k); return r ? JSON.parse(r.value) : fb; } catch { return fb; } }
async function saveData(k, d) { try { await window.storage.set(k, JSON.stringify(d)); } catch (e) { console.error(e); } }

async function searchOFF(query) {
  try {
    const r = await fetch(`https://world.openfoodfacts.org/cgi/search.pl?search_terms=${encodeURIComponent(query)}&search_simple=1&action=process&json=1&page_size=10&fields=product_name,nutriments,image_small_url,brands`);
    const d = await r.json();
    return (d.products || []).filter(p => p.product_name && p.nutriments).map((p, i) => ({
      id: `off_${i}_${Date.now()}`, name: p.product_name + (p.brands ? ` (${p.brands})` : ""),
      cal: Math.round(p.nutriments["energy-kcal_100g"] || 0),
      protein: Math.round((p.nutriments.proteins_100g || 0) * 10) / 10,
      carbs: Math.round((p.nutriments.carbohydrates_100g || 0) * 10) / 10,
      fat: Math.round((p.nutriments.fat_100g || 0) * 10) / 10,
      fiber: Math.round((p.nutriments.fiber_100g || 0) * 10) / 10,
      calcium: Math.round(p.nutriments.calcium_100g || 0),
      vitD: 0, phyto: false, per100g: true, img: p.image_small_url || null,
      emoji: "📦", tags: [], benefit: "",
    }));
  } catch { return []; }
}

// ═══════════════════════════════════════════════════════════════
// COMPONENTS
// ═══════════════════════════════════════════════════════════════

function Ring({ value, max, size = 100, stroke = 8, color, children }) {
  const r = (size - stroke) / 2, c = 2 * Math.PI * r;
  const off = c * (1 - clamp(value / (max || 1), 0, 1));
  return (
    <div style={{ position: "relative", width: size, height: size, flexShrink: 0 }}>
      <svg width={size} height={size} style={{ transform: "rotate(-90deg)" }}>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={V.borderLight} strokeWidth={stroke} />
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={color || V.accent} strokeWidth={stroke} strokeDasharray={c} strokeDashoffset={off} strokeLinecap="round" style={{ transition: "stroke-dashoffset .7s cubic-bezier(.4,0,.2,1)" }} />
      </svg>
      <div style={{ position: "absolute", inset: 0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center" }}>{children}</div>
    </div>
  );
}

function Bar({ value, max, color, h = 7 }) {
  return (
    <div style={{ width: "100%", height: h, borderRadius: h, background: V.borderLight, overflow: "hidden" }}>
      <div style={{ width: `${clamp(pct(value, max), 0, 100)}%`, height: "100%", borderRadius: h, background: color, transition: "width .5s cubic-bezier(.4,0,.2,1)" }} />
    </div>
  );
}

function Card({ children, style = {}, onClick }) {
  return <div onClick={onClick} style={{ background: V.surface, borderRadius: 22, padding: 18, border: `1px solid ${V.border}`, boxShadow: "0 2px 8px rgba(120,80,20,0.04)", ...style }}>{children}</div>;
}

function Pill({ children, active, onClick, color }) {
  return <button onClick={onClick} style={{ padding: "7px 16px", borderRadius: 50, fontSize: 12, fontWeight: 700, border: active ? "none" : `1.5px solid ${V.border}`, background: active ? (color || V.accent) : "transparent", color: active ? "#FFF" : V.textMuted, cursor: "pointer", transition: "all .2s", whiteSpace: "nowrap" }}>{children}</button>;
}

// ─── Hot Flash Logger ────────────────────────────────────────
function HotFlashTracker({ flashes, onAdd, onClear }) {
  const severity = ["Leicht", "Mittel", "Stark"];
  const sevColor = [V.warning, V.terra, V.danger];
  const todayCount = flashes.length;
  const avgSev = todayCount > 0 ? (flashes.reduce((s, f) => s + f.sev, 0) / todayCount).toFixed(1) : "–";

  return (
    <Card style={{ background: V.gradientRose, border: `1px solid ${V.warm}15` }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 12 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
          <span style={{ fontSize: 22 }}>🌡️</span>
          <div>
            <div style={{ fontSize: 14, fontWeight: 700, color: V.text }}>Hitzewallungen</div>
            <div style={{ fontSize: 11, color: V.textMuted }}>Heute: {todayCount} · Ø Intensität: {avgSev}</div>
          </div>
        </div>
        {todayCount > 0 && (
          <button onClick={onClear} style={{ padding: "4px 10px", borderRadius: 8, border: `1px solid ${V.border}`, background: V.surface, fontSize: 10, color: V.textMuted, cursor: "pointer" }}>Reset</button>
        )}
      </div>
      <div style={{ display: "flex", gap: 8 }}>
        {severity.map((s, i) => (
          <button key={s} onClick={() => onAdd(i + 1)} style={{
            flex: 1, padding: "12px 8px", borderRadius: 14, border: "none",
            background: V.surface, cursor: "pointer", display: "flex", flexDirection: "column", alignItems: "center", gap: 6,
            boxShadow: "0 1px 4px rgba(0,0,0,0.05)", transition: "transform .15s",
          }}
            onMouseDown={e => e.currentTarget.style.transform = "scale(0.95)"}
            onMouseUp={e => e.currentTarget.style.transform = "scale(1)"}
          >
            <div style={{ fontSize: 20 }}>{"🔥".repeat(i + 1)}</div>
            <div style={{ fontSize: 11, fontWeight: 700, color: sevColor[i] }}>{s}</div>
            <div style={{ fontSize: 9, color: V.textMuted }}>+ Eintragen</div>
          </button>
        ))}
      </div>
      {todayCount > 0 && (
        <div style={{ display: "flex", gap: 6, marginTop: 10, flexWrap: "wrap" }}>
          {flashes.map((f, i) => (
            <span key={i} style={{
              padding: "3px 8px", borderRadius: 6, fontSize: 10, fontWeight: 600,
              background: sevColor[f.sev - 1] + "20", color: sevColor[f.sev - 1],
            }}>
              {f.time} · {severity[f.sev - 1]}
            </span>
          ))}
        </div>
      )}
    </Card>
  );
}

// ─── Bone Health Dashboard ───────────────────────────────────
function BoneHealth({ totals, targets }) {
  const calcPct = pct(totals.calcium, targets.calcium);
  const vitDPct = pct(totals.vitD, targets.vitD);
  const protPct = pct(totals.protein, targets.protein);
  const score = Math.round((calcPct + vitDPct + protPct) / 3);
  const color = score >= 70 ? V.success : score >= 40 ? V.warning : V.danger;

  return (
    <Card>
      <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 14 }}>
        <span style={{ fontSize: 20 }}>🦴</span>
        <span style={{ fontSize: 14, fontWeight: 700 }}>Knochengesundheit</span>
        <span style={{ marginLeft: "auto", padding: "3px 10px", borderRadius: 8, background: color + "20", color: color, fontSize: 12, fontWeight: 800 }}>{score}%</span>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr", gap: 10 }}>
        {[
          { label: "Kalzium", val: totals.calcium, target: targets.calcium, unit: "mg", color: V.calcium, icon: "🦴" },
          { label: "Vitamin D", val: totals.vitD, target: targets.vitD, unit: "µg", color: V.bone, icon: "☀️" },
          { label: "Protein", val: totals.protein, target: targets.protein, unit: "g", color: V.protein, icon: "🥩" },
        ].map(m => (
          <div key={m.label} style={{ textAlign: "center" }}>
            <Ring value={m.val} max={m.target} size={68} stroke={6} color={m.color}>
              <span style={{ fontSize: 14 }}>{m.icon}</span>
            </Ring>
            <div style={{ fontSize: 13, fontWeight: 800, color: V.text, marginTop: 4 }}>{Math.round(m.val)}<span style={{ fontSize: 10, color: V.textMuted }}>/{m.target}</span></div>
            <div style={{ fontSize: 10, color: V.textMuted }}>{m.label} ({m.unit})</div>
          </div>
        ))}
      </div>
      <div style={{ marginTop: 12, fontSize: 11, color: V.textMuted, lineHeight: 1.5, padding: "8px 10px", background: V.surfaceAlt, borderRadius: 10 }}>
        {score >= 70 ? "👏 Hervorragend — deine Knochen werden gut versorgt!" :
         score >= 40 ? "⚖️ Auf dem Weg — Kalzium und Vitamin D können noch gesteigert werden." :
         "⚠️ Knochengesundheit ist in der Menopause kritisch — mehr Kalzium, Vitamin D und Protein einplanen."}
      </div>
    </Card>
  );
}

// ─── Phytoestrogen Tracker ───────────────────────────────────
function PhytoTracker({ meals }) {
  const all = Object.values(meals).flat();
  const phytoFoods = all.filter(f => f.phyto);
  const count = phytoFoods.length;
  const target = 3;
  const color = count >= target ? V.success : count >= 1 ? V.warning : V.textLight;

  return (
    <Card style={{ background: count >= target ? V.successLight : V.surfaceWarm, border: `1px solid ${color}20` }}>
      <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
        <div style={{ width: 50, height: 50, borderRadius: 16, background: color, display: "flex", alignItems: "center", justifyContent: "center" }}>
          <span style={{ fontSize: 24, color: "#FFF" }}>{count >= target ? "✓" : "🌱"}</span>
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 14, fontWeight: 700, color: V.text }}>Phytoöstrogene: {count} / {target} Portionen</div>
          <div style={{ fontSize: 12, color: V.textMuted }}>
            {count >= target ? "Ziel erreicht! Isoflavone & Lignane unterstützen dein Wohlbefinden." :
             count >= 1 ? "Guter Start — noch mehr Soja, Leinsamen oder Sesam einbauen." :
             "Noch keine phytoöstrogenreichen Lebensmittel heute."}
          </div>
        </div>
      </div>
      {phytoFoods.length > 0 && (
        <div style={{ display: "flex", gap: 6, marginTop: 10, flexWrap: "wrap" }}>
          {phytoFoods.map((f, i) => (
            <span key={i} style={{ padding: "4px 10px", borderRadius: 8, background: V.surface, fontSize: 11, fontWeight: 600, color: V.sage }}>
              {f.emoji} {f.name.split("(")[0].trim()}
            </span>
          ))}
        </div>
      )}
    </Card>
  );
}

// ─── Sleep & Wellbeing Tracker ───────────────────────────────
function WellbeingTracker({ values, onChange }) {
  const items = [
    { key: "sleep_quality", label: "Schlaf", emoji: "😴", goodHigh: true },
    { key: "sleep_hours", label: "Stunden", emoji: "🕐", max: 12, goodHigh: true, step: 0.5 },
    { key: "hot_flash_night", label: "Nacht-\nschweiß", emoji: "💦", goodHigh: false },
    { key: "mood", label: "Stimmung", emoji: "😊", goodHigh: true },
    { key: "joint_pain", label: "Gelenke", emoji: "🦵", goodHigh: false },
    { key: "brain_fog", label: "Brain\nFog", emoji: "🧠", goodHigh: false },
  ];

  return (
    <Card>
      <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 14 }}>
        <span style={{ fontSize: 18 }}>📋</span>
        <span style={{ fontSize: 14, fontWeight: 700 }}>Wohlbefinden & Symptome</span>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr", gap: 8 }}>
        {items.map(it => {
          const v = values[it.key] || 0;
          const max = it.max || 10;
          const isGood = it.goodHigh ? v >= 7 : v <= 3;
          const isBad = it.goodHigh ? v <= 3 : v >= 7;
          const valColor = isGood ? V.success : isBad ? V.danger : V.warning;
          return (
            <div key={it.key} style={{ background: V.surfaceAlt, borderRadius: 14, padding: "10px 6px", display: "flex", flexDirection: "column", alignItems: "center", gap: 4 }}>
              <span style={{ fontSize: 20 }}>{it.emoji}</span>
              <span style={{ fontSize: 9, fontWeight: 700, color: V.textMuted, textTransform: "uppercase", letterSpacing: .3, textAlign: "center", lineHeight: 1.2, whiteSpace: "pre-line" }}>{it.label}</span>
              <input type="range" min="0" max={max} step={it.step || 1} value={v}
                onChange={e => onChange(it.key, Number(e.target.value))}
                style={{ width: "100%", accentColor: V.accent }} />
              <span style={{ fontSize: 14, fontWeight: 800, color: valColor }}>{it.step === 0.5 ? v.toFixed(1) : v}</span>
            </div>
          );
        })}
      </div>
    </Card>
  );
}

// ─── Supplement Checker ──────────────────────────────────────
function SupplementCheck({ supplements, onToggle }) {
  const items = [
    { key: "vitD", label: "Vitamin D₃", dose: "2000 IE", icon: "☀️", critical: true },
    { key: "calcium", label: "Kalzium", dose: "500mg", icon: "🦴", critical: true },
    { key: "magnesium", label: "Magnesium", dose: "400mg", icon: "💤", critical: false },
    { key: "omega3", label: "Omega-3", dose: "1000mg", icon: "🐟", critical: false },
    { key: "vitK2", label: "Vitamin K₂", dose: "100µg", icon: "🩸", critical: false },
    { key: "b12", label: "Vitamin B₁₂", dose: "500µg", icon: "⚡", critical: false },
  ];
  const taken = items.filter(i => supplements[i.key]).length;

  return (
    <Card>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 12 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
          <span style={{ fontSize: 18 }}>💊</span>
          <span style={{ fontSize: 14, fontWeight: 700 }}>Supplemente</span>
        </div>
        <span style={{ fontSize: 12, fontWeight: 700, color: taken === items.length ? V.success : V.textMuted }}>{taken}/{items.length}</span>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 8 }}>
        {items.map(s => {
          const done = supplements[s.key];
          return (
            <button key={s.key} onClick={() => onToggle(s.key)} style={{
              display: "flex", alignItems: "center", gap: 10, padding: "10px 12px",
              borderRadius: 14, border: `1.5px solid ${done ? V.success + "40" : V.border}`,
              background: done ? V.successLight : V.surfaceAlt,
              cursor: "pointer", textAlign: "left", transition: "all .2s",
            }}>
              <span style={{ fontSize: 20 }}>{s.icon}</span>
              <div>
                <div style={{ fontSize: 12, fontWeight: 700, color: done ? V.success : V.text }}>
                  {s.label} {done ? "✓" : ""}
                </div>
                <div style={{ fontSize: 10, color: V.textMuted }}>{s.dose}{s.critical ? " ⭐" : ""}</div>
              </div>
            </button>
          );
        })}
      </div>
      <div style={{ marginTop: 10, fontSize: 10, color: V.textMuted }}>⭐ = Besonders wichtig in der Menopause</div>
    </Card>
  );
}

// ─── Food Search ─────────────────────────────────────────────
function FoodSearch({ mealKey, mealLabel, onAdd }) {
  const [query, setQuery] = useState("");
  const [open, setOpen] = useState(false);
  const [results, setResults] = useState([]);
  const [loading, setLoading] = useState(false);
  const [source, setSource] = useState("vital");
  const [servings, setServings] = useState({});
  const timerRef = useRef(null);

  const localResults = useMemo(() => {
    if (!query.trim()) return FOODS.sort((a, b) => b.calcium - a.calcium).slice(0, 8);
    const q = query.toLowerCase();
    return FOODS.filter(f => f.name.toLowerCase().includes(q) || f.tags.some(t => t.includes(q)) || f.benefit.toLowerCase().includes(q));
  }, [query]);

  useEffect(() => {
    if (source !== "api") return;
    clearTimeout(timerRef.current);
    timerRef.current = setTimeout(async () => {
      if (query.length < 2) return;
      setLoading(true);
      setResults(await searchOFF(query));
      setLoading(false);
    }, 500);
    return () => clearTimeout(timerRef.current);
  }, [query, source]);

  const items = source === "vital" ? localResults : results;

  return (
    <div style={{ position: "relative" }}>
      <div style={{ display: "flex", alignItems: "center", gap: 8, padding: "10px 14px", background: V.surfaceAlt, borderRadius: 14, border: `1.5px solid ${open ? V.accent : V.border}`, transition: "border .2s" }}>
        <span style={{ fontSize: 16, opacity: .4 }}>🔍</span>
        <input placeholder={`${mealLabel} — suchen...`} value={query} onChange={e => { setQuery(e.target.value); setOpen(true); }} onFocus={() => setOpen(true)}
          style={{ border: "none", outline: "none", background: "transparent", fontSize: 14, color: V.text, width: "100%", fontFamily: "inherit" }} />
        {query && <button onClick={() => { setQuery(""); setResults([]); }} style={{ border: "none", background: "none", cursor: "pointer", fontSize: 14, color: V.textMuted }}>✕</button>}
      </div>
      {open && (
        <div style={{ position: "absolute", top: "calc(100% + 6px)", left: 0, right: 0, zIndex: 60, background: V.surface, borderRadius: 16, border: `1px solid ${V.border}`, boxShadow: "0 16px 48px rgba(100,60,0,0.12)", maxHeight: 400, overflowY: "auto" }}>
          <div style={{ display: "flex", gap: 4, padding: "10px 12px", borderBottom: `1px solid ${V.border}` }}>
            <Pill active={source === "vital"} onClick={() => setSource("vital")} color={V.accent}>🦴 Knochen-Power</Pill>
            <Pill active={source === "api"} onClick={() => setSource("api")} color={V.accent}>🌐 OpenFoodFacts</Pill>
          </div>
          {loading && <div style={{ padding: 20, textAlign: "center", color: V.textMuted, fontSize: 13 }}>⏳ Suche...</div>}
          {!loading && items.map(food => {
            const s = servings[food.id] || 1;
            return (
              <div key={food.id} style={{ padding: "9px 14px", display: "flex", alignItems: "center", gap: 8, borderBottom: `1px solid ${V.borderLight}` }}>
                {food.img ? <img src={food.img} alt="" style={{ width: 34, height: 34, borderRadius: 8, objectFit: "cover" }} /> : <span style={{ fontSize: 22, width: 34, textAlign: "center" }}>{food.emoji}</span>}
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ fontSize: 12, fontWeight: 600, color: V.text, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{food.name}</div>
                  <div style={{ fontSize: 10, color: V.textMuted }}>
                    {Math.round(food.cal * s)} kcal · P{Math.round(food.protein * s)}g · Ca{Math.round((food.calcium || 0) * s)}mg
                  </div>
                  {food.benefit && <div style={{ fontSize: 9, color: V.sage, fontWeight: 600, marginTop: 1 }}>{food.benefit}</div>}
                </div>
                <div style={{ display: "flex", alignItems: "center", gap: 3, flexShrink: 0 }}>
                  <button onClick={() => setServings(p => ({ ...p, [food.id]: Math.max(.5, (p[food.id] || 1) - .5) }))} style={{ width: 22, height: 22, borderRadius: 6, border: `1px solid ${V.border}`, background: V.surfaceAlt, cursor: "pointer", fontSize: 12, display: "flex", alignItems: "center", justifyContent: "center", color: V.text }}>−</button>
                  <span style={{ fontSize: 11, fontWeight: 700, width: 22, textAlign: "center" }}>{s}×</span>
                  <button onClick={() => setServings(p => ({ ...p, [food.id]: (p[food.id] || 1) + .5 }))} style={{ width: 22, height: 22, borderRadius: 6, border: `1px solid ${V.border}`, background: V.surfaceAlt, cursor: "pointer", fontSize: 12, display: "flex", alignItems: "center", justifyContent: "center", color: V.text }}>+</button>
                  <button onClick={() => { onAdd(mealKey, { ...food, servings: s }); setQuery(""); setOpen(false); setServings(p => ({ ...p, [food.id]: 1 })); }} style={{ padding: "4px 11px", borderRadius: 7, border: "none", background: V.accent, color: "#FFF", cursor: "pointer", fontSize: 11, fontWeight: 800, marginLeft: 2 }}>+</button>
                </div>
              </div>
            );
          })}
          {!loading && items.length === 0 && <div style={{ padding: 20, textAlign: "center", color: V.textMuted, fontSize: 13 }}>Keine Ergebnisse</div>}
          <div onClick={() => setOpen(false)} style={{ padding: 10, textAlign: "center", fontSize: 12, color: V.textMuted, cursor: "pointer", borderTop: `1px solid ${V.border}` }}>Schließen</div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// MAIN APP
// ═══════════════════════════════════════════════════════════════
export default function VitalPhase() {
  const [tab, setTab] = useState("home");
  const [meals, setMeals] = useState({ breakfast: [], lunch: [], dinner: [], snacks: [] });
  const [menoPhase, setMenoPhase] = useState("peri_early");
  const [flashes, setFlashes] = useState([]);
  const [wellbeing, setWellbeing] = useState({});
  const [supplements, setSupplements] = useState({});
  const [loaded, setLoaded] = useState(false);
  const [expandedMeal, setExpandedMeal] = useState(null);

  const phase = MENO_PHASES.find(p => p.id === menoPhase) || MENO_PHASES[0];
  const targets = useMemo(() => ({ ...BASE_TARGETS, cal: BASE_TARGETS.cal + (phase.calAdj || 0) }), [phase]);

  useEffect(() => {
    (async () => {
      const d = today();
      const saved = await loadData(`vp:${d}`, null);
      if (saved) { setMeals(saved.meals || { breakfast: [], lunch: [], dinner: [], snacks: [] }); setFlashes(saved.flashes || []); setWellbeing(saved.wellbeing || {}); setSupplements(saved.supplements || {}); }
      const prof = await loadData("vp:profile", null);
      if (prof) setMenoPhase(prof.phase || "peri_early");
      setLoaded(true);
    })();
  }, []);

  useEffect(() => { if (loaded) saveData(`vp:${today()}`, { meals, flashes, wellbeing, supplements }); }, [meals, flashes, wellbeing, supplements, loaded]);
  useEffect(() => { if (loaded) saveData("vp:profile", { phase: menoPhase }); }, [menoPhase, loaded]);

  const totals = useMemo(() => {
    const all = Object.values(meals).flat();
    return {
      cal: all.reduce((s, f) => s + f.cal * f.servings, 0),
      protein: all.reduce((s, f) => s + f.protein * f.servings, 0),
      carbs: all.reduce((s, f) => s + f.carbs * f.servings, 0),
      fat: all.reduce((s, f) => s + f.fat * f.servings, 0),
      fiber: all.reduce((s, f) => s + (f.fiber || 0) * f.servings, 0),
      calcium: all.reduce((s, f) => s + (f.calcium || 0) * f.servings, 0),
      vitD: all.reduce((s, f) => s + (f.vitD || 0) * f.servings, 0),
    };
  }, [meals]);

  const addFood = useCallback((mk, food) => setMeals(p => ({ ...p, [mk]: [...p[mk], food] })), []);
  const removeFood = useCallback((mk, idx) => setMeals(p => ({ ...p, [mk]: p[mk].filter((_, i) => i !== idx) })), []);

  const navItems = [
    { key: "home", icon: "🏠", label: "Heute" },
    { key: "log", icon: "🍽️", label: "Essen" },
    { key: "track", icon: "🌡️", label: "Tracking" },
    { key: "me", icon: "👤", label: "Profil" },
  ];

  if (!loaded) return (
    <div style={{ display: "flex", alignItems: "center", justifyContent: "center", height: "100vh", background: V.bg, fontFamily: "system-ui" }}>
      <div style={{ textAlign: "center" }}>
        <div style={{ fontSize: 44, marginBottom: 12 }}>🔥</div>
        <div style={{ fontSize: 18, fontWeight: 800, background: V.gradient, WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>VitalPhase</div>
        <div style={{ fontSize: 12, color: V.textMuted, marginTop: 4 }}>Wird geladen...</div>
      </div>
    </div>
  );

  return (
    <div style={{ fontFamily: "'Source Serif 4', 'DM Sans', Georgia, serif", background: V.bg, color: V.text, maxWidth: 430, margin: "0 auto", minHeight: "100vh", display: "flex", flexDirection: "column", position: "relative" }}>
      <link href="https://fonts.googleapis.com/css2?family=Source+Serif+4:opsz,wght@8..60,400;8..60,500;8..60,600;8..60,700;8..60,800;8..60,900&family=DM+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet" />

      {/* HEADER */}
      <div style={{ padding: "16px 20px 6px", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
          <div style={{ width: 34, height: 34, borderRadius: 12, background: V.gradient, display: "flex", alignItems: "center", justifyContent: "center", fontSize: 17 }}>🔥</div>
          <span style={{ fontSize: 20, fontWeight: 800, letterSpacing: -.3, background: V.gradient, WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>VitalPhase</span>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
          <div style={{ padding: "4px 10px", borderRadius: 8, background: phase.colorLight, fontSize: 11, fontWeight: 700, color: phase.color }}>{phase.icon} {phase.name.split(" ").pop()}</div>
        </div>
      </div>

      {/* CONTENT */}
      <div style={{ flex: 1, overflowY: "auto", padding: "8px 16px 100px", display: "flex", flexDirection: "column", gap: 14 }}>

        {/* ═══ HOME ═══ */}
        {tab === "home" && (
          <>
            {/* Main Ring + Macros */}
            <Card>
              <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
                <Ring value={totals.cal} max={targets.cal} size={115} stroke={10} color={V.gold}>
                  <span style={{ fontSize: 24, fontWeight: 900, fontFamily: "'DM Sans', sans-serif", fontVariantNumeric: "tabular-nums" }}>{Math.round(totals.cal)}</span>
                  <span style={{ fontSize: 9, color: V.textMuted, fontWeight: 600, fontFamily: "'DM Sans', sans-serif" }}>/ {targets.cal}</span>
                </Ring>
                <div style={{ flex: 1, display: "flex", flexDirection: "column", gap: 10 }}>
                  {[
                    { label: "Protein", val: totals.protein, target: targets.protein, color: V.protein, icon: "🥩" },
                    { label: "Carbs", val: totals.carbs, target: targets.carbs, color: V.carbs, icon: "🌾" },
                    { label: "Fett", val: totals.fat, target: targets.fat, color: V.fat, icon: "🫒" },
                    { label: "Ballast.", val: totals.fiber, target: targets.fiber, color: V.fiber, icon: "🌿" },
                  ].map(m => (
                    <div key={m.label}>
                      <div style={{ display: "flex", justifyContent: "space-between", marginBottom: 3 }}>
                        <span style={{ fontSize: 10, fontWeight: 600, color: V.textMuted, fontFamily: "'DM Sans', sans-serif" }}>{m.icon} {m.label}</span>
                        <span style={{ fontSize: 10, fontWeight: 700, fontFamily: "'DM Sans', sans-serif", fontVariantNumeric: "tabular-nums" }}>{Math.round(m.val)}g <span style={{ color: V.textLight }}>/ {m.target}g</span></span>
                      </div>
                      <Bar value={m.val} max={m.target} color={m.color} h={6} />
                    </div>
                  ))}
                </div>
              </div>
            </Card>

            <BoneHealth totals={totals} targets={targets} />
            <PhytoTracker meals={meals} />

            {/* Phase Tip */}
            <Card style={{ background: phase.colorLight, border: `1px solid ${phase.color}20` }}>
              <div style={{ display: "flex", gap: 10, alignItems: "flex-start" }}>
                <span style={{ fontSize: 22 }}>{phase.icon}</span>
                <div>
                  <div style={{ fontSize: 14, fontWeight: 800, color: phase.color, marginBottom: 4 }}>{phase.name}</div>
                  <div style={{ fontSize: 12, color: V.text, lineHeight: 1.6, opacity: .8 }}>{phase.nutrition}</div>
                </div>
              </div>
            </Card>

            {/* Meal Overview */}
            <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10 }}>
              {MEAL_KEYS.map(m => {
                const mc = meals[m.key].reduce((s, f) => s + f.cal * f.servings, 0);
                return (
                  <Card key={m.key} style={{ padding: 14, cursor: "pointer" }} onClick={() => { setTab("log"); setExpandedMeal(m.key); }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 6, marginBottom: 6 }}>
                      <span style={{ fontSize: 16 }}>{m.icon}</span>
                      <span style={{ fontSize: 12, fontWeight: 700, fontFamily: "'DM Sans', sans-serif" }}>{m.label}</span>
                    </div>
                    <div style={{ fontSize: 17, fontWeight: 900, fontFamily: "'DM Sans', sans-serif", color: mc > 0 ? V.text : V.textLight }}>{Math.round(mc)} <span style={{ fontSize: 10, fontWeight: 500, color: V.textMuted }}>kcal</span></div>
                  </Card>
                );
              })}
            </div>

            {/* Quick Add */}
            <div>
              <div style={{ fontSize: 13, fontWeight: 700, marginBottom: 8 }}>🦴 Kalzium-reich hinzufügen</div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 6 }}>
                {FOODS.sort((a, b) => b.calcium - a.calcium).slice(0, 6).map(f => (
                  <button key={f.id} onClick={() => addFood("snacks", { ...f, servings: 1 })} style={{ padding: "7px 12px", borderRadius: 10, border: `1px solid ${V.border}`, background: V.surface, cursor: "pointer", fontSize: 11, fontWeight: 600, color: V.text, display: "flex", alignItems: "center", gap: 5, fontFamily: "'DM Sans', sans-serif" }}>
                    <span>{f.emoji}</span> {f.name.split("(")[0].trim()}
                  </button>
                ))}
              </div>
            </div>
          </>
        )}

        {/* ═══ LOG ═══ */}
        {tab === "log" && (
          <>
            {MEAL_KEYS.map(section => {
              const isExp = expandedMeal === section.key;
              const mc = meals[section.key].reduce((s, f) => s + f.cal * f.servings, 0);
              return (
                <Card key={section.key} style={{ padding: 0, overflow: "hidden" }}>
                  <div onClick={() => setExpandedMeal(isExp ? null : section.key)} style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 18px", cursor: "pointer", background: isExp ? V.surfaceAlt : "transparent", transition: "background .2s" }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                      <span style={{ fontSize: 20 }}>{section.icon}</span>
                      <div>
                        <div style={{ fontSize: 14, fontWeight: 700 }}>{section.label}</div>
                        <div style={{ fontSize: 11, color: V.textMuted, fontFamily: "'DM Sans', sans-serif" }}>{section.time}</div>
                      </div>
                    </div>
                    <div style={{ textAlign: "right", fontFamily: "'DM Sans', sans-serif" }}>
                      <div style={{ fontSize: 15, fontWeight: 700, color: mc > 0 ? V.text : V.textLight }}>{Math.round(mc)} kcal</div>
                      <div style={{ fontSize: 11, color: V.textMuted }}>{meals[section.key].length} Einträge</div>
                    </div>
                  </div>
                  {isExp && (
                    <div style={{ padding: "0 14px 14px" }}>
                      {meals[section.key].length > 0 && (
                        <div style={{ display: "flex", flexDirection: "column", gap: 5, marginBottom: 10, marginTop: 6 }}>
                          {meals[section.key].map((item, idx) => (
                            <div key={idx} style={{ display: "flex", alignItems: "center", gap: 8, padding: "8px 12px", background: V.surfaceAlt, borderRadius: 12 }}>
                              <span style={{ fontSize: 18 }}>{item.emoji || "📦"}</span>
                              <div style={{ flex: 1, minWidth: 0 }}>
                                <div style={{ fontSize: 12, fontWeight: 600, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis", fontFamily: "'DM Sans', sans-serif" }}>{item.name} {item.servings > 1 ? `(${item.servings}×)` : ""}</div>
                                <div style={{ display: "flex", gap: 6, fontSize: 10, color: V.textMuted, fontFamily: "'DM Sans', sans-serif" }}>
                                  <span>{Math.round(item.cal * item.servings)} kcal</span>
                                  <span>P{Math.round(item.protein * item.servings)}g</span>
                                  <span>Ca{Math.round((item.calcium || 0) * item.servings)}mg</span>
                                  {item.phyto && <span style={{ color: V.sage }}>🌱</span>}
                                </div>
                              </div>
                              <button onClick={() => removeFood(section.key, idx)} style={{ border: "none", background: "none", cursor: "pointer", color: V.danger, fontSize: 13, opacity: .5 }}>✕</button>
                            </div>
                          ))}
                        </div>
                      )}
                      <FoodSearch mealKey={section.key} mealLabel={section.label} onAdd={addFood} />
                    </div>
                  )}
                </Card>
              );
            })}
          </>
        )}

        {/* ═══ TRACKING ═══ */}
        {tab === "track" && (
          <>
            <HotFlashTracker
              flashes={flashes}
              onAdd={(sev) => setFlashes(p => [...p, { sev, time: new Date().toLocaleTimeString("de-DE", { hour: "2-digit", minute: "2-digit" }) }])}
              onClear={() => setFlashes([])}
            />
            <WellbeingTracker values={wellbeing} onChange={(k, v) => setWellbeing(p => ({ ...p, [k]: v }))} />
            <SupplementCheck supplements={supplements} onToggle={(k) => setSupplements(p => ({ ...p, [k]: !p[k] }))} />
          </>
        )}

        {/* ═══ PROFILE ═══ */}
        {tab === "me" && (
          <>
            <Card style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 12, paddingTop: 28, paddingBottom: 28 }}>
              <div style={{ width: 80, height: 80, borderRadius: 24, background: V.gradient, display: "flex", alignItems: "center", justifyContent: "center", fontSize: 36 }}>🔥</div>
              <div style={{ fontSize: 24, fontWeight: 900, background: V.gradient, WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>VitalPhase</div>
              <div style={{ fontSize: 13, color: V.textMuted, fontStyle: "italic" }}>{V.tagline}</div>
            </Card>

            {/* Meno Phase Selector */}
            <Card>
              <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 12 }}>Meine Phase</div>
              <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
                {MENO_PHASES.map(p => (
                  <button key={p.id} onClick={() => setMenoPhase(p.id)} style={{
                    display: "flex", alignItems: "center", gap: 12, padding: "12px 14px",
                    borderRadius: 14, border: `1.5px solid ${menoPhase === p.id ? p.color : V.border}`,
                    background: menoPhase === p.id ? p.colorLight : V.surfaceAlt,
                    cursor: "pointer", textAlign: "left", transition: "all .2s",
                  }}>
                    <span style={{ fontSize: 22 }}>{p.icon}</span>
                    <div style={{ flex: 1 }}>
                      <div style={{ fontSize: 13, fontWeight: 700, color: menoPhase === p.id ? p.color : V.text }}>{p.name}</div>
                      <div style={{ fontSize: 11, color: V.textMuted }}>{p.desc}</div>
                    </div>
                    {menoPhase === p.id && <span style={{ fontSize: 16, color: p.color }}>✓</span>}
                  </button>
                ))}
              </div>
            </Card>

            <Card>
              <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 14 }}>Tägliche Ziele ({phase.name})</div>
              {[
                { label: "Kalorien", val: targets.cal, unit: "kcal", icon: "🔥" },
                { label: "Protein", val: targets.protein, unit: "g", icon: "🥩" },
                { label: "Kalzium", val: targets.calcium, unit: "mg", icon: "🦴" },
                { label: "Vitamin D", val: targets.vitD, unit: "µg", icon: "☀️" },
                { label: "Ballaststoffe", val: targets.fiber, unit: "g", icon: "🌿" },
              ].map((t, i) => (
                <div key={i} style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "11px 0", borderBottom: `1px solid ${V.borderLight}`, fontFamily: "'DM Sans', sans-serif" }}>
                  <span style={{ fontSize: 14 }}>{t.icon} {t.label}</span>
                  <span style={{ fontSize: 14, fontWeight: 700, color: V.accent }}>{t.val} {t.unit}</span>
                </div>
              ))}
            </Card>

            <button style={{ width: "100%", padding: "16px", borderRadius: 16, border: "none", background: V.gradient, color: "#FFF", fontSize: 15, fontWeight: 800, cursor: "pointer", boxShadow: `0 4px 20px rgba(${V.accentRGB}, 0.3)`, letterSpacing: .3, fontFamily: "'Source Serif 4', serif" }}>
              VitalPhase Premium — 59,99€ / Jahr
            </button>
            <div style={{ textAlign: "center", fontSize: 11, color: V.textMuted, fontFamily: "'DM Sans', sans-serif" }}>7 Tage kostenlos testen · Jederzeit kündbar</div>
          </>
        )}
      </div>

      {/* BOTTOM NAV */}
      <div style={{ position: "fixed", bottom: 0, left: "50%", transform: "translateX(-50%)", width: "100%", maxWidth: 430, background: V.surfaceGlass, backdropFilter: "blur(20px) saturate(180%)", WebkitBackdropFilter: "blur(20px) saturate(180%)", borderTop: `1px solid ${V.border}`, display: "flex", justifyContent: "space-around", padding: "6px 0 calc(6px + env(safe-area-inset-bottom, 0px))", zIndex: 80 }}>
        {navItems.map(item => (
          <button key={item.key} onClick={() => setTab(item.key)} style={{ border: "none", background: "none", cursor: "pointer", display: "flex", flexDirection: "column", alignItems: "center", gap: 2, padding: "6px 18px", borderRadius: 12 }}>
            <span style={{ fontSize: 22, filter: tab === item.key ? "none" : "grayscale(1)", opacity: tab === item.key ? 1 : .35, transition: "all .2s" }}>{item.icon}</span>
            <span style={{ fontSize: 10, fontWeight: 700, color: tab === item.key ? V.accent : V.textMuted, transition: "color .2s", fontFamily: "'DM Sans', sans-serif" }}>{item.label}</span>
            {tab === item.key && <div style={{ width: 5, height: 5, borderRadius: 3, background: V.accent, marginTop: 1 }} />}
          </button>
        ))}
      </div>
    </div>
  );
}
