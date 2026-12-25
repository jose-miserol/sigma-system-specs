import type { NextConfig } from "next";

const isDev = process.env.NODE_ENV === "development";
const apiOrigin = process.env.NEXT_PUBLIC_API_BASE_URL ?? "";
const imgOrigins = process.env.NEXT_PUBLIC_IMG_ORIGINS ?? "";

// CSP base para Modo A sin nonces (compatible con cache/estatico).
// Si optas por CSP estricta con nonces en src/proxy.ts, sustituye 'unsafe-inline'
// en script-src por 'nonce-<random>' 'strict-dynamic' (requiere renderizado dinamico sin ISR/PPR).
const cspDirectives = [
  "default-src 'self'",
  `script-src 'self' 'unsafe-inline'${isDev ? " 'unsafe-eval'" : ""}`,
  "style-src 'self' 'unsafe-inline'",
  `img-src 'self' blob: data:${imgOrigins ? ` ${imgOrigins}` : ""}`,
  "font-src 'self'",
  `connect-src 'self'${apiOrigin ? ` ${apiOrigin}` : ""}`,
  "object-src 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "frame-ancestors 'none'",
  ...(isDev ? [] : ["upgrade-insecure-requests"]),
].join("; ");

const securityHeaders = [
  { key: "Content-Security-Policy", value: cspDirectives },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  {
    key: "Permissions-Policy",
    value: "camera=(), microphone=(), geolocation=()",
  },
  { key: "X-Frame-Options", value: "DENY" },
  ...(isDev
    ? []
    : [
        {
          key: "Strict-Transport-Security",
          value: "max-age=63072000; includeSubDomains",
        },
      ]),
];

const nextConfig: NextConfig = {
  // Obligatorio: evita que `next dev` (Next.js 16.5+) inyecte bloques gestionados en AGENTS.md rompiendo el tope de 50/60 lineas.
  agentRules: false,
  output: "standalone",
  poweredByHeader: false,
  typedRoutes: true,
  reactCompiler: true,
  // Explicito por KISS: activar como opt-in deliberado cuando las rutas dinamicas esten envueltas en <Suspense>.
  cacheComponents: false,
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
  images: {
    // Registra aqui unicamente hostnames exactos autorizados (prohibido hostname: "**").
    remotePatterns: [],
  },
  experimental: {
    // Next.js 16.5+: desactivar tambien los bloques independientes de upgrade y feedback en AGENTS.md.
    agentUpgrade: false,
    agentFeedback: false,
    // Limite de tamano de cuerpo para Thin BFF / Proxy (ajustar solo si hay necesidad justificada).
    proxyClientMaxBodySize: "1mb",
    // OBLIGATORIO poner en `true` si el proyecto activa un Thin BFF (src/app/api/) que procese objetos sensibles.
    taint: false,
  },
  async headers() {
    return [
      {
        source: "/(.*)",
        headers: securityHeaders,
      },
    ];
  },
};

export default nextConfig;
