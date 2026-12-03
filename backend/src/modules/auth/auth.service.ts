import { randomUUID } from "node:crypto";
import { z } from "zod";
import { env } from "../../config/env.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { verifyPassword } from "./password.service.js";
import { createAccessToken, hashAccessToken } from "./token.service.js";

const loginSchema = z.object({
  email: z.string().trim().email().max(254).transform((email) => email.toLowerCase()),
  password: z.string().min(1).max(128),
});

export async function login(input: unknown) {
  const parsedInput = loginSchema.safeParse(input);
  if (!parsedInput.success) {
    throw new HttpError(400, "INVALID_LOGIN", "Ingresa un correo y una contrasena validos");
  }

  const database = getDatabase();
  const user = await database.user.findUnique({
    where: { email: parsedInput.data.email },
    include: {
      memberships: {
        where: { tenant: { isActive: true } },
        include: { tenant: { select: { id: true, name: true, isActive: true } } },
        orderBy: { createdAt: "asc" },
      },
    },
  });

  if (
    !user ||
    !user.isActive ||
    !(await verifyPassword(parsedInput.data.password, user.passwordHash))
  ) {
    throw new HttpError(401, "INVALID_CREDENTIALS", "Correo o contrasena incorrectos");
  }

  if (user.memberships.length === 0) {
    throw new HttpError(403, "NO_TENANT_ACCESS", "Tu cuenta no tiene espacios habilitados");
  }

  const sessionId = randomUUID();
  const expiresAt = new Date(Date.now() + env.AUTH_TOKEN_TTL_MINUTES * 60_000);
  const accessToken = createAccessToken(user.id, sessionId, expiresAt);

  await database.authSession.create({
    data: {
      id: sessionId,
      userId: user.id,
      tokenHash: hashAccessToken(accessToken),
      expiresAt,
    },
  });

  return {
    accessToken,
    tokenType: "Bearer",
    expiresAt: expiresAt.toISOString(),
    user: { id: user.id, name: user.name, email: user.email },
    tenants: user.memberships.map(({ tenant, role }) => ({
      id: tenant.id,
      name: tenant.name,
      role,
    })),
  };
}

export async function logout(sessionId: string): Promise<void> {
  await getDatabase().authSession.updateMany({
    where: { id: sessionId, revokedAt: null },
    data: { revokedAt: new Date() },
  });
}
