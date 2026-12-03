import { Router } from "express";

export const metaRoutes = Router();

metaRoutes.get("/", (_req, res) => {
  res.json({
    name: "Auditoria Inteligente API",
    version: "1.0.0",
    status: "available",
  });
});
