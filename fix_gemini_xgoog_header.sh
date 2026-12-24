#!/bin/bash
set -e
FILE="netlify/functions/gemini.js"
BACKUP="netlify/functions/gemini.js.bak.xgoog.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

PYTHONIOENCODING=utf-8 python3 << 'PYEND'
import io

FILE = "netlify/functions/gemini.js"
with io.open(FILE, "r", encoding="utf-8") as f:
    c = f.read()

# 1. Quitar ?key= de la URL
old_url = "const url = `${ENDPOINT_BASE}/${MODEL}:generateContent?key=${apiKey}`;"
new_url = "const url = `${ENDPOINT_BASE}/${MODEL}:generateContent`;"
if old_url in c:
    c = c.replace(old_url, new_url)
    print("  ✅ URL sin ?key=")
else:
    # Fallback: buscar cualquier línea con generateContent?key
    import re
    c2 = re.sub(r'generateContent\?key=\$\{apiKey\}', 'generateContent', c)
    if c2 != c:
        c = c2
        print("  ✅ URL sin ?key= (regex)")
    else:
        print("  ⚠️  No se encontró ?key= en URL (puede estar ya bien)")

# 2. Añadir header x-goog-api-key en el fetch
old_fetch = '''headers: { "Content-Type": "application/json" },'''
new_fetch = '''headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": apiKey
    },'''
if '"x-goog-api-key"' in c:
    print("  ℹ️  Header x-goog-api-key ya presente")
elif old_fetch in c:
    c = c.replace(old_fetch, new_fetch, 1)
    print("  ✅ Header x-goog-api-key añadido")
else:
    # Fallback si tiene formato con saltos de línea distintos
    import re
    pat = re.compile(r'headers:\s*\{\s*"Content-Type":\s*"application/json"\s*\}', re.DOTALL)
    if pat.search(c):
        c = pat.sub(new_fetch, c, count=1)
        print("  ✅ Header x-goog-api-key añadido (regex)")
    else:
        print("  ⚠️  No se encontró el headers del fetch para reemplazar")

with io.open(FILE, "w", encoding="utf-8") as f:
    f.write(c)
PYEND

echo ""
echo "🔍 Verificación:"
grep -q "x-goog-api-key" netlify/functions/gemini.js && echo "  ✅ Usa header x-goog-api-key" || echo "  ❌ No usa header"
grep -q "?key=" netlify/functions/gemini.js && echo "  ⚠️  Aún queda ?key=" || echo "  ✅ Sin ?key= en URL"
grep -q "generateContent`" netlify/functions/gemini.js && echo "  ✅ URL limpia" || echo "  ⚠️  Revisar URL"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
