#!/bin/bash
set -e
TS=$(date +%Y%m%d_%H%M%S)

mkdir -p _disabled_functions

for F in netlify/functions/gemini.js netlify/functions/verify-recaptcha.js; do
    if [ -f "$F" ]; then
        BASE=$(basename "$F")
        mv "$F" "_disabled_functions/${BASE}.${TS}.bak"
        echo "✅ Movido: $F → _disabled_functions/${BASE}.${TS}.bak"
    else
        echo "  ℹ️  No existe: $F"
    fi
done

echo ""
echo "🔍 Verificación:"
ls -la netlify/functions/ 2>/dev/null || echo "  ℹ️  netlify/functions no existe"
echo ""
[ -f "netlify/functions/gemini.js" ] && echo "  ⚠️  gemini.js sigue en functions" || echo "  ✅ gemini.js fuera"
[ -f "netlify/functions/verify-recaptcha.js" ] && echo "  ⚠️  verify-recaptcha.js sigue en functions" || echo "  ✅ verify-recaptcha.js fuera"

echo ""
echo "📌 Opcional en Netlify UI (Site configuration → Environment variables):"
echo "   Puedes borrar si quieres: GEMINI_API_KEY, SITE_RECAPTCHA_SECRET, SITE_PASSWORD, SITE_USERNAME"
echo "   (no es obligatorio; si quedan sin uso, no afectan)"
