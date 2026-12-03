import assert from "node:assert/strict";
import { randomBytes, randomUUID } from "node:crypto";
import test from "node:test";
import { hashPassword, verifyPassword } from "../src/modules/auth/password.service.js";

process.env.AUTH_JWT_SECRET = randomBytes(48).toString("base64url");
const { createAccessToken, verifyAccessToken } =
  await import("../src/modules/auth/token.service.js");

test("password hashes verify without storing plaintext", async () => {
  const password = "Local-Test-Password-Only";
  const encodedHash = await hashPassword(password);

  assert.notEqual(encodedHash, password);
  assert.equal(await verifyPassword(password, encodedHash), true);
  assert.equal(await verifyPassword("different-password", encodedHash), false);
});

test("access tokens reject modified signatures and expired sessions", () => {
  const userId = randomUUID();
  const sessionId = randomUUID();
  const validToken = createAccessToken(
    userId,
    sessionId,
    new Date(Date.now() + 60_000),
  );
  const [header, payload, signature] = validToken.split(".");

  const claims = verifyAccessToken(validToken);
  assert.equal(claims?.sub, userId);
  assert.equal(claims?.sid, sessionId);
  assert.ok((claims?.exp ?? 0) > Math.floor(Date.now() / 1000));
  assert.equal(
    verifyAccessToken(`${header}.${payload}.${signature}tampered`),
    null,
  );
  assert.equal(
    verifyAccessToken(
      createAccessToken(userId, sessionId, new Date(Date.now() - 1_000)),
    ),
    null,
  );
});
