import type { RequestHandler } from "express";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { login, logout } from "./auth.service.js";

export const loginController: RequestHandler = async (req, res) => {
  res.status(200).json(await login(req.body));
};

export const logoutController: RequestHandler = async (_req, res) => {
  const sessionId = res.locals.authContext?.sessionId;
  if (!sessionId) {
    throw new HttpError(401, "UNAUTHENTICATED", "Inicia sesion para continuar");
  }

  await logout(sessionId);
  res.status(204).end();
};

export const currentUserController: RequestHandler = async (_req, res) => {
  const userId = res.locals.authContext?.userId;
  if (!userId) {
    throw new HttpError(401, "UNAUTHENTICATED", "Inicia sesion para continuar");
  }

  const user = await getDatabase().user.findUnique({
    where: { id: userId },
    select: { id: true, name: true, email: true },
  });
  if (!user) {
    throw new HttpError(401, "UNAUTHENTICATED", "La cuenta ya no esta disponible");
  }

  res.status(200).json({ user });
};
