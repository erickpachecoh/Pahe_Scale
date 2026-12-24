#!/bin/bash
set -e
FILE="diagnostico.html"
BACKUP="diagnostico.html.bak.whatsapp_only.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

PYTHONIOENCODING=utf-8 python3 << 'PYEND'
import io, re

FILE = "diagnostico.html"
with io.open(FILE, "r", encoding="utf-8") as f:
    c = f.read()

cambios = []

# 1) Volver a llamar a renderGift() al terminar el quiz
pat_call = re.compile(r'(state\.step\s*>=\s*QUESTIONS\.length\)\s*\{\s*)startPlanFlow(\(\)\s*;\s*return;)')
if pat_call.search(c):
    c = pat_call.sub(r'\1renderGift\2', c, count=1)
    cambios.append("Flujo → renderGift() (WhatsApp)")
else:
    # Fallback string exacto
    old = "if (state.step >= QUESTIONS.length) { startPlanFlow(); return; }"
    new = "if (state.step >= QUESTIONS.length) { renderGift(); return; }"
    if old in c:
        c = c.replace(old, new, 1)
        cambios.append("Flujo → renderGift() (fallback)")
    else:
        print("  ⚠️  No se encontró el call site de startPlanFlow en renderStep")

# 2) Quitar script tag de reCAPTCHA del <head>
pat_rec = re.compile(
    r'\s*<script[^>]*src=["\']https://www\.google\.com/recaptcha/[^"\']*["\'][^>]*>\s*</script>',
    re.IGNORECASE | re.DOTALL
)
if pat_rec.search(c):
    c = pat_rec.sub('', c)
    cambios.append("Script reCAPTCHA eliminado")

# 3) Quitar estilos de plan/agente/errores (solo los añadidos por la IA)
for sid in ["pahe-rubi-plan-styles", "pahe-rubi-agent-seducer-styles", "pahe-rubi-visible-errors-styles"]:
    pat_style = re.compile(
        r'\s*<style\s+id=["\']' + re.escape(sid) + r'["\'][^>]*>.*?</style>',
        re.DOTALL
    )
    if pat_style.search(c):
        c = pat_style.sub('', c)
        cambios.append(f"Style {sid} eliminado")

with io.open(FILE, "w", encoding="utf-8") as f:
    f.write(c)

print("\n📊 Cambios: " + (", ".join(cambios) if cambios else "ninguno"))
PYEND

echo ""
echo "🔍 Verificación:"
grep -q "renderGift(); return;" "$FILE" && echo "  ✅ Flujo termina en renderGift()" || echo "  ⚠️  Revisar call site"
grep -q "recaptcha/api.js" "$FILE" && echo "  ⚠️  Aún queda recaptcha/api.js" || echo "  ✅ Sin script reCAPTCHA"
grep -q "recaptcha/enterprise.js" "$FILE" && echo "  ⚠️  Aún queda enterprise.js" || echo "  ✅ Sin enterprise.js"
grep -q "pahe-rubi-plan-styles" "$FILE" && echo "  ⚠️  Aún queda style plan" || echo "  ✅ Style plan eliminado"
grep -q "pahe-rubi-agent-seducer-styles" "$FILE" && echo "  ⚠️  Aún queda style seducer" || echo "  ✅ Style seducer eliminado"
grep -q "function renderGift" "$FILE" && echo "  ✅ renderGift existe" || echo "  ❌ renderGift no existe"
grep -q "sendToWA" "$FILE" && echo "  ✅ sendToWA existe" || echo "  ❌ sendToWA no existe"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
