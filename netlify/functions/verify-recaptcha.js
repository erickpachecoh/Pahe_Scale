// PAHE VERIFY-RECAPTCHA · DEV BYPASS v1
// netlify/functions/verify-recaptcha.js
// Verifica un token de reCAPTCHA v3 contra la API de Google.
// Devuelve success + score + action + hostname para que el frontend valide umbral.

exports.handler = async (event) => {
  // Bypass reCAPTCHA en dev (netlify dev)
  if (process.env.NETLIFY_DEV === 'true' || process.env.CONTEXT === 'dev') {
    return {
      statusCode: 200,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ success: true, score: 0.9, action: 'diagnostico', dev_mode: true })
    };
  }

  if (event.httpMethod !== 'POST') {
    return {
      statusCode: 405,
      body: JSON.stringify({ success: false, error: 'Method not allowed' }),
    };
  }

  const SECRET_KEY = process.env.SITE_RECAPTCHA_SECRET;
  if (!SECRET_KEY) {
    console.error('SITE_RECAPTCHA_SECRET no está configurada en Netlify');
    return {
      statusCode: 500,
      body: JSON.stringify({ success: false, error: 'Server misconfiguration' }),
    };
  }

  let token;
  try {
    const body = JSON.parse(event.body || '{}');
    token = body.token;
  } catch (e) {
    return {
      statusCode: 400,
      body: JSON.stringify({ success: false, error: 'Invalid JSON' }),
    };
  }

  if (!token) {
    return {
      statusCode: 400,
      body: JSON.stringify({ success: false, error: 'Missing token' }),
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

    const googleRes = await fetch('https://www.google.com/recaptcha/api/siteverify', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: params.toString(),
    });

    const data = await googleRes.json();

    if (!data.success) {
      console.warn('reCAPTCHA rechazado por Google:', data['error-codes']);
      return {
        statusCode: 200,
        body: JSON.stringify({
          success: false,
          errors: data['error-codes'] || [],
        }),
      };
    }

    return {
      statusCode: 200,
      body: JSON.stringify({
        success: true,
        score: data.score,
        action: data.action,
        challenge_ts: data.challenge_ts,
        hostname: data.hostname,
      }),
    };
  } catch (err) {
    console.error('Error al verificar reCAPTCHA:', err);
    return {
      statusCode: 500,
      body: JSON.stringify({ success: false, error: 'Verification failed' }),
    };
  }
};
