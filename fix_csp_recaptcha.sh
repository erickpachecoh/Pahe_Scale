#!/bin/bash
set -e
TS=$(date +%Y%m%d_%H%M%S)
for f in netlify.toml _headers public/_headers; do
    [ -f "$f" ] && cp "$f" "${f}.bak.csp.${TS}" && echo "✅ Backup: ${f}.bak.csp.${TS}"
done

PYTHONIOENCODING=utf-8 python3 << 'PYEND'
import io, os, re

# CSP nueva (permite Google reCAPTCHA V3)
NEW_CSP = (
    "default-src 'self'; "
    "script-src 'self' 'unsafe-inline' https://www.google.com https://www.gstatic.com https://www.recaptcha.net; "
    "connect-src 'self' https://www.google.com https://www.gstatic.com https://www.recaptcha.net https://generativelanguage.googleapis.com; "
    "frame-src 'self' https://www.google.com https://www.recaptcha.net; "
    "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; "
    "font-src 'self' https://fonts.gstatic.com data:; "
    "img-src 'self' data: https:; "
    "frame-ancestors 'none'; "
    "base-uri 'self'; "
    "form-action 'self'"
)

def update_file(path):
    with io.open(path, "r", encoding="utf-8") as f:
        c = f.read()
    original = c

    # Caso 1: Content-Security-Policy = "..." dentro de netlify.toml
    # Caso 2: Content-Security-Policy: ... dentro de _headers
    pat = re.compile(r'(Content-Security-Policy\s*[:=]\s*)(["\'])(.*?)(\2)', re.DOTALL)
    if pat.search(c):
        c = pat.sub(lambda m: m.group(1) + m.group(2) + NEW_CSP + m.group(4), c, count=1)
    else:
        # Si no existe CSP en el archivo, no la forzamos (para no romper headers existentes)
        print(f"  ⚠️  {path}: no se encontró 'Content-Security-Policy', saltando")
        return False

    if c != original:
        with io.open(path, "w", encoding="utf-8") as f:
            f.write(c)
        print(f"  ✅ {path}: CSP actualizada")
        return True
    return False

touched = 0
for p in ["netlify.toml", "_headers", "public/_headers"]:
    if os.path.exists(p):
        if update_file(p):
            touched += 1

if touched == 0:
    print("  ⚠️  No se actualizó ningún archivo con CSP.")
    print("  🔎 Buscando 'Content-Security-Policy' en todo el proyecto...")
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs if d not in (".git", "node_modules")]
        for fn in files:
            fp = os.path.join(root, fn)
            try:
                with io.open(fp, "r", encoding="utf-8") as f:
                    if "Content-Security-Policy" in f.read():
                        print("     →", fp)
            except Exception:
                pass
PYEND

echo ""
echo "🔍 Verificación:"
grep -rn "Content-Security-Policy" netlify.toml _headers public/_headers 2>/dev/null | head -5
echo ""
grep -q "https://www.google.com" netlify.toml 2>/dev/null && echo "  ✅ google.com permitido en netlify.toml" || echo "  ⚠️  Revisar netlify.toml"
grep -q "https://www.google.com" _headers 2>/dev/null && echo "  ✅ google.com permitido en _headers" || true

echo ""
echo "⚠️  IMPORTANTE:"
echo "   Si tu CSP está en otro archivo (por ejemplo _redirects o en el HTML),"
echo "   pégame el resultado del '🔎 Buscando...' y lo ajustamos."
echo ""
echo "Si algo falla:"
for f in netlify.toml _headers public/_headers; do
    [ -f "${f}.bak.csp.${TS}" ] && echo "  cp ${f}.bak.csp.${TS} ${f}"
done
