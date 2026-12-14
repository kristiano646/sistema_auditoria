import { Router } from "express";
import { healthRoutes } from "../modules/health/health.routes.js";
import { metaRoutes } from "../modules/meta/meta.routes.js";
import { authRoutes } from "../modules/auth/auth.routes.js";
import { companyRoutes } from "../modules/companies/companies.routes.js";
import { isoStandardRoutes } from "../modules/standards/standards.routes.js";
import { auditRoutes } from "../modules/audits/audits.routes.js";
import { processRoutes } from "../modules/processes/processes.routes.js";
import { companyDocumentRoutes } from "../modules/documents/documents.routes.js";

export const apiRoutes = Router();

apiRoutes.use("/", metaRoutes);
apiRoutes.use("/health", healthRoutes);
apiRoutes.use("/auth", authRoutes);
apiRoutes.use(processRoutes);
apiRoutes.use("/companies", companyRoutes);
apiRoutes.use("/standards", isoStandardRoutes);
apiRoutes.use("/audits", auditRoutes);
apiRoutes.use(companyDocumentRoutes);
