import { z } from "zod";

// Validacion fail-fast de variables PUBLICAS (`NEXT_PUBLIC_*`).
// NUNCA agregues secretos, tokens ni llaves API privadas aqui (se incrustan en el bundle cliente).
// Para variables privadas de Thin BFF (solo Modo A), usa `src/server/env.server.ts` con `import "server-only"`.
const publicEnvSchema = z.object({
  NEXT_PUBLIC_APP_URL: z.url().optional(),
  NEXT_PUBLIC_API_BASE_URL: z.url().optional(),
  NEXT_PUBLIC_IMG_ORIGINS: z.string().optional(),
});

export type PublicEnv = z.infer<typeof publicEnvSchema>;

export function getPublicEnv(): PublicEnv {
  return publicEnvSchema.parse({
    NEXT_PUBLIC_APP_URL: process.env.NEXT_PUBLIC_APP_URL || undefined,
    NEXT_PUBLIC_API_BASE_URL: process.env.NEXT_PUBLIC_API_BASE_URL || undefined,
    NEXT_PUBLIC_IMG_ORIGINS: process.env.NEXT_PUBLIC_IMG_ORIGINS || undefined,
  });
}
