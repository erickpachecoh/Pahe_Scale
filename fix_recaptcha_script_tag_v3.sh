#!/bin/bash
set -e
FILE="diagnostico.html"
BACKUP="diagnostico.html.bak.script_tag_v3.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

PYTHONIOENCODING=utf-8 python3 << 'PYEND'
import io, re

FILE = "diagnostico.html"
SITE_KEY = "6LdZOFAuAAAAAK0XNFWFB-ZjRWzKyJTX0n-FiUa5"

with io.open(FILE, "r", encoding="utf-8") as f:
    c = f.read()

# 1. Cambiar enterprise.js → api.js
if "recaptcha/enterprise.js" in c:
    c = c.replace(
        "https://www.google.com/recaptcha/enterprise.js?render=" + SITE_KEY,
        "https://www.google.com/recaptcha/api.js?render=" + SITE_KEY
    )
    c = c.replace("recaptcha/enterprise.js", "recaptcha/api.js")
    print("  ✅ enterprise.js → api.js")
else:
    print("  ℹ️  No había enterprise.js")

# 2. Asegurar que el script tag esté con la key correcta
if "recaptcha/api.js?render=" + SITE_KEY not in c:
    print("  ⚠️  Script tag con api.js no encontrado, insertando...")
    if "</head>" in c:
        tag = '<script src="https://www.google.com/recaptcha/api.js?render=' + SITE_KEY + '"></script>\n'
        c = c.replace("</head>", tag + "</head>", 1)
        print("  ✅ Script tag insertado")
else:
    print("  ✅ Script tag correcto")

with io.open(FILE, "w", encoding="utf-8") as f:
    f.write(c)
PYEND

echo ""
echo "🔍 Verificación:"
grep -q "recaptcha/api.js?render=6LdZOFAuAAAAAK0XNFWFB-ZjRWzKyJTX0n-FiUa5" "$FILE" && echo "  ✅ api.js con site key nueva" || echo "  ❌ api.js no encontrado"
grep -q "enterprise.js" "$FILE" && echo "  ⚠️  Aún hay enterprise.js" || echo "  ✅ Sin enterprise.js"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
