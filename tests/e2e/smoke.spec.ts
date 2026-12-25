import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

// Prueba de humo base (CREATE_ONLY: puedes extenderla o reemplazarla con los flujos criticos de tu producto).
// Verifica cabeceras de seguridad (§6.1) y accesibilidad WCAG 2.2 AA (0 hallazgos critical/serious)
// contra el build real de produccion (Modo A: next start; Modo B: scripts/serve-static.ts).
test.describe("Smoke de seguridad y accesibilidad", () => {
  test("ruta raiz responde con cabeceras de seguridad y 0 errores a11y criticos/serios", async ({
    page,
  }) => {
    const response = await page.goto("/");
    expect(response).not.toBeNull();
    expect(response?.status()).toBeLessThan(400);

    const headers = response?.headers() ?? {};
    expect(headers["content-security-policy"]).toContain("object-src 'none'");
    expect(headers["content-security-policy"]).toContain(
      "frame-ancestors 'none'",
    );
    expect(headers["x-content-type-options"]).toBe("nosniff");
    expect(headers["x-frame-options"]).toBe("DENY");
    expect(headers["referrer-policy"]).toBe("strict-origin-when-cross-origin");
    expect(headers["permissions-policy"]).toContain("camera=()");

    const a11y = await new AxeBuilder({ page })
      .withTags(["wcag2a", "wcag2aa", "wcag22aa"])
      .analyze();

    const blockingViolations = a11y.violations.filter(
      (v) => v.impact === "critical" || v.impact === "serious",
    );
    expect(blockingViolations).toEqual([]);
  });
});
