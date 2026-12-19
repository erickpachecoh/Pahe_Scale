// netlify/functions/gemini.js
// Proxy seguro para Gemini API. La API key vive en Netlify env vars.
// Verificación opcional de reCAPTCHA v3 si REQUIRE_RECAPTCHA=true.

exports.handler = async function (event) {
  if (event.httpMethod !== "POST") {
    return { statusCode: 405, body: JSON.stringify({ error: "Método no permitido" }) };
  }

  let payload;
  try {
    payload = JSON.parse(event.body || "{}");
  } catch (e) {
    return { statusCode: 400, body: JSON.stringify({ error: "JSON inválido" }) };
  }

  const { systemPrompt, userMessage, isJson, recaptchaToken } = payload;

  if (!userMessage || typeof userMessage !== "string") {
    return { statusCode: 400, body: JSON.stringify({ error: "userMessage requerido" }) };
  }

  // === Verificación opcional de reCAPTCHA v3 ===
  const RECAPTCHA_SECRET = process.env.SITE_RECAPTCHA_SECRET;
  const REQUIRE_RECAPTCHA = process.env.REQUIRE_RECAPTCHA === "true";

  if (REQUIRE_RECAPTCHA && RECAPTCHA_SECRET) {
    if (!recaptchaToken) {
      return { statusCode: 400, body: JSON.stringify({ error: "Token reCAPTCHA requerido" }) };
    }
    try {
      const params = new URLSearchParams();
      params.append("secret", RECAPTCHA_SECRET);
      params.append("response", recaptchaToken);

      const verifyRes = await fetch("https://www.google.com/recaptcha/api/siteverify", {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: params.toString()
      });
      const verifyData = await verifyRes.json();

      if (!verifyData.success) {
        return { statusCode: 403, body: JSON.stringify({ error: "Verificación reCAPTCHA fallida", codes: verifyData["error-codes"] }) };
      }
      if (verifyData.score !== undefined && verifyData.score < 0.5) {
        return { statusCode: 403, body: JSON.stringify({ error: "Score reCAPTCHA bajo", score: verifyData.score }) };
      }
    } catch (err) {
      console.error("reCAPTCHA verify error:", err);
      return { statusCode: 500, body: JSON.stringify({ error: "No se pudo verificar reCAPTCHA" }) };
    }
  }

  // === Llamada a Gemini ===
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    console.error("GEMINI_API_KEY no configurada en Netlify");
    return { statusCode: 500, body: JSON.stringify({ error: "Configuración del servidor incompleta" }) };
  }

  // Modelo: gemini-2.5-flash-lite (elegido por el usuario)
  // Alternativas válidas: gemini-2.0-flash, gemini-1.5-flash
  const MODEL = "gemini-2.5-flash-lite";
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${apiKey}`;

  const geminiPayload = {
    ...(systemPrompt && { systemInstruction: { parts: [{ text: systemPrompt }] } }),
    contents: [
      { role: "user", parts: [{ text: userMessage }] }
    ],
    generationConfig: {
      temperature: 0.7,
      maxOutputTokens: 1000,
      ...(isJson && { responseMimeType: "application/json" })
    }
  };

  try {
    const response = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(geminiPayload)
    });

    const data = await response.json();

    if (!response.ok) {
      console.error("Gemini error:", data);
      return {
        statusCode: response.status,
        body: JSON.stringify({ error: data.error?.message || "Error en Gemini" })
      };
    }

    const replyText = data.candidates?.[0]?.content?.parts?.[0]?.text || "";
    return {
      statusCode: 200,
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ reply: replyText })
    };
  } catch (error) {
    console.error("Fetch error:", error);
    return {
      statusCode: 500,
      body: JSON.stringify({ error: "Error interno del servidor", details: error.message })
    };
  }
};
