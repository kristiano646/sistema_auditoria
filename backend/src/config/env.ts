import "dotenv/config";
import { z } from "zod";

const envSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  CORS_ORIGIN: z
    .string()
    .default("http://localhost:3000,http://localhost:5173,http://localhost:8080"),
  DATABASE_URL: z
    .string()
    .default("")
    .refine(
      (value) => value === "" || value.startsWith("postgresql://") || value.startsWith("postgres://"),
      "DATABASE_URL debe ser una URL PostgreSQL",
    ),
  AUTH_JWT_SECRET: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(32).optional(),
  ),
  AUTH_TOKEN_TTL_MINUTES: z.coerce.number().int().min(5).max(1440).default(480),
  BOOTSTRAP_TENANT_NAME: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(2).max(160).optional(),
  ),
  BOOTSTRAP_TENANT_SLUG: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/).optional(),
  ),
  BOOTSTRAP_ADMIN_NAME: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(2).max(160).optional(),
  ),
  BOOTSTRAP_ADMIN_EMAIL: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().email().optional(),
  ),
  BOOTSTRAP_ADMIN_PASSWORD: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(12).max(128).optional(),
  ),
});

const parsedEnv = envSchema.safeParse(process.env);

if (!parsedEnv.success) {
  console.error(
    JSON.stringify({
      level: "fatal",
      message: "Configuracion de entorno invalida",
      issues: parsedEnv.error.issues.map(({ path, message }) => ({
        variable: path.join("."),
        message,
      })),
    }),
  );
  process.exit(1);
}

export const env = {
  ...parsedEnv.data,
  corsOrigins: parsedEnv.data.CORS_ORIGIN.split(",")
    .map((origin) => origin.trim())
    .filter(Boolean),
} as const;
