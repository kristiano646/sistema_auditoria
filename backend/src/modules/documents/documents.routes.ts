import { Router } from "express";
import {
  deleteCompanyDocumentController,
  listCompanyDocumentsController,
  readCompanyDocumentController,
  reorderCompanyDocumentsController,
  updateCompanyDocumentController,
  uploadCompanyDocumentController,
} from "./documents.controller.js";
import {
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
} from "../auth/auth.middleware.js";
import { receiveCompanyDocument } from "./document-upload.middleware.js";

export const companyDocumentRoutes = Router();

const collectionPath = "/companies/:companyId/documents";
const documentPath = `${collectionPath}/:documentId`;

companyDocumentRoutes.get(
  collectionPath,
  requireAuthentication,
  requireTenantMembership,
  listCompanyDocumentsController,
);
companyDocumentRoutes.post(
  collectionPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  receiveCompanyDocument,
  uploadCompanyDocumentController,
);
companyDocumentRoutes.put(
  `${collectionPath}/order`,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  reorderCompanyDocumentsController,
);
companyDocumentRoutes.get(
  `${documentPath}/file`,
  requireAuthentication,
  requireTenantMembership,
  readCompanyDocumentController,
);
companyDocumentRoutes.patch(
  documentPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  updateCompanyDocumentController,
);
companyDocumentRoutes.delete(
  documentPath,
  requireAuthentication,
  requireTenantMembership,
  requireTenantWriteAccess,
  deleteCompanyDocumentController,
);
