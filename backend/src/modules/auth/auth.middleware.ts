import type { RequestHandler } from "express";
import { z } from "zod";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { verifyAccessToken, hashAccessToken } from "./token.service.js";

export const requireAuthentication: RequestHandler = async (req, res, next) => {
  const authorization = req.get("authorization");
  const token = authorization?.match(/^Bearer\s+(\S+)$/i)?.[1];
  if (!token) {
    throw new HttpError(401, "UNAUTHENTICATED", "Inicia sesion para continuar");
  }

  const claims = verifyAccessToken(token);
  if (!claims) {
    throw new HttpError(401, "UNAUTHENTICATED", "La sesion no es valida o ha expirado");
  }

  const session = await getDatabase().authSession.findFirst({
    where: {
      id: claims.sid,
      userId: claims.sub,
      tokenHash: hashAccessToken(token),
      revokedAt: null,
      expiresAt: { gt: new Date() },
      user: { isActive: true },
    },
    select: { id: true, userId: true },
  });

  if (!session) {
    throw new HttpError(401, "UNAUTHENTICATED", "La sesion no es valida o ha expirado");
  }

  res.locals.authContext = { userId: session.userId, sessionId: session.id };
  next();
};

export const requireTenantMembership: RequestHandler = async (req, res, next) => {
  const authContext = res.locals.authContext;
  if (!authContext) {
    throw new HttpError(401, "UNAUTHENTICATED", "Inicia sesion para continuar");
  }

  const tenantId = req.get("X-Tenant-Id");
  const parsedTenantId = tenantId ? z.uuid().safeParse(tenantId) : null;
  if (!parsedTenantId?.success) {
    throw new HttpError(400, "TENANT_REQUIRED", "Selecciona un espacio de trabajo valido");
  }

  const membership = await getDatabase().tenantMembership.findUnique({
    where: {
      tenantId_userId: {
        tenantId: parsedTenantId.data,
        userId: authContext.userId,
      },
    },
    select: {
      tenantId: true,
      role: true,
      tenant: { select: { isActive: true } },
    },
  });

  if (!membership || !membership.tenant.isActive) {
    throw new HttpError(403, "TENANT_FORBIDDEN", "No tienes acceso a este espacio");
  }

  res.locals.tenantContext = {
    ...authContext,
    tenantId: membership.tenantId,
    role: membership.role,
  };
  next();
};

export const requireTenantWriteAccess: RequestHandler = (_req, res, next) => {
  const tenantContext = res.locals.tenantContext;
  if (!tenantContext || tenantContext.role === "VIEWER") {
    throw new HttpError(403, "FORBIDDEN", "No tienes permisos para modificar este espacio de trabajo");
  }

  next();
};

export const requireCompanyWriteAccess = requireTenantWriteAccess;
