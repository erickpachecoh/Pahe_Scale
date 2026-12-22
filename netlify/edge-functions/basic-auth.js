// netlify/edge-functions/basic-auth.js
// Protección básica con usuario/contraseña para staging.
// - Si SITE_PASSWORD no está configurada en Netlify → público (para lanzamiento)
// - Si SITE_PASSWORD está configurada → requiere basic auth
// - Los assets estáticos (CSS, JS, imágenes, fuentes) siempre pasan sin auth

export default async (request, context) => {
  const url = new URL(request.url);

  // Assets estáticos: no requieren auth
  if (url.pathname.match(/\.(css|js|png|jpg|jpeg|svg|woff|woff2|ico|webp|mp4|gif|pdf|xml|txt|json)$/i)) {
    return context.next();
  }

  const PASSWORD = Netlify.env.get('SITE_PASSWORD');
  const USERNAME = Netlify.env.get('SITE_USERNAME') || 'pahe';

  // Si no hay password configurado → sitio público
  if (!PASSWORD) {
    return context.next();
  }

  const authHeader = request.headers.get('authorization');
  if (authHeader && authHeader.startsWith('Basic ')) {
    try {
      const decoded = atob(authHeader.slice(6));
      const idx = decoded.indexOf(':');
      const user = decoded.slice(0, idx);
      const pass = decoded.slice(idx + 1);
      if (user === USERNAME && pass === PASSWORD) {
        return context.next();
      }
    } catch (e) {
      // fallthrough
    }
  }

  return new Response('🔒 Staging privado. Ingresa tu usuario y contraseña.', {
    status: 401,
    headers: {
      'WWW-Authenticate': 'Basic realm="Pahe Scale Staging", charset="UTF-8"',
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
};

export const config = { path: '/*' };
