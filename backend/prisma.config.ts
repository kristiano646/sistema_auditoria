import "dotenv/config";
import { defineConfig } from "prisma/config";
import { env } from "@types/node";

export default defineConfig({
  schema: "prisma/schema.prisma",
  migrations: {
    path: "prisma/migrations",
  },
  datasource: {
    url: process.env.DATABASE_URL ?? "",
  },
});
