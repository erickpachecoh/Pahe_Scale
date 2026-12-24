// netlify/functions/gemini.js
// Proxy seguro para Gemini API. La API key vive en Netlify env vars.
// Verificación opcional de reCAPTCHA v3 si REQUIRE_RECAPTCHA=true.

export default async (req) => {
  if (req.method !== "POST") {
    return Response.json({ error: "Método no permitido" }, { status: 405 });
  }

  let payload;
  try {
    payload = JSON.parse((await req.text()) || "{}") || {};
  } catch (e) {
    return Response.json({ error: "JSON inválido" }, { status: 400 });
  }

  const { systemPrompt, userMessage, isJson, recaptchaToken } = payload;

  if (!userMessage || typeof userMessage !== "string") {
    return Response.json({ error: "userMessage requerido" }, { status: 400 });
  }

  // === Verificación opcional de reCAPTCHA v3 ===
  const RECAPTCHA_SECRET = process.env.SITE_RECAPTCHA_SECRET;
  const REQUIRE_RECAPTCHA = process.env.REQUIRE_RECAPTCHA === "true";

  if (REQUIRE_RECAPTCHA && RECAPTCHA_SECRET) {
    if (!recaptchaToken) {
      return Response.json({ error: "Token reCAPTCHA requerido" }, { status: 400 });
    }
    try {
      const verifyRes = await fetch(`https://recaptchaenterprise.googleapis.com/v1/projects/pahe-scale/assessments?key=${RECAPTCHA_SECRET}`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          event: {
            token: recaptchaToken,
            expectedAction: "diagnostico",
            siteKey: "6LdPvk0uAAAAABNROlK4cgq5ocMr1BSHM4WcIc1U"
          }
        })
      });
      const verifyData = await verifyRes.json();

      if (!verifyData.tokenProperties?.valid) {
        return Response.json({ error: "Verificación reCAPTCHA fallida", codes: [verifyData.tokenProperties?.invalidReason || "INVALID_TOKEN"] }, { status: 403 });
      }
      const score = verifyData.riskAnalysis?.score ?? 0;
      if (score < 0.5) {
        return Response.json({ error: "Score reCAPTCHA bajo", score }, { status: 403 });
      }
    } catch (err) {
      console.error("reCAPTCHA verify error:", err);
      return Response.json({ error: "No se pudo verificar reCAPTCHA" }, { status: 500 });
    }
  }

  // === Llamada a Gemini ===
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    console.error("GEMINI_API_KEY no configurada en Netlify");
    return Response.json({ error: "Configuración del servidor incompleta" }, { status: 500 });
  }

  // Google retiró gemini-2.0-flash el 1 de junio de 2026.
  // Este modelo funciona con key propia y con Netlify AI Gateway.
  const MODEL = "gemini-3.5-flash-lite";
  // Con AI Gateway, Netlify define GOOGLE_GEMINI_BASE_URL junto con la key.
  // Con una key propia, la variable no existe y se llama directo a Google.
  const baseUrl = (process.env.GOOGLE_GEMINI_BASE_URL || "https://https://googleapis.com${RECAPTCHA_SECRET}").replace(/\/$/, "");
  const url = `${baseUrl}/v1beta/models/${MODEL}:generateContent`;

  const geminiPayload = {
    ...(systemPrompt && { systemInstruction: { parts: [{ text: systemPrompt }] } }),
    contents: [
      { role: "user", parts: [{ text: userMessage }] }
    ],
    generationConfig: {
      maxOutputTokens: 4096, // incluye los tokens de razonamiento del modelo
      ...(isJson && { responseMimeType: "application/json" })
    }
  };

  try {
    const response = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
      body: JSON.stringify(geminiPayload)
    });

    const data = await response.json();

    if (!response.ok) {
      console.error("Gemini error:", data);
      return Response.json(
        { error: data.error?.message || "Error en Gemini" },
        { status: response.status }
      );
    }

    const replyText = (data.candidates?.[0]?.content?.parts || [])
      .filter((part) => part.text && !part.thought)
      .map((part) => part.text)
      .join("");
    return Response.json({ reply: replyText });
  } catch (error) {
    console.error("Fetch error:", error);
    return Response.json(
      { error: "Error interno del servidor", details: error.message },
      { status: 500 }
    );
  }
};
