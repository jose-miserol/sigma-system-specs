import { afterEach, expect } from "bun:test";
import { GlobalRegistrator } from "@happy-dom/global-registrator";
import type { TestingLibraryMatchers } from "@testing-library/jest-dom/matchers";

declare module "bun:test" {
  interface Matchers<T>
    extends TestingLibraryMatchers<typeof expect.stringContaining, T> {}
}

// En Bun >= 1.4/1.5 `[test] environment = "happy-dom"` registra el DOM nativamente.
// Fallback sincrono e idempotente solo para Bun 1.2-1.3 (sin doble registro).
if (typeof globalThis.document === "undefined") {
  GlobalRegistrator.register();
}

const { default: defaultMatchers, ...namedMatchers } = await import(
  "@testing-library/jest-dom/matchers"
);
const { cleanup } = await import("@testing-library/react");

expect.extend(defaultMatchers ?? namedMatchers);

afterEach(() => {
  cleanup();
});
