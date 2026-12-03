import { Router } from "express";
import { rateLimit } from "express-rate-limit";
import {
  currentUserController,
  loginController,
  logoutController,
} from "./auth.controller.js";
import { requireAuthentication } from "./auth.middleware.js";

export const authRoutes = Router();

const loginRateLimit = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 8,
  standardHeaders: true,
  legacyHeaders: false,
  handler: (_req, res) => {
    res.status(429).json({
      error: {
        code: "LOGIN_RATE_LIMITED",
        message: "Demasiados intentos. Espera unos minutos antes de volver a intentar.",
      },
    });
  },
});

authRoutes.post("/login", loginRateLimit, loginController);
authRoutes.get("/me", requireAuthentication, currentUserController);
authRoutes.post("/logout", requireAuthentication, logoutController);
