import { Router } from "express";
import {
  archiveProcessController,
  createProcessController,
  listProcessesController,
  updateProcessController,
} from "./processes.controller.js";
import {
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
} from "../auth/auth.middleware.js";

export const processRoutes = Router();

const collectionPath = "/companies/:companyId/processes";
const processPath = `${collectionPath}/:processId`;

processRoutes.get(
  collectionPath,
  requireAuthentication,
  requireTenantMembership,
  listProcessesController,
);
processRoutes.post(
  collectionPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  createProcessController,
);
processRoutes.patch(
  processPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  updateProcessController,
);
processRoutes.delete(
  processPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  archiveProcessController,
);
