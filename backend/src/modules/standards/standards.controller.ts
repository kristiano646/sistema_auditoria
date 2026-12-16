import type { RequestHandler } from "express";
import { getTenantContext } from "../../shared/auth-context.js";
import { HttpError } from "../../shared/http-error.js";
import {
  archiveStandard,
  createManualStandardClause,
  createStandard,
  getStandardClause,
  listAllStandardClauses,
  listStandardClauses,
  listStandards,
  readStandardPdf,
  updateStandardClauseSelection,
  updateStandard,
  uploadStandardPdf,
} from "./standards.service.js";
import {
  createStandardSchema,
  createIsoClauseSchema,
  isoClauseSelectionSchema,
  standardIdSchema,
  standardSearchSchema,
  updateStandardSchema,
} from "./standards.schemas.js";

export const listStandardsController: RequestHandler = async (req, res) => {
  const search = standardSearchSchema.safeParse(req.query.search);
  if (!search.success) {
    throw new HttpError(400, "INVALID_SEARCH", "El filtro de búsqueda no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({ standards: await listStandards(tenantId, search.data) });
};

export const createStandardController: RequestHandler = async (req, res) => {
  const input = createStandardSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_STANDARD", "Revisa los datos de la norma ISO");
  }

  const { tenantId } = getTenantContext(res.locals);
  const standard = await createStandard(tenantId, input.data);
  res.status(201).json({ standard });
};

export const updateStandardController: RequestHandler = async (req, res) => {
  const id = standardIdSchema.safeParse(req.params.id);
  const input = updateStandardSchema.safeParse(req.body);
  if (!id.success || !input.success) {
    throw new HttpError(400, "INVALID_STANDARD", "Revisa los datos de la norma ISO");
  }

  const { tenantId } = getTenantContext(res.locals);
  const standard = await updateStandard(tenantId, id.data, input.data);
  res.status(200).json({ standard });
};

export const archiveStandardController: RequestHandler = async (req, res) => {
  const id = standardIdSchema.safeParse(req.params.id);
  if (!id.success) {
    throw new HttpError(400, "INVALID_STANDARD_ID", "El identificador de norma no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  await archiveStandard(tenantId, id.data);
  res.status(204).end();
};

export const listStandardClausesController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  if (!standardId.success) {
    throw new HttpError(400, "INVALID_STANDARD_ID", "El identificador de norma no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    clauses: await listStandardClauses(tenantId, standardId.data),
  });
};

export const listAllStandardClausesController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  if (!standardId.success) {
    throw new HttpError(400, "INVALID_STANDARD_ID", "El identificador de norma no es válido");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    clauses: await listAllStandardClauses(tenantId, standardId.data),
  });
};

export const updateStandardClauseSelectionController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  const selection = isoClauseSelectionSchema.safeParse(req.body);
  if (!standardId.success || !selection.success) {
    throw new HttpError(400, "INVALID_CLAUSE_SELECTION", "Revisa los numerales seleccionados");
  }
  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    selection: await updateStandardClauseSelection(
      tenantId,
      standardId.data,
      selection.data.includedClauseIds,
    ),
  });
};

export const createManualStandardClauseController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  const input = createIsoClauseSchema.safeParse(req.body);
  if (!standardId.success || !input.success) {
    throw new HttpError(400, "INVALID_CLAUSE", "Revisa los datos del numeral");
  }
  const { tenantId } = getTenantContext(res.locals);
  const clause = await createManualStandardClause(
    tenantId,
    standardId.data,
    input.data,
  );
  res.status(201).json({ clause });
};

export const getStandardClauseController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  const clauseId = standardIdSchema.safeParse(req.params.clauseId);
  if (!standardId.success || !clauseId.success) {
    throw new HttpError(400, "INVALID_CLAUSE_ID", "El identificador de cláusula no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    clause: await getStandardClause(tenantId, standardId.data, clauseId.data),
  });
};

export const uploadStandardPdfController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  if (!standardId.success) {
    throw new HttpError(400, "INVALID_STANDARD_ID", "El identificador de norma no es válido");
  }
  if (!req.file) {
    throw new HttpError(400, "PDF_REQUIRED", "Selecciona un archivo PDF");
  }

  const { tenantId } = getTenantContext(res.locals);
  const document = await uploadStandardPdf(
    tenantId,
    standardId.data,
    req.file,
  );
  res.status(201).json({ document });
};

export const readStandardPdfController: RequestHandler = async (req, res) => {
  const standardId = standardIdSchema.safeParse(req.params.id);
  if (!standardId.success) {
    throw new HttpError(400, "INVALID_STANDARD_ID", "El identificador de norma no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  const pdf = await readStandardPdf(tenantId, standardId.data);
  res
    .status(200)
    .set({
      "Content-Type": "application/pdf",
      "Content-Disposition": `inline; filename="${pdf.fileName.replace(/["\\\r\n]/gu, "_")}"`,
      "Cache-Control": "private, no-store",
    })
    .send(pdf.content);
};
