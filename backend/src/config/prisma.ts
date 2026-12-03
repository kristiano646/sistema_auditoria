import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../generated/prisma/client.js";
import { env } from "./env.js";

export const prisma = env.DATABASE_URL
  ? new PrismaClient({
      adapter: new PrismaPg({ connectionString: env.DATABASE_URL }),
    })
  : null;
