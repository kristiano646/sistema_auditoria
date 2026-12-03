import { Router } from "express";
import {
  archiveCompanyController,
  createCompanyController,
  listCompaniesController,
  updateCompanyController,
} from "./companies.controller.js";
import {
  requireAuthentication,
  requireCompanyWriteAccess,
  requireTenantMembership,
} from "../auth/auth.middleware.js";

export const companyRoutes = Router();

companyRoutes.use(requireAuthentication, requireTenantMembership);
companyRoutes.get("/", listCompaniesController);
companyRoutes.post("/", requireCompanyWriteAccess, createCompanyController);
companyRoutes.patch("/:id", requireCompanyWriteAccess, updateCompanyController);
companyRoutes.delete("/:id", requireCompanyWriteAccess, archiveCompanyController);
