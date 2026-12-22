#!/bin/bash
set -e
FILE="diagnostico.html"
BACKUP="diagnostico.html.bak.recaptcha2.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

python3 << 'PYEND'
import io

FILE = "diagnostico.html"

with io.open(FILE, "r", encoding="utf-8") as f:
    c = f.read()

MARKER = "verify-recaptcha"
if MARKER in c:
    print("  ℹ️  Integración reCAPTCHA en callGemini ya aplicada")
    raise SystemExit(0)

OLD_START = '''async function callGemini() {
                const userMessage = buildGeminiUserMessage();'''

NEW_START = '''async function callGemini() {
                // ─── 1. reCAPTCHA v3 antes de gastar cuota de Gemini ───
                console.log('[PAHE RUBÍ] Solicitando token reCAPTCHA...');
                let recaptchaToken;
                try {
                    recaptchaToken = await getRecaptchaToken('diagnostico');
                } catch (e) {
                    console.error('[PAHE RUBÍ] reCAPTCHA error:', e);
                    throw new Error('No se pudo verificar reCAPTCHA. Recarga la página e intenta de nuevo.');
                }

                const verifyRes = await fetch('/.netlify/functions/verify-recaptcha', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ token: recaptchaToken })
                });
                const verifyData = await verifyRes.json();
                console.log('[PAHE RUBÍ] reCAPTCHA verify result:', verifyData);

                if (!verifyData.success) {
                    throw new Error('Verificación reCAPTCHA fallida. ' + (verifyData.errors && verifyData.errors.length ? verifyData.errors.join(', ') : 'Intenta de nuevo.'));
                }
                if (verifyData.score !== undefined && verifyData.score < 0.5) {
                    throw new Error('Puntuación de seguridad baja (' + verifyData.score + '). Intenta de nuevo o usa WhatsApp.');
                }

                // ─── 2. Ahora sí: Gemini ───
                const userMessage = buildGeminiUserMessage();'''

if OLD_START in c:
    c = c.replace(OLD_START, NEW_START, 1)
    with io.open(FILE, "w", encoding="utf-8") as f:
        f.write(c)
    print("  ✅ callGemini ahora verifica reCAPTCHA antes de Gemini")
else:
    print("  ⚠️  Anchor callGemini no encontrado. Verifica manualmente:")
    print("     grep -n 'async function callGemini' diagnostico.html")
PYEND

echo ""
echo "🔍 Verificación:"
grep -q "verify-recaptcha" diagnostico.html && echo "  ✅ Llamada a verify-recaptcha" || echo "  ❌ verify-recaptcha"
grep -q "recaptchaToken = await getRecaptchaToken('diagnostico')" diagnostico.html && echo "  ✅ Token solicita" || echo "  ❌ Token solicita"
grep -q "verifyData.score < 0.5" diagnostico.html && echo "  ✅ Umbral 0.5" || echo "  ❌ Umbral 0.5"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
