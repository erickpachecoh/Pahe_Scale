#!/bin/bash
# Solo verifica — no modifica nada

SITE_KEY="6LdZOFAuAAAAAK0XNFWFB-ZjRWzKyJTX0n-FiUa5"

echo "═══════════════════════════════════════════════════════════════"
echo " VERIFICAR CONFIGURACIÓN reCAPTCHA V3"
echo "═══════════════════════════════════════════════════════════════"
echo ""

echo "1️⃣  Site key nueva en HTML:"
if grep -q "$SITE_KEY" diagnostico.html 2>/dev/null; then
    echo "   ✅ Site key encontrada en diagnostico.html"
    echo "   📍 Ocurrencias:"
    grep -n "$SITE_KEY" diagnostico.html
else
    echo "   ❌ Site key NO encontrada en diagnostico.html"
fi

echo ""
echo "2️⃣  Script tag recaptcha/api.js en <head>:"
if grep -q "recaptcha/api.js?render=$SITE_KEY" diagnostico.html 2>/dev/null; then
    echo "   ✅ Script tag con render=SITE_KEY"
else
    echo "   ❌ Script tag no encontrado con la nueva site key"
    echo "   📍 Referencias actuales:"
    grep -n "recaptcha/api.js" diagnostico.html | head -3
fi

echo ""
echo "3️⃣  Constante RECAPTCHA_SITE_KEY en JS:"
if grep -q "RECAPTCHA_SITE_KEY = '$SITE_KEY'" diagnostico.html 2>/dev/null; then
    echo "   ✅ Constante correcta"
elif grep -q "RECAPTCHA_SITE_KEY" diagnostico.html 2>/dev/null; then
    echo "   ⚠️  Constante existe pero valor distinto:"
    grep -n "RECAPTCHA_SITE_KEY" diagnostico.html | head -3
else
    echo "   ❌ Constante no encontrada"
fi

echo ""
echo "4️⃣  Función verify-recaptcha.js:"
if [ -f "netlify/functions/verify-recaptcha.js" ]; then
    echo "   ✅ Archivo existe"
    if grep -q "SITE_RECAPTCHA_SECRET" netlify/functions/verify-recaptcha.js; then
        echo "   ✅ Lee env var SITE_RECAPTCHA_SECRET"
    else
        echo "   ❌ No lee SITE_RECAPTCHA_SECRET"
    fi
    if grep -q "score: data.score" netlify/functions/verify-recaptcha.js; then
        echo "   ✅ Devuelve score (V3 correcto)"
    else
        echo "   ⚠️  No devuelve score (¿es V2?)"
    fi
    if grep -q "NETLIFY_DEV" netlify/functions/verify-recaptcha.js; then
        echo "   ✅ Tiene bypass para NETLIFY_DEV"
    else
        echo "   ⚠️  Sin bypass dev (local pedirá reCAPTCHA real)"
    fi
else
    echo "   ❌ Archivo verify-recaptcha.js no encontrado"
fi

echo ""
echo "5️⃣  Env var en Netlify (verifica en el dashboard UI):"
echo "   ⚙️  Netlify → Site configuration → Environment variables"
echo "   ⚙️  Debe existir: SITE_RECAPTCHA_SECRET = <tu secret nuevo>"
echo "   ⚙️  Verifica que esté en scope 'All scopes' o al menos 'Production' + 'Deploy previews'"

echo ""
echo "6️⃣  Dominios autorizados en Google reCAPTCHA admin:"
echo "   ⚙️  Ve a https://www.google.com/recaptcha/admin"
echo "   ⚙️  Selecciona tu sitio con site key $SITE_KEY"
echo "   ⚙️  En 'Domains' debe estar:"
echo "       • pahescale.com"
echo "       • localhost      ← CRÍTICO para probar en netlify dev"
echo "       • 127.0.0.1"
echo ""
echo "   ⚠️  Si localhost NO está en la lista, V3 devolverá error aunque la site key sea correcta."

echo ""
echo "═══════════════════════════════════════════════════════════════"
