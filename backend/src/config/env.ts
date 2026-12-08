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
  ISO_PDF_STORAGE: z.enum(["local", "s3"]).default("local"),
  ISO_PDF_LOCAL_DIRECTORY: z.string().min(1).default(".data/iso-pdfs"),
  S3_ENDPOINT: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().url().optional(),
  ),
  S3_REGION: z.string().min(1).default("us-east-1"),
  S3_BUCKET: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(1).optional(),
  ),
  S3_ACCESS_KEY_ID: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(1).optional(),
  ),
  S3_SECRET_ACCESS_KEY: z.preprocess(
    (value) => (value === "" ? undefined : value),
    z.string().min(1).optional(),
  ),
  S3_FORCE_PATH_STYLE: z.preprocess(
    (value) =>
      value === undefined || value === ""
        ? false
        : value === "true"
          ? true
          : value === "false"
            ? false
            : value,
    z.boolean().default(false),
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
}).superRefine((value, context) => {
  if (value.ISO_PDF_STORAGE === "s3") {
    for (const key of ["S3_BUCKET", "S3_ACCESS_KEY_ID", "S3_SECRET_ACCESS_KEY"] as const) {
      if (!value[key]) {
        context.addIssue({
          code: "custom",
          path: [key],
          message: `${key} es requerido cuando ISO_PDF_STORAGE=s3`,
        });
      }
    }
  }

  if (value.NODE_ENV === "production" && value.ISO_PDF_STORAGE !== "s3") {
    context.addIssue({
      code: "custom",
      path: ["ISO_PDF_STORAGE"],
      message: "En produccion ISO_PDF_STORAGE debe ser s3",
    });
  }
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
