import { app } from "./app.js";
import { env } from "./config/env.js";
import { prisma } from "./config/prisma.js";
import { logger } from "./shared/logger.js";

const server = app.listen(env.PORT, () => {
  logger.info("Servidor HTTP iniciado", {
    port: env.PORT,
    environment: env.NODE_ENV,
    databaseConfigured: prisma !== null,
  });

  if (!prisma) {
    logger.warn("DATABASE_URL no esta configurada; la comprobacion de salud sera degradada");
  }
});

function shutdown(signal: string): void {
  logger.info("Apagado del servidor solicitado", { signal });
  server.close((error) => {
    if (error) {
      logger.error("Error al cerrar el servidor HTTP", { error: error.message });
      process.exitCode = 1;
    }

    if (prisma) {
      void prisma.$disconnect().catch((disconnectError: unknown) => {
        logger.error("Error al cerrar la conexion de Prisma", {
          error: disconnectError instanceof Error ? disconnectError.message : "Error desconocido",
        });
        process.exitCode = 1;
      });
    }
  });
}

process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));
