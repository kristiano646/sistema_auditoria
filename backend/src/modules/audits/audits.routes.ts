import { Router } from "express";
import {
  archiveAuditController,
  createAuditController,
  createAuditItemController,
  deleteAuditItemController,
  getAuditController,
  getAuditItemSuggestionsController,
  listAuditsController,
  updateAuditController,
  updateAuditItemController,
} from "./audits.controller.js";
import {
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
} from "../auth/auth.middleware.js";

export const auditRoutes = Router();

auditRoutes.use(requireAuthentication, requireTenantMembership);
auditRoutes.get("/", listAuditsController);
auditRoutes.get("/:id", getAuditController);
auditRoutes.get(
  "/:id/items/:itemId/suggestions",
  getAuditItemSuggestionsController,
);
auditRoutes.post("/", requireTenantWriteAccess, createAuditController);
auditRoutes.patch("/:id", requireTenantWriteAccess, updateAuditController);
auditRoutes.delete("/:id", requireTenantWriteAccess, archiveAuditController);
auditRoutes.post(
  "/:id/items",
  requireTenantWriteAccess,
  createAuditItemController,
);
auditRoutes.patch(
  "/:id/items/:itemId",
  requireTenantWriteAccess,
  updateAuditItemController,
);
auditRoutes.delete(
  "/:id/items/:itemId",
  requireTenantWriteAccess,
  deleteAuditItemController,
);
