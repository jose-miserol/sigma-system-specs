import { afterEach, describe, expect, it } from "bun:test";
import { getPublicEnv } from "@/shared/config/env";

const ORIGINAL_APP_URL = process.env.NEXT_PUBLIC_APP_URL;
const ORIGINAL_API_URL = process.env.NEXT_PUBLIC_API_BASE_URL;
const ORIGINAL_IMG_ORIGINS = process.env.NEXT_PUBLIC_IMG_ORIGINS;

afterEach(() => {
  if (ORIGINAL_APP_URL === undefined) {
    delete process.env.NEXT_PUBLIC_APP_URL;
  } else {
    process.env.NEXT_PUBLIC_APP_URL = ORIGINAL_APP_URL;
  }
  if (ORIGINAL_API_URL === undefined) {
    delete process.env.NEXT_PUBLIC_API_BASE_URL;
  } else {
    process.env.NEXT_PUBLIC_API_BASE_URL = ORIGINAL_API_URL;
  }
  if (ORIGINAL_IMG_ORIGINS === undefined) {
    delete process.env.NEXT_PUBLIC_IMG_ORIGINS;
  } else {
    process.env.NEXT_PUBLIC_IMG_ORIGINS = ORIGINAL_IMG_ORIGINS;
  }
});

describe("getPublicEnv", () => {
  it("acepta variables publicas validas u omitidas", () => {
    process.env.NEXT_PUBLIC_APP_URL = "http://localhost:3000";
    process.env.NEXT_PUBLIC_API_BASE_URL = "https://api.example.com";
    process.env.NEXT_PUBLIC_IMG_ORIGINS = "https://cdn.example.com";

    expect(getPublicEnv()).toEqual({
      NEXT_PUBLIC_APP_URL: "http://localhost:3000",
      NEXT_PUBLIC_API_BASE_URL: "https://api.example.com",
      NEXT_PUBLIC_IMG_ORIGINS: "https://cdn.example.com",
    });
  });

  it("falla de inmediato (fail-fast) ante una URL publica malformada", () => {
    process.env.NEXT_PUBLIC_API_BASE_URL = "no-es-una-url";
    expect(() => getPublicEnv()).toThrow();
  });
});
