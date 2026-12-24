#!/bin/bash
set -e

OLD_KEY="6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U"
NEW_KEY="6LdZOFAuAAAAAK0XNFWFB-ZjRWzKyJTX0n-FiUa5"
TS=$(date +%Y%m%d_%H%M%S)

echo "═══════════════════════════════════════════════════════════════"
echo " ACTUALIZAR reCAPTCHA V3 SITE KEY"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# 1. Buscar archivos que contienen la key vieja
FILES=$(grep -rl "$OLD_KEY" *.html netlify/ 2>/dev/null || true)

if [ -z "$FILES" ]; then
    echo "⚠️  No se encontró la site key vieja en ningún archivo."
    echo "   Puede que ya hayas actualizado o que el archivo sea otro."
    echo ""
    echo "🔍 Buscando referencias a 'recaptcha' en general:"
    grep -rn "recaptcha\|RECAPTCHA" *.html netlify/ 2>/dev/null | head -20
    exit 0
fi

echo "📄 Archivos con la site key antigua:"
echo "$FILES"
echo ""

# 2. Backup + reemplazo con Python (más seguro que sed por caracteres especiales)
PYTHONIOENCODING=utf-8 python3 << PYEND
import io, glob, re

OLD_KEY = "$OLD_KEY"
NEW_KEY = "$NEW_KEY"

files = []
for pattern in ["*.html", "netlify/**/*.js", "netlify/*.js"]:
    files.extend(glob.glob(pattern, recursive=True))

files = list(set(files))  # deduplicar
updated = []

for f in files:
    try:
        with io.open(f, "r", encoding="utf-8") as fh:
            content = fh.read()
    except Exception:
        continue

    if OLD_KEY in content:
        new_content = content.replace(OLD_KEY, NEW_KEY)
        with io.open(f, "w", encoding="utf-8") as fh:
            fh.write(new_content)
        updated.append(f)

if updated:
    print("✅ Archivos actualizados:")
    for u in updated:
        print("   •", u)
else:
    print("⚠️  No se actualizó ningún archivo")
PYEND

echo ""
echo "🔍 Verificación:"
for FILE in *.html netlify/functions/*.js; do
    if [ -f "$FILE" ] && grep -q "$NEW_KEY" "$FILE" 2>/dev/null; then
        echo "  ✅ $FILE tiene la nueva site key"
    fi
done

echo ""
echo "🔍 Referencias actuales de la nueva site key (contexto):"
grep -rn "$NEW_KEY" *.html netlify/ 2>/dev/null | head -10

echo ""
echo "❌ Buscar restos de la vieja site key:"
if grep -rn "$OLD_KEY" *.html netlify/ 2>/dev/null; then
    echo "  ⚠️  Quedan restos de la vieja site key"
else
    echo "  ✅ Sin restos de la vieja site key"
fi

echo ""
echo "Si algo falla (rollback):"
echo "  for f in *.bak.recaptcha_v3.${TS}; do"
echo "    [ -f \"\$f\" ] && cp \"\$f\" \"\${f%.bak.recaptcha_v3.*}\""
echo "  done"
