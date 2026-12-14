import { Router } from "express";
import {
  archiveAuditController,
  addAuditProcessController,
  createAuditController,
  createAuditFindingController,
  createAuditItemController,
  createAuditQuestionTemplateController,
  deleteAuditQuestionTemplateController,
  deleteAuditFindingController,
  deleteAuditItemController,
  getAuditController,
  getAuditItemSuggestionsController,
  listAuditsController,
  listAuditQuestionTemplatesController,
  updateAuditController,
  updateAuditFindingController,
  updateAuditItemController,
  updateAuditQuestionTemplateController,
} from "./audits.controller.js";
import {
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
} from "../auth/auth.middleware.js";

export const auditRoutes = Router();

auditRoutes.use(requireAuthentication, requireTenantMembership);
auditRoutes.get("/", listAuditsController);
auditRoutes.get("/question-templates", listAuditQuestionTemplatesController);
auditRoutes.post(
  "/question-templates",
  requireTenantWriteAccess,
  createAuditQuestionTemplateController,
);
auditRoutes.patch(
  "/question-templates/:templateId",
  requireTenantWriteAccess,
  updateAuditQuestionTemplateController,
);
auditRoutes.delete(
  "/question-templates/:templateId",
  requireTenantWriteAccess,
  deleteAuditQuestionTemplateController,
);
auditRoutes.get("/:id", getAuditController);
auditRoutes.get(
  "/:id/items/:itemId/suggestions",
  getAuditItemSuggestionsController,
);
auditRoutes.post("/", requireTenantWriteAccess, createAuditController);
auditRoutes.post(
  "/:id/processes",
  requireTenantWriteAccess,
  addAuditProcessController,
);
auditRoutes.patch("/:id", requireTenantWriteAccess, updateAuditController);
auditRoutes.delete("/:id", requireTenantWriteAccess, archiveAuditController);
auditRoutes.post(
  "/:id/items",
  requireTenantWriteAccess,
  createAuditItemController,
);
auditRoutes.post(
  "/:id/findings",
  requireTenantWriteAccess,
  createAuditFindingController,
);
auditRoutes.patch(
  "/:id/findings/:findingId",
  requireTenantWriteAccess,
  updateAuditFindingController,
);
auditRoutes.delete(
  "/:id/findings/:findingId",
  requireTenantWriteAccess,
  deleteAuditFindingController,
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
