# Referencias Oficiales y Estándares Neutrales (Kit SDLC v1.3.2 — Perfil Next.js 16 + Bun)

Fuentes oficiales y estándares verificados en diciembre de 2026 (referencias base consolidadas del kit + referencias del perfil frontend).

## Estándares base del kit SDLC v1.3.2
1. Agentic AI Foundation (AAIF / Linux Foundation). *AGENTS.md — Open format for coding agents.* https://agents.md/
2. Agentic AI Foundation (AAIF). *Agent Skills Specification (`SKILL.md`).* https://agentskills.io/specification
3. The Linux Foundation. *Agentic AI Foundation: Agent Skills, Open Responses, OpenEnv, OpenSandbox.* 2026-10-22. https://www.linuxfoundation.org/press/agentic-ai-foundation-announces-four-new-projects-agent-skills-open-responses-openenv-and-opensandbox
4. Model Context Protocol (AAIF). *MCP Specification.* https://modelcontextprotocol.io/specification
5. OWASP GenAI Security Project. *OWASP Top 10 for Agentic Applications for 2026.* https://genai.owasp.org/resource/owasp-top-10-for-agentic-applications-for-2026/
6. OWASP Foundation. *Application Security Verification Standard (ASVS).* https://owasp.org/www-project-application-security-verification-standard/
7. NIST. *SP 800-218, Secure Software Development Framework (SSDF) v1.1* y *Rev. 1 / v1.2 IPD.* https://csrc.nist.gov/pubs/sp/800/218/final
8. OpenSSF / Linux Foundation. *SLSA Specification v1.2.* https://slsa.dev/spec/v1.2/
9. OWASP CycloneDX. *CycloneDX SBOM Standard.* https://cyclonedx.org/specification/overview/
10. DORA. *DORA's software delivery metrics: the four keys.* https://dora.dev/guides/dora-metrics-four-keys/
11. OpenTelemetry. *OpenTelemetry Documentation.* https://opentelemetry.io/docs/
12. Conventional Commits v1.0.0 (https://www.conventionalcommits.org/en/v1.0.0/), SemVer 2.0.0 (https://semver.org/), MADR (https://adr.github.io/madr/).
13. Fission AI OpenSpec (https://github.com/Fission-AI/openspec), Evil Martians Lefthook (https://github.com/evilmartians/lefthook), Gitleaks (https://github.com/gitleaks/gitleaks, modo solo parches desde mayo 2026), GitHub Rulesets / CodeQL v4 / release-please v5 / Anchore SBOM Action (`syft/pkg/cataloger/javascript/parse_bun_lock.go`).

## Referencias oficiales del perfil Next.js 16 + Bun (Frontend-Only)
14. Next.js 16 Documentation (`proxy.ts`, `agentRules`, `typedRoutes`, `reactCompiler`, `static-exports`, `content-security-policy`, `data-security`, `Dockerfile.bun`). https://nextjs.org/docs y https://github.com/vercel/next.js
15. React 19 Documentation. https://react.dev/
16. Bun Documentation (`bunfig.toml` `minimumReleaseAge`, `test.environment`, `test.pathIgnorePatterns`, `bun pm untrusted`, `bun audit`, `oven-sh/setup-bun`). https://bun.sh/docs y https://github.com/oven-sh/setup-bun
17. Biome v2 Documentation (`linter.domains` next/react, `biome ci`, `noRestrictedImports`). https://biomejs.dev/
18. Playwright Documentation (`@playwright/test >= 1.65` sobre Node 22/24/26, `@axe-core/playwright`). https://playwright.dev/docs/intro
19. W3C. *Web Content Accessibility Guidelines (WCAG) 2.2.* https://www.w3.org/TR/WCAG22/ y *Core Web Vitals.* https://web.dev/articles/vitals
20. CISA KEV / Next.js Advisory **CVE-2025-29927** (autorización fuera de middleware/`proxy.ts`).
21. Vercel Security Bulletin — *Malicious Agent Skills Listed on skills.sh* ("LeaderboardCoup", diciembre 2026): https://vercel.com/kb/bulletin/security-bulletin-malicious-agent-skills-listed-on-skills-sh · Skills oficiales de Next.js: https://github.com/vercel/next.js/tree/canary/skills · Skill transversal MIT `ub-mode`: https://github.com/unclebob/ub-mode
