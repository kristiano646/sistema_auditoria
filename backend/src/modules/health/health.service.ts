import { prisma } from "../../config/prisma.js";
import { logger } from "../../shared/logger.js";

export async function getHealth() {
  if (!prisma) {
    return { status: "degraded" as const, database: "disconnected" as const };
  }

  try {
    await prisma.$queryRaw`SELECT 1`;
    return { status: "ok" as const, database: "connected" as const };
  } catch (error) {
    logger.warn("La comprobacion de PostgreSQL fallo", {
      error: error instanceof Error ? error.message : "Error desconocido",
    });
    return { status: "degraded" as const, database: "disconnected" as const };
  }
}
