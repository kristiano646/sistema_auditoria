import type { RequestHandler } from "express";
import { getTenantContext } from "../../shared/auth-context.js";
import { HttpError } from "../../shared/http-error.js";
import {
  archiveAudit,
  createAudit,
  createAuditItem,
  deleteAuditItem,
  getAudit,
  getAuditItemSuggestions,
  listAudits,
  updateAudit,
  updateAuditItem,
} from "./audits.service.js";
import {
  auditIdSchema,
  auditItemIdSchema,
  createAuditItemSchema,
  createAuditSchema,
  updateAuditItemSchema,
  updateAuditSchema,
} from "./audits.schemas.js";

export const listAuditsController: RequestHandler = async (_req, res) => {
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({ audits: await listAudits(tenantId) });
};

export const getAuditController: RequestHandler = async (req, res) => {
  const id = auditIdSchema.safeParse(req.params.id);
  if (!id.success) {
    throw new HttpError(400, "INVALID_AUDIT_ID", "El identificador de auditoría no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({ audit: await getAudit(tenantId, id.data) });
};

export const createAuditController: RequestHandler = async (req, res) => {
  const input = createAuditSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_AUDIT", "Revisa los datos de la auditoría");
  }

  const { tenantId } = getTenantContext(res.locals);
  const audit = await createAudit(tenantId, input.data);
  res.status(201).json({ audit });
};

export const updateAuditController: RequestHandler = async (req, res) => {
  const id = auditIdSchema.safeParse(req.params.id);
  const input = updateAuditSchema.safeParse(req.body);
  if (!id.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT", "Revisa los datos de la auditoría");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({ audit: await updateAudit(tenantId, id.data, input.data) });
};

export const archiveAuditController: RequestHandler = async (req, res) => {
  const id = auditIdSchema.safeParse(req.params.id);
  if (!id.success) {
    throw new HttpError(400, "INVALID_AUDIT_ID", "El identificador de auditoría no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  await archiveAudit(tenantId, id.data);
  res.status(204).end();
};

export const createAuditItemController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const input = createAuditItemSchema.safeParse(req.body);
  if (!auditId.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT_ITEM", "Revisa el punto de verificación");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(201).json({
    ...(await createAuditItem(tenantId, auditId.data, input.data)),
  });
};

export const getAuditItemSuggestionsController: RequestHandler = async (
  req,
  res,
) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const itemId = auditItemIdSchema.safeParse(req.params.itemId);
  if (!auditId.success || !itemId.success) {
    throw new HttpError(400, "INVALID_AUDIT_ITEM", "El identificador no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    suggestions: await getAuditItemSuggestions(
      tenantId,
      auditId.data,
      itemId.data,
    ),
  });
};

export const updateAuditItemController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const itemId = auditItemIdSchema.safeParse(req.params.itemId);
  const input = updateAuditItemSchema.safeParse(req.body);
  if (!auditId.success || !itemId.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT_ITEM", "Revisa el punto de verificación");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    ...(await updateAuditItem(
      tenantId,
      auditId.data,
      itemId.data,
      input.data,
    )),
  });
};

export const deleteAuditItemController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const itemId = auditItemIdSchema.safeParse(req.params.itemId);
  if (!auditId.success || !itemId.success) {
    throw new HttpError(400, "INVALID_AUDIT_ITEM", "El identificador no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  await deleteAuditItem(tenantId, auditId.data, itemId.data);
  res.status(204).end();
};
