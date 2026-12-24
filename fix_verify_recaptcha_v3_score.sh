#!/bin/bash
set -e
FILE="netlify/functions/verify-recaptcha.js"
BACKUP="netlify/functions/verify-recaptcha.js.bak.v3_score.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

cat > "$FILE" << 'JSEOF'
// netlify/functions/verify-recaptcha.js
// Verifica un token de reCAPTCHA v3 clásico contra Google siteverify.
// Devuelve success + score + action + hostname para validar umbral en frontend.
// Bypass automático en NETLIFY_DEV (netlify dev) para testing local.

const SITEVERIFY_URL = 'https://www.google.com/recaptcha/api/siteverify';

exports.handler = async (event) => {
  // Bypass en dev local (netlify dev)
  if (process.env.NETLIFY_DEV === 'true' || process.env.CONTEXT === 'dev') {
    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        success: true,
        score: 0.9,
        action: 'diagnostico',
        dev_mode: true
      })
    };
  }

  if (event.httpMethod !== 'POST') {
    return {
      statusCode: 405,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: false, error: 'Method not allowed' })
    };
  }

  const SECRET_KEY = process.env.SITE_RECAPTCHA_SECRET;
  if (!SECRET_KEY) {
    console.error('SITE_RECAPTCHA_SECRET no está configurada en Netlify');
    return {
      statusCode: 500,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: false, error: 'Server misconfiguration' })
    };
  }

  let token;
  try {
    const body = JSON.parse(event.body || '{}');
    token = body.token;
  } catch (e) {
    return {
      statusCode: 400,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: false, error: 'Invalid JSON' })
    };
  }

  if (!token) {
    return {
      statusCode: 400,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: false, error: 'Missing token' })
    };
  }

  const clientIp =
    event.headers['x-forwarded-for']?.split(',')[0].trim() ||
    event.headers['client-ip'] ||
    '';

  try {
    const params = new URLSearchParams();
    params.append('secret', SECRET_KEY);
    params.append('response', token);
    if (clientIp) params.append('remoteip', clientIp);

    const googleRes = await fetch(SITEVERIFY_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: params.toString()
    });

    const data = await googleRes.json();

    if (!data.success) {
      console.warn('reCAPTCHA rechazado por Google:', data['error-codes']);
      return {
        statusCode: 200,
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          success: false,
          errors: data['error-codes'] || []
        })
      };
    }

    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        success: true,
        score: data.score,
        action: data.action,
        challenge_ts: data.challenge_ts,
        hostname: data.hostname
      })
    };
  } catch (err) {
    console.error('Error al verificar reCAPTCHA:', err);
    return {
      statusCode: 500,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: false, error: 'Verification failed' })
    };
  }
};
JSEOF

echo ""
echo "🔍 Verificación:"
grep -q "score: data.score" netlify/functions/verify-recaptcha.js && echo "  ✅ Devuelve score" || echo "  ❌ Sin score"
grep -q "action: data.action" netlify/functions/verify-recaptcha.js && echo "  ✅ Devuelve action" || echo "  ❌ Sin action"
grep -q "NETLIFY_DEV" netlify/functions/verify-recaptcha.js && echo "  ✅ Bypass dev" || echo "  ❌ Sin bypass"
grep -q "SITE_RECAPTCHA_SECRET" netlify/functions/verify-recaptcha.js && echo "  ✅ Lee env var" || echo "  ❌ Sin env var"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
