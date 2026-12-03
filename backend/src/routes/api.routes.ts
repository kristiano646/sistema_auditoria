import { Router } from "express";
import { healthRoutes } from "../modules/health/health.routes.js";
import { metaRoutes } from "../modules/meta/meta.routes.js";
import { authRoutes } from "../modules/auth/auth.routes.js";
import { companyRoutes } from "../modules/companies/companies.routes.js";

export const apiRoutes = Router();

apiRoutes.use("/", metaRoutes);
apiRoutes.use("/health", healthRoutes);
apiRoutes.use("/auth", authRoutes);
apiRoutes.use("/companies", companyRoutes);
