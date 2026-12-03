import { prisma } from "../config/prisma.js";
import { HttpError } from "./http-error.js";

export function getDatabase() {
  if (!prisma) {
    throw new HttpError(503, "DATABASE_UNAVAILABLE", "La base de datos no esta configurada");
  }

  return prisma;
}
