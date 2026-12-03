import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../src/generated/prisma/client.js";
import { env } from "../src/config/env.js";
import { hashPassword } from "../src/modules/auth/password.service.js";

if (
  !env.DATABASE_URL ||
  !env.BOOTSTRAP_TENANT_NAME ||
  !env.BOOTSTRAP_TENANT_SLUG ||
  !env.BOOTSTRAP_ADMIN_NAME ||
  !env.BOOTSTRAP_ADMIN_EMAIL ||
  !env.BOOTSTRAP_ADMIN_PASSWORD
) {
  console.error(
    JSON.stringify({
      level: "error",
      message: "Faltan variables para crear el tenant y el administrador iniciales",
    }),
  );
  process.exitCode = 1;
} else {
  const database = new PrismaClient({
    adapter: new PrismaPg({ connectionString: env.DATABASE_URL }),
  });

  try {
    const email = env.BOOTSTRAP_ADMIN_EMAIL.toLowerCase();
    const passwordHash = await hashPassword(env.BOOTSTRAP_ADMIN_PASSWORD);

    await database.$transaction(async (transaction) => {
      const tenant = await transaction.tenant.upsert({
        where: { slug: env.BOOTSTRAP_TENANT_SLUG },
        create: {
          name: env.BOOTSTRAP_TENANT_NAME,
          slug: env.BOOTSTRAP_TENANT_SLUG,
        },
        update: { name: env.BOOTSTRAP_TENANT_NAME },
      });

      const user = await transaction.user.upsert({
        where: { email },
        create: {
          name: env.BOOTSTRAP_ADMIN_NAME,
          email,
          passwordHash,
        },
        update: { name: env.BOOTSTRAP_ADMIN_NAME },
      });

      await transaction.tenantMembership.upsert({
        where: {
          tenantId_userId: { tenantId: tenant.id, userId: user.id },
        },
        create: { tenantId: tenant.id, userId: user.id, role: "ADMIN" },
        update: { role: "ADMIN" },
      });
    });

    console.info(
      JSON.stringify({
        level: "info",
        message: "Tenant y administrador iniciales verificados",
        tenantSlug: env.BOOTSTRAP_TENANT_SLUG,
        adminEmail: email,
      }),
    );
  } catch (error) {
    console.error(
      JSON.stringify({
        level: "error",
        message: "No se pudo completar el bootstrap de la cuenta inicial",
        error: error instanceof Error ? error.name : "UnknownError",
      }),
    );
    process.exitCode = 1;
  } finally {
    await database.$disconnect();
  }
}
