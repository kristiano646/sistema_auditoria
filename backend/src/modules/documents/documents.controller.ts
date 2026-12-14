import type { RequestHandler } from "express";
import { getTenantContext } from "../../shared/auth-context.js";
import { HttpError } from "../../shared/http-error.js";
import { buildAttachmentDisposition } from "../standards/file-storage.service.js";
import {
  companyDocumentIdSchema,
  createCompanyDocumentSchema,
  reorderCompanyDocumentsSchema,
  updateCompanyDocumentSchema,
} from "./documents.schemas.js";
import {
  deleteCompanyDocument,
  listCompanyDocuments,
  readCompanyDocument,
  reorderCompanyDocuments,
  updateCompanyDocument,
  uploadCompanyDocument,
} from "./documents.service.js";

function parseDocumentId(value: unknown): string {
  const parsed =
    typeof value === "string" ? companyDocumentIdSchema.safeParse(value) : null;
  if (!parsed?.success) {
    throw new HttpError(400, "INVALID_DOCUMENT_ID", "El identificador no es válido");
  }
  return parsed.data;
}

export const listCompanyDocumentsController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    documents: await listCompanyDocuments(tenantId, companyId),
  });
};

export const uploadCompanyDocumentController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const input = createCompanyDocumentSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(
      400,
      "INVALID_DOCUMENT",
      "Revisa el nombre, la categoría y el orden del documento",
    );
  }
  if (!req.file) {
    throw new HttpError(400, "DOCUMENT_REQUIRED", "Selecciona un archivo");
  }

  const { tenantId } = getTenantContext(res.locals);
  const document = await uploadCompanyDocument(
    tenantId,
    companyId,
    input.data,
    req.file,
  );
  res.status(201).json({ document });
};

export const updateCompanyDocumentController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const documentId = parseDocumentId(req.params.documentId);
  const input = updateCompanyDocumentSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_DOCUMENT", "Revisa los datos del documento");
  }

  const { tenantId } = getTenantContext(res.locals);
  const document = await updateCompanyDocument(
    tenantId,
    companyId,
    documentId,
    input.data,
  );
  res.status(200).json({ document });
};

export const reorderCompanyDocumentsController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const input = reorderCompanyDocumentsSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(
      400,
      "INVALID_DOCUMENT_ORDER",
      "La lista de documentos no es válida",
    );
  }

  const { tenantId } = getTenantContext(res.locals);
  await reorderCompanyDocuments(tenantId, companyId, input.data.documentIds);
  res.status(204).end();
};

export const readCompanyDocumentController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const documentId = parseDocumentId(req.params.documentId);
  const { tenantId } = getTenantContext(res.locals);
  const file = await readCompanyDocument(tenantId, companyId, documentId);
  res
    .status(200)
    .set({
      "Content-Type": file.contentType,
      "Content-Disposition": buildAttachmentDisposition(file.fileName),
      "Cache-Control": "private, no-store",
    })
    .send(file.content);
};

export const deleteCompanyDocumentController: RequestHandler = async (
  req,
  res,
) => {
  const companyId = parseDocumentId(req.params.companyId);
  const documentId = parseDocumentId(req.params.documentId);
  const { tenantId } = getTenantContext(res.locals);
  await deleteCompanyDocument(tenantId, companyId, documentId);
  res.status(204).end();
};
