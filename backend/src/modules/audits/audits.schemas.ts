import { z } from "zod";

// ---------------------------------------------------------------------------
// Helpers reutilizables
// ---------------------------------------------------------------------------

const optionalDate = z.iso.datetime().nullish();

const optionalNotes = z
  .string()
  .trim()
  .max(2000)
  .nullish()
  .transform((value) => value || null);

const optionalText = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .nullish()
    .transform((value) => value || null);

// ---------------------------------------------------------------------------
// Auditoría
// ---------------------------------------------------------------------------

const auditFields = {
  name: z.string().trim().min(2).max(160),
  companyId: z.uuid(),
  standardId: z.uuid(),
  scheduledAt: optionalDate,
};

export const createAuditSchema = z.object({
  ...auditFields,
  processIds: z.array(z.uuid()).max(100).default([]),
  auditorCompanyName: optionalText(160),
});
export type CreateAuditInput = z.output<typeof createAuditSchema>;

export const updateAuditSchema = z
  .object({
    name: auditFields.name,
    scheduledAt: auditFields.scheduledAt,
    status: z.enum(["DRAFT", "IN_PROGRESS", "IN_REVIEW", "COMPLETED"]),
    auditorCompanyName: optionalText(160),
  })
  .partial()
  .refine((value) => Object.keys(value).length > 0, {
    message: "Debes enviar al menos un campo para actualizar",
  });
export type UpdateAuditInput = z.output<typeof updateAuditSchema>;

export const auditIdSchema = z.uuid();

// ---------------------------------------------------------------------------
// Ítems de auditoría
// ---------------------------------------------------------------------------

export const createAuditItemSchema = z.object({
  prompt: z.string().trim().min(3).max(1000),
  processId: z.uuid().nullish(),
  department: optionalText(120),
  response: optionalText(6000),
  notes: optionalNotes,
});
export type CreateAuditItemInput = z.output<typeof createAuditItemSchema>;

export const updateAuditItemSchema = z
  .object({
    prompt: z.string().trim().min(3).max(1000),
    selectedClauseId: z.uuid().nullable(),
    status: z.enum([
      "PENDING",
      "COMPLIANT",
      "NON_COMPLIANT",
      "OBSERVATION",
      "IMPROVEMENT_OPPORTUNITY",
      "NOT_APPLICABLE",
    ]),
    response: optionalText(6000),
    notes: optionalNotes,
    processId: z.uuid().nullable(),
    department: optionalText(120),
  })
  .partial()
  .refine((value) => Object.keys(value).length > 0, {
    message: "Debes enviar al menos un campo para actualizar",
  });
export type UpdateAuditItemInput = z.output<typeof updateAuditItemSchema>;

export const auditItemIdSchema = z.uuid();

// ---------------------------------------------------------------------------
// Hallazgos
// ---------------------------------------------------------------------------

const findingFields = {
  // Opción B: itemId es opcional para permitir hallazgos generales
  itemId: z.uuid().nullish(),
  type: z.enum(["NC", "CON", "OBS", "OM"]),
  title: z.string().trim().min(2).max(200),
  description: z.string().trim().min(5).max(6000),
  requirement: z
    .string()
    .trim()
    .max(6000)
    .nullish()
    .transform((value) => value || null),
  evidence: z.string().trim().min(5).max(6000),
  actionPlan: z
    .string()
    .trim()
    .max(6000)
    .nullish()
    .transform((value) => value || null),
};

export const createAuditFindingSchema = z.object(findingFields);
export type CreateAuditFindingInput = z.output<typeof createAuditFindingSchema>;

export const updateAuditFindingSchema = z
  .object(findingFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0, {
    message: "Debes enviar al menos un campo para actualizar",
  });
export type UpdateAuditFindingInput = z.output<typeof updateAuditFindingSchema>;

export const auditFindingIdSchema = z.uuid();

// ---------------------------------------------------------------------------
// Plantillas de preguntas (pre-auditoría)
// ---------------------------------------------------------------------------

export const auditQuestionTemplateListSchema = z.object({
  companyId: z.uuid(),
  standardId: z.uuid(),
});

export const createAuditQuestionTemplateSchema = z.object({
  companyId: z.uuid(),
  standardId: z.uuid(),
  processId: z.uuid(),
  clauseId: z.uuid(),
  prompt: z.string().trim().min(3).max(1000),
});
export type CreateAuditQuestionTemplateInput = z.output<
  typeof createAuditQuestionTemplateSchema
>;

export const updateAuditQuestionTemplateSchema = z
  .object({
    clauseId: z.uuid(),
    prompt: z.string().trim().min(3).max(1000),
  })
  .partial()
  .refine((value) => Object.keys(value).length > 0, {
    message: "Debes enviar al menos un campo para actualizar",
  });
export type UpdateAuditQuestionTemplateInput = z.output<
  typeof updateAuditQuestionTemplateSchema
>;

export const auditQuestionTemplateIdSchema = z.uuid();

// ---------------------------------------------------------------------------
// Procesos de auditoría
// ---------------------------------------------------------------------------

export const addAuditProcessSchema = z.object({ processId: z.uuid() });
export type AddAuditProcessInput = z.output<typeof addAuditProcessSchema>;

// ---------------------------------------------------------------------------
// Params combinados (para rutas anidadas)
// ---------------------------------------------------------------------------

export const auditItemParamsSchema = z.object({
  auditId: z.uuid(),
  itemId: z.uuid(),
});

export const auditFindingParamsSchema = z.object({
  auditId: z.uuid(),
  findingId: z.uuid(),
});

export const auditItemSuggestionsParamsSchema = z.object({
  auditId: z.uuid(),
  itemId: z.uuid(),
});

export const archiveAuditParamsSchema = z.object({
  id: z.uuid(),
});