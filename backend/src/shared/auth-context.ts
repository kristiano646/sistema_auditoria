export type TenantRole = "ADMIN" | "MEMBER" | "VIEWER";

export interface AuthContext {
  userId: string;
  sessionId: string;
}

export interface TenantContext extends AuthContext {
  tenantId: string;
  role: TenantRole;
}

declare global {
  namespace Express {
    interface Locals {
      authContext?: AuthContext;
      tenantContext?: TenantContext;
    }
  }
}

export function getTenantContext(locals: Express.Locals): TenantContext {
  if (!locals.tenantContext) {
    throw new Error("Tenant context middleware was not applied");
  }

  return locals.tenantContext;
}
