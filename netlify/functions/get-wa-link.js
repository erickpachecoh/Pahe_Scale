// netlify/functions/get-wa-link.js
// El rateLimit NO va en netlify.toml. Va aquí, en el config exportado.

export const config = {
    path: "/api/get-wa-link",
    rateLimit: {
        action: "rate_limit",
        aggregateBy: ["ip", "domain"],
        windowSize: 60,   // entre 1 y 180 segundos
        windowLimit: 20   // 20 peticiones por IP cada 60 s
    }
};

export default async (req, context) => {
    const url = new URL(req.url);
    const marcaId = (url.searchParams.get("marca") || "").toUpperCase();
    const productoIdx = url.searchParams.get("producto");

    if (!marcaId) {
        return new Response("Falta el parámetro marca", { status: 400 });
    }

    // Los números viven SOLO en variables de entorno de Netlify.
    // Formato: WA_MARCA_1, WA_MARCA_2, WA_MARCA_3...
    const envKey = `WA_${marcaId.replace(/[^A-Z0-9]/g, "_")}`;
    const numero = process.env[envKey] || process.env.WA_DEFAULT;

    if (!numero) {
        return new Response("Número no configurado", { status: 404 });
    }

    let mensaje = "Hola, encontré este producto en Catálogo Emergente y me gustaría conocer más.";

    if (productoIdx !== null && productoIdx !== "") {
        mensaje = `Hola, encontré este producto en Catálogo Emergente y me gustaría conocer más del producto #${Number(productoIdx) + 1}.`;
    }

    const waUrl = `https://wa.me/${numero}?text=${encodeURIComponent(mensaje)}`;

    // Redirección 302: el número nunca se envía al navegador.
    return Response.redirect(waUrl, 302);
};