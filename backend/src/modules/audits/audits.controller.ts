import type { RequestHandler } from "express";
import { getTenantContext } from "../../shared/auth-context.js";
import { HttpError } from "../../shared/http-error.js";
import {
  addAuditProcess,
  archiveAudit,
  createAudit,
  createAuditFinding,
  createAuditItem,
  createAuditQuestionTemplate,
  deleteAuditFinding,
  deleteAuditItem,
  deleteAuditQuestionTemplate,
  getAudit,
  getAuditItemSuggestions,
  listAudits,
  listAuditQuestionTemplates,
  updateAudit,
  updateAuditFinding,
  updateAuditItem,
  updateAuditQuestionTemplate,
} from "./audits.service.js";
import {
  addAuditProcessSchema,
  auditIdSchema,
  auditFindingIdSchema,
  auditItemIdSchema,
  auditQuestionTemplateIdSchema,
  auditQuestionTemplateListSchema,
  createAuditFindingSchema,
  createAuditItemSchema,
  createAuditQuestionTemplateSchema,
  createAuditSchema,
  updateAuditItemSchema,
  updateAuditFindingSchema,
  updateAuditQuestionTemplateSchema,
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

export const addAuditProcessController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const input = addAuditProcessSchema.safeParse(req.body);
  if (!auditId.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT_PROCESS", "Selecciona un proceso válido");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(201).json({
    audit: await addAuditProcess(tenantId, auditId.data, input.data),
  });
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

export const listAuditQuestionTemplatesController: RequestHandler = async (
  req,
  res,
) => {
  const query = auditQuestionTemplateListSchema.safeParse({
    companyId: req.query.companyId,
    standardId: req.query.standardId,
  });
  if (!query.success) {
    throw new HttpError(400, "INVALID_QUESTION_TEMPLATE_QUERY", "Selecciona empresa y norma");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    templates: await listAuditQuestionTemplates(
      tenantId,
      query.data.companyId,
      query.data.standardId,
    ),
  });
};

export const createAuditQuestionTemplateController: RequestHandler = async (
  req,
  res,
) => {
  const input = createAuditQuestionTemplateSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_QUESTION_TEMPLATE", "Revisa la pregunta preparada");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(201).json({
    template: await createAuditQuestionTemplate(tenantId, input.data),
  });
};

export const updateAuditQuestionTemplateController: RequestHandler = async (
  req,
  res,
) => {
  const id = auditQuestionTemplateIdSchema.safeParse(req.params.templateId);
  const input = updateAuditQuestionTemplateSchema.safeParse(req.body);
  if (!id.success || !input.success) {
    throw new HttpError(400, "INVALID_QUESTION_TEMPLATE", "Revisa la pregunta preparada");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    template: await updateAuditQuestionTemplate(tenantId, id.data, input.data),
  });
};

export const deleteAuditQuestionTemplateController: RequestHandler = async (
  req,
  res,
) => {
  const id = auditQuestionTemplateIdSchema.safeParse(req.params.templateId);
  if (!id.success) {
    throw new HttpError(400, "INVALID_QUESTION_TEMPLATE_ID", "El identificador no es válido");
  }
  const { tenantId } = getTenantContext(res.locals);
  await deleteAuditQuestionTemplate(tenantId, id.data);
  res.status(204).end();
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

export const createAuditFindingController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const input = createAuditFindingSchema.safeParse(req.body);
  if (!auditId.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT_FINDING", "Revisa los datos del hallazgo");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(201).json({
    finding: await createAuditFinding(tenantId, auditId.data, input.data),
  });
};

export const updateAuditFindingController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const findingId = auditFindingIdSchema.safeParse(req.params.findingId);
  const input = updateAuditFindingSchema.safeParse(req.body);
  if (!auditId.success || !findingId.success || !input.success) {
    throw new HttpError(400, "INVALID_AUDIT_FINDING", "Revisa los datos del hallazgo");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    finding: await updateAuditFinding(
      tenantId,
      auditId.data,
      findingId.data,
      input.data,
    ),
  });
};

export const deleteAuditFindingController: RequestHandler = async (req, res) => {
  const auditId = auditIdSchema.safeParse(req.params.id);
  const findingId = auditFindingIdSchema.safeParse(req.params.findingId);
  if (!auditId.success || !findingId.success) {
    throw new HttpError(400, "INVALID_AUDIT_FINDING", "El identificador no es válido");
  }
  const { tenantId } = getTenantContext(res.locals);
  await deleteAuditFinding(tenantId, auditId.data, findingId.data);
  res.status(204).end();
};
