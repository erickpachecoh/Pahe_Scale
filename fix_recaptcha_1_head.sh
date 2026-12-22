#!/bin/bash
set -e
FILE="diagnostico.html"
BACKUP="diagnostico.html.bak.recaptcha1.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

python3 << 'PYEND'
import io

FILE = "diagnostico.html"
SITE_KEY = "6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U"

with io.open(FILE, "r", encoding="utf-8") as f:
    c = f.read()

changes = []

# ─────────────────────────────────────────────
# 1. Script tag reCAPTCHA en <head>
# ─────────────────────────────────────────────
if "recaptcha/api.js?render=" in c:
    print("  ℹ️  Script tag ya presente")
else:
    script_tag = f'\n    <script src="https://www.google.com/recaptcha/api.js?render={SITE_KEY}"></script>\n</head>'
    if "</head>" in c:
        c = c.replace("</head>", script_tag, 1)
        changes.append("Script tag reCAPTCHA en <head>")
    else:
        print("  ⚠️  </head> no encontrado")

# ─────────────────────────────────────────────
# 2. Helper getRecaptchaToken + constante SITE_KEY
# ─────────────────────────────────────────────
if "function getRecaptchaToken" in c:
    print("  ℹ️  Helper ya presente")
else:
    helper = f'''const RECAPTCHA_SITE_KEY = '{SITE_KEY}';

            async function getRecaptchaToken(action) {{
                return new Promise((resolve, reject) => {{
                    if (typeof grecaptcha === 'undefined') {{
                        reject(new Error('reCAPTCHA no cargó. Recarga la página.'));
                        return;
                    }}
                    grecaptcha.ready(() => {{
                        grecaptcha.execute(RECAPTCHA_SITE_KEY, {{ action }})
                            .then(token => {{
                                console.log('[PAHE RUBÍ] reCAPTCHA token OK:', token.slice(0, 20) + '...');
                                resolve(token);
                            }})
                            .catch(err => {{
                                console.error('[PAHE RUBÍ] reCAPTCHA execute error:', err);
                                reject(err);
                            }});
                    }});
                }});
            }}

            async function callGemini() {{'''
    anchor = "async function callGemini() {"
    if anchor in c:
        c = c.replace(anchor, helper, 1)
        changes.append("Helper getRecaptchaToken + RECAPTCHA_SITE_KEY")
    else:
        print("  ⚠️  Anchor callGemini no encontrado")

with io.open(FILE, "w", encoding="utf-8") as f:
    f.write(c)

print("\n📊 Cambios: " + (", ".join(changes) if changes else "ninguno"))
PYEND

echo ""
echo "🔍 Verificación:"
grep -q "recaptcha/api.js?render=6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U" diagnostico.html && echo "  ✅ Script tag" || echo "  ❌ Script tag"
grep -q "function getRecaptchaToken" diagnostico.html && echo "  ✅ Helper" || echo "  ❌ Helper"
grep -q "RECAPTCHA_SITE_KEY = '6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U'" diagnostico.html && echo "  ✅ Site key const" || echo "  ❌ Site key const"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
