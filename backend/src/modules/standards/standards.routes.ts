import { Router } from "express";
import {
  archiveStandardController,
  createManualStandardClauseController,
  createStandardController,
  getStandardClauseController,
  listAllStandardClausesController,
  listStandardsController,
  listStandardClausesController,
  readStandardPdfController,
  updateStandardClauseSelectionController,
  updateStandardController,
  uploadStandardPdfController,
} from "./standards.controller.js";
import {
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
} from "../auth/auth.middleware.js";
import { receiveStandardPdf } from "./pdf-upload.middleware.js";

export const isoStandardRoutes = Router();

isoStandardRoutes.use(requireAuthentication, requireTenantMembership);
isoStandardRoutes.get("/", listStandardsController);
isoStandardRoutes.get("/:id/clauses/review", listAllStandardClausesController);
isoStandardRoutes.put(
  "/:id/clauses/selection",
  requireTenantWriteAccess,
  updateStandardClauseSelectionController,
);
isoStandardRoutes.post(
  "/:id/clauses",
  requireTenantWriteAccess,
  createManualStandardClauseController,
);
isoStandardRoutes.get("/:id/clauses", listStandardClausesController);
isoStandardRoutes.get("/:id/clauses/:clauseId", getStandardClauseController);
isoStandardRoutes.get("/:id/pdf", readStandardPdfController);
isoStandardRoutes.post("/", requireTenantWriteAccess, createStandardController);
isoStandardRoutes.post(
  "/:id/pdf",
  requireTenantWriteAccess,
  receiveStandardPdf,
  uploadStandardPdfController,
);
isoStandardRoutes.patch("/:id", requireTenantWriteAccess, updateStandardController);
isoStandardRoutes.delete("/:id", requireTenantWriteAccess, archiveStandardController);
