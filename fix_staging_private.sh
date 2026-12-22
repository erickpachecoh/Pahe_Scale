#!/bin/bash
set -e
mkdir -p netlify/edge-functions

# ─── 1. Edge function de basic auth ───
EDGE_FILE="netlify/edge-functions/basic-auth.js"
if [ -f "$EDGE_FILE" ]; then
  echo "ℹ️  $EDGE_FILE ya existe, backup"
  cp "$EDGE_FILE" "$EDGE_FILE.bak.$(date +%Y%m%d_%H%M%S)"
fi

cat > "$EDGE_FILE" << 'JSEOF'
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
JSEOF
echo "✅ $EDGE_FILE creado"

# ─── 2. _headers con noindex ───
HEADERS_FILE="_headers"
if [ -f "$HEADERS_FILE" ]; then
  if grep -q "X-Robots-Tag" "$HEADERS_FILE"; then
    echo "ℹ️  _headers ya tiene X-Robots-Tag"
  else
    cp "$HEADERS_FILE" "$HEADERS_FILE.bak.$(date +%Y%m%d_%H%M%S)"
    printf '\n# Staging privado: no indexar en buscadores\n/*\n  X-Robots-Tag: noindex, nofollow\n' >> "$HEADERS_FILE"
    echo "✅ _headers actualizado con noindex"
  fi
else
  cat > "$HEADERS_FILE" << 'HEOF'
# Staging privado: no indexar en buscadores
/*
  X-Robots-Tag: noindex, nofollow
  X-Frame-Options: DENY
  X-Content-Type-Options: nosniff
HEOF
  echo "✅ _headers creado con noindex"
fi

# ─── 3. netlify.toml con edge_functions registrada ───
TOML_FILE="netlify.toml"
if [ ! -f "$TOML_FILE" ]; then
  cat > "$TOML_FILE" << 'TOEOF'
[build]
  publish = "."
  functions = "netlify/functions"

[[edge_functions]]
  function = "basic-auth"
  path = "/*"
TOEOF
  echo "✅ netlify.toml creado"
else
  if grep -q "basic-auth" "$TOML_FILE"; then
    echo "ℹ️  netlify.toml ya tiene basic-auth"
  else
    cp "$TOML_FILE" "$TOML_FILE.bak.$(date +%Y%m%d_%H%M%S)"
    printf '\n[[edge_functions]]\n  function = "basic-auth"\n  path = "/*"\n' >> "$TOML_FILE"
    echo "✅ netlify.toml actualizado con basic-auth"
  fi
fi

echo ""
echo "🔍 Verificación:"
[ -f netlify/edge-functions/basic-auth.js ] && echo "  ✅ Edge function" || echo "  ❌ Edge function"
grep -q "SITE_PASSWORD" netlify/edge-functions/basic-auth.js && echo "  ✅ SITE_PASSWORD check" || echo "  ❌ SITE_PASSWORD check"
grep -q "401" netlify/edge-functions/basic-auth.js && echo "  ✅ 401 response" || echo "  ❌ 401 response"
[ -f _headers ] && grep -q "X-Robots-Tag" _headers && echo "  ✅ noindex" || echo "  ❌ noindex"
grep -q "basic-auth" netlify.toml && echo "  ✅ netlify.toml registrada" || echo "  ❌ netlify.toml"

echo ""
echo "⚠️  Recuerda configurar en Netlify (Site configuration → Environment variables):"
echo "   • SITE_PASSWORD  = tu contraseña de staging"
echo "   • SITE_USERNAME  = (opcional, default: 'pahe')"
