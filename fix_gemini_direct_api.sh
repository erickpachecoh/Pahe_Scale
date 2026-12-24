#!/bin/bash
set -e
FILE="netlify/functions/gemini.js"
BACKUP="netlify/functions/gemini.js.bak.direct_api.$(date +%Y%m%d_%H%M%S)"
[ ! -f "$FILE" ] && { echo "❌ No se encontró $FILE"; exit 1; }
cp "$FILE" "$BACKUP"
echo "✅ Backup: $BACKUP"

cat > "$FILE" << 'JSEOF'
// netlify/functions/gemini.js
// Llama DIRECTAMENTE a la API de Google Gemini usando nuestra propia GEMINI_API_KEY.
// NO usa Netlify AI Gateway (evita el error "Direct AI Gateway access is not available on the free tier").

const MODEL_DEFAULT = "gemini-2.5-flash-lite";
const ENDPOINT_BASE = "https://generativelanguage.googleapis.com/v1beta/models";

exports.handler = async function (event) {
  if (event.httpMethod !== "POST") {
    return { statusCode: 405, headers: { "Content-Type": "application/json" }, body: JSON.stringify({ error: "Método no permitido" }) };
  }

  let payload;
  try {
    payload = JSON.parse(event.body || "{}");
  } catch (e) {
    return { statusCode: 400, headers: { "Content-Type": "application/json" }, body: JSON.stringify({ error: "JSON inválido" }) };
  }

  const { systemPrompt, userMessage, isJson } = payload;

  if (!userMessage || typeof userMessage !== "string") {
    return { statusCode: 400, headers: { "Content-Type": "application/json" }, body: JSON.stringify({ error: "userMessage requerido" }) };
  }

  // --- API KEY: preferimos la del entorno. En dev, permitimos GEMINI_API_KEY_DEV si existe ---
  const isDev = process.env.NETLIFY_DEV === "true" || process.env.CONTEXT === "dev";
  const apiKey = (isDev && process.env.GEMINI_API_KEY_DEV) || process.env.GEMINI_API_KEY;

  if (!apiKey) {
    console.error("GEMINI_API_KEY no configurada en Netlify");
    return { statusCode: 500, headers: { "Content-Type": "application/json" }, body: JSON.stringify({ error: "Configuración del servidor incompleta (falta GEMINI_API_KEY)" }) };
  }

  const MODEL = process.env.GEMINI_MODEL || MODEL_DEFAULT;
  // 👇 URL DIRECTA a Google. Ignoramos cualquier GOOGLE_GEMINI_BASE_URL que Netlify inyecte por el Gateway.
  const url = `${ENDPOINT_BASE}/${MODEL}:generateContent?key=${apiKey}`;

  const geminiPayload = {
    ...(systemPrompt && { systemInstruction: { parts: [{ text: systemPrompt }] } }),
    contents: [{ role: "user", parts: [{ text: userMessage }] }],
    generationConfig: {
      temperature: 0.7,
      maxOutputTokens: 1200,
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
        headers: { "Content-Type": "application/json" },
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
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ error: "Error interno del servidor", details: error.message })
    };
  }
};
JSEOF

echo ""
echo "🔍 Verificación:"
grep -q "generativelanguage.googleapis.com" netlify/functions/gemini.js && echo "  ✅ URL directa a Google" || echo "  ❌ URL no directa"
grep -q "GEMINI_API_KEY" netlify/functions/gemini.js && echo "  ✅ Usa GEMINI_API_KEY" || echo "  ❌ No usa GEMINI_API_KEY"
grep -q "GOOGLE_GEMINI_BASE_URL" netlify/functions/gemini.js && echo "  ⚠️  Aún hay referencia al Gateway" || echo "  ✅ Sin referencia al Gateway"
grep -q "Direct AI Gateway" netlify/functions/gemini.js && echo "  ⚠️  Aún hay texto del gateway" || echo "  ✅ Sin textos del gateway"

echo ""
echo "Si algo falla: cp $BACKUP $FILE"
