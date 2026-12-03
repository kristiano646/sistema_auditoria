import { createHash, createHmac, timingSafeEqual } from "node:crypto";
import { z } from "zod";
import { env } from "../../config/env.js";
import { HttpError } from "../../shared/http-error.js";

const tokenHeader = { alg: "HS256", typ: "JWT" } as const;
const claimsSchema = z.object({
  sub: z.uuid(),
  sid: z.uuid(),
  iat: z.number().int(),
  exp: z.number().int(),
});

function getSecret(): string {
  if (!env.AUTH_JWT_SECRET) {
    throw new HttpError(
      503,
      "AUTH_NOT_CONFIGURED",
      "La autenticacion no esta configurada",
    );
  }

  return env.AUTH_JWT_SECRET;
}

function encode(value: object): string {
  return Buffer.from(JSON.stringify(value)).toString("base64url");
}

function sign(value: string, secret: string): Buffer {
  return createHmac("sha256", secret).update(value).digest();
}

export function createAccessToken(userId: string, sessionId: string, expiresAt: Date): string {
  const secret = getSecret();
  const issuedAt = Math.floor(Date.now() / 1000);
  const expires = Math.floor(expiresAt.getTime() / 1000);
  const unsignedToken = `${encode(tokenHeader)}.${encode({
    sub: userId,
    sid: sessionId,
    iat: issuedAt,
    exp: expires,
  })}`;

  return `${unsignedToken}.${sign(unsignedToken, secret).toString("base64url")}`;
}

export function verifyAccessToken(token: string) {
  const secret = getSecret();
  const parts = token.split(".");
  if (parts.length !== 3) {
    return null;
  }

  const [encodedHeader, encodedClaims, encodedSignature] = parts;
  if (!encodedHeader || !encodedClaims || !encodedSignature) {
    return null;
  }

  try {
    const header: unknown = JSON.parse(Buffer.from(encodedHeader, "base64url").toString("utf8"));
    if (
      typeof header !== "object" ||
      header === null ||
      !("alg" in header) ||
      header.alg !== tokenHeader.alg
    ) {
      return null;
    }

    const unsignedToken = `${encodedHeader}.${encodedClaims}`;
    const expectedSignature = sign(unsignedToken, secret);
    const actualSignature = Buffer.from(encodedSignature, "base64url");
    if (
      actualSignature.length !== expectedSignature.length ||
      !timingSafeEqual(actualSignature, expectedSignature)
    ) {
      return null;
    }

    const parsedClaims = claimsSchema.safeParse(
      JSON.parse(Buffer.from(encodedClaims, "base64url").toString("utf8")),
    );
    if (!parsedClaims.success || parsedClaims.data.exp <= Math.floor(Date.now() / 1000)) {
      return null;
    }

    return parsedClaims.data;
  } catch {
    return null;
  }
}

export function hashAccessToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}
