#!/bin/bash
set -e
TS=$(date +%Y%m%d_%H%M%S)

# 1) Backup netlify.toml
if [ -f "netlify.toml" ]; then
    cp netlify.toml "netlify.toml.bak.no_basicauth.${TS}"
    echo "✅ Backup: netlify.toml.bak.no_basicauth.${TS}"
fi

# 2) Quitar bloques [[edge_functions]] de netlify.toml
PYTHONIOENCODING=utf-8 python3 << 'PYEND'
import io, re, os

if os.path.exists("netlify.toml"):
    with io.open("netlify.toml", "r", encoding="utf-8") as f:
        c = f.read()
    original = c
    # Eliminar todos los bloques [[edge_functions]] (basic-auth era el único)
    c = re.sub(r'\n?\s*\[\[edge_functions\]\][\s\S]*?(?=\n\s*\[|\Z)', '', c)
    if c != original:
        with io.open("netlify.toml", "w", encoding="utf-8") as f:
            f.write(c)
        print("  ✅ Bloques [[edge_functions]] eliminados de netlify.toml")
    else:
        print("  ℹ️  No había [[edge_functions]] en netlify.toml")
else:
    print("  ⚠️  netlify.toml no existe")
PYEND

# 3) Mover basic-auth.js fuera de edge-functions
EDGE="netlify/edge-functions/basic-auth.js"
if [ -f "$EDGE" ]; then
    mkdir -p _disabled_edge
    mv "$EDGE" "_disabled_edge/basic-auth.js.${TS}.bak"
    echo "✅ basic-auth.js movido a _disabled_edge/"
else
    echo "  ℹ️  basic-auth.js no existe (ya estaba eliminado)"
fi

echo ""
echo "🔍 Verificación:"
grep -q "basic-auth" netlify.toml 2>/dev/null && echo "  ⚠️  Aún menciona basic-auth en netlify.toml" || echo "  ✅ Sin basic-auth en netlify.toml"
grep -q "edge_functions" netlify.toml 2>/dev/null && echo "  ⚠️  Aún hay edge_functions" || echo "  ✅ Sin edge_functions"
[ -f "netlify/edge-functions/basic-auth.js" ] && echo "  ⚠️  basic-auth.js sigue en edge-functions" || echo "  ✅ basic-auth.js fuera de edge-functions"

echo ""
echo "⚠️  NOTA:"
echo "   Si al desplegar todavía pide contraseña, revisa en Netlify UI:"
echo "   Site configuration → Access & security → Visitor access / Password protection"
echo "   y desactívalo allí también."
echo ""
echo "Si algo falla: cp netlify.toml.bak.no_basicauth.${TS} netlify.toml"
echo "               mv _disabled_edge/basic-auth.js.${TS}.bak netlify/edge-functions/basic-auth.js"
