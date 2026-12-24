// netlify/functions/verify-recaptcha.js
exports.handler = async (event) => {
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

  const API_KEY = process.env.SITE_RECAPTCHA_SECRET;
  if (!API_KEY) {
    console.error('SITE_RECAPTCHA_SECRET no está configurada en Netlify');
    return {
      statusCode: 500,
      body: JSON.stringify({ success: false, error: 'Server misconfiguration' }),
    };
  }

  let token, expectedAction;
  try {
    const body = JSON.parse(event.body || '{}');
    token = body.token;
    expectedAction = body.action || 'diagnostico';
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

  try {
    const url = `https://recaptchaenterprise.googleapis.com/v1/projects/pahe-scale/assessments?key=${API_KEY}`;

    const googleRes = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        event: {
          token: token,
          expectedAction: expectedAction,
          siteKey: '6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U',
        },
      }),
    });

    const data = await googleRes.json();

    if (!data.tokenProperties?.valid) {
      console.warn('reCAPTCHA Enterprise rechazado:', data.tokenProperties?.invalidReason || data);
      return {
        statusCode: 200,
        body: JSON.stringify({
          success: false,
          errors: [data.tokenProperties?.invalidReason || 'INVALID_TOKEN'],
        }),
      };
    }

    return {
      statusCode: 200,
      body: JSON.stringify({
        success: true,
        score: data.riskAnalysis?.score ?? 0,
        action: data.tokenProperties?.action,
        hostname: data.tokenProperties?.hostname,
      }),
    };
  } catch (err) {
    console.error('Error al verificar reCAPTCHA Enterprise:', err);
    return {
      statusCode: 500,
      body: JSON.stringify({ success: false, error: 'Verification failed' }),
    };
  }
};
