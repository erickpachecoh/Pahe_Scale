#!/bin/bash
set -e

echo "═══════════════════════════════════════════════════════"
echo " CREAR .env LOCAL (sin netlify link)"
echo "═══════════════════════════════════════════════════════"
echo ""
echo "Pega tu GEMINI_API_KEY REAL (la que está en Netlify):"
read -r KEY

if [ -z "$KEY" ]; then
    echo "❌ No ingresaste nada. Abortando."
    exit 1
fi

if [ "$KEY" = "AQ.Ab..." ] || [ "$KEY" = "AQ.Ab…" ]; then
    echo "❌ Pegaste el texto de ejemplo. Pega la llave completa real."
    exit 1
fi

KEY_LEN=${#KEY}
if [ "$KEY_LEN" -lt 30 ]; then
    echo "⚠️  La llave tiene solo $KEY_LEN caracteres. ¿Seguro está completa? (s/n)"
    read -r confirm
    [ "$confirm" != "s" ] && exit 1
fi

# Backup si ya existe .env
[ -f ".env" ] && cp .env ".env.bak.$(date +%Y%m%d_%H%M%S)"

# Escribir/actualizar GEMINI_API_KEY en .env
if [ -f ".env" ] && grep -q "^GEMINI_API_KEY=" .env; then
    sed -i "s|^GEMINI_API_KEY=.*|GEMINI_API_KEY=${KEY}|" .env
    echo "✅ .env actualizado"
else
    echo "GEMINI_API_KEY=${KEY}" >> .env
    echo "✅ .env creado"
fi

# Asegurar que .env esté en .gitignore
if [ -f ".gitignore" ]; then
    grep -q "^\.env$" .gitignore || echo ".env" >> .gitignore
else
    printf ".env\n.env.local\n" > .gitignore
fi

echo ""
echo "🔍 Verificación:"
grep "^GEMINI_API_KEY=" .env | sed 's/\(GEMINI_API_KEY=.\{12\}\).*/\1.../'

echo ""
echo "⚠️  IMPORTANTE:"
echo "   Si en tu terminal tienes exportada una variable global vieja, límpiala antes de reiniciar:"
echo "   unset GEMINI_API_KEY"
echo ""
echo "✅ Listo. Ahora reinicia netlify dev."
