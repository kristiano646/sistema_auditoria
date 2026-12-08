import { z } from "zod";

const optionalDate = z.iso.datetime().nullish();
const optionalNotes = z
  .string()
  .trim()
  .max(2000)
  .nullish()
  .transform((value) => value || null);

const auditFields = {
  name: z.string().trim().min(2).max(160),
  companyId: z.uuid(),
  standardId: z.uuid(),
  scheduledAt: optionalDate,
};

export const createAuditSchema = z.object(auditFields);
export const updateAuditSchema = z
  .object({
    name: auditFields.name,
    scheduledAt: auditFields.scheduledAt,
    status: z.enum(["DRAFT", "IN_PROGRESS", "COMPLETED"]),
  })
  .partial()
  .refine((value) => Object.keys(value).length > 0);

export const auditIdSchema = z.uuid();

export const createAuditItemSchema = z.object({
  prompt: z.string().trim().min(3).max(1000),
});

export const updateAuditItemSchema = z
  .object({
    prompt: z.string().trim().min(3).max(1000),
    selectedClauseId: z.uuid().nullable(),
    status: z.enum(["PENDING", "COMPLIANT", "NON_COMPLIANT", "NOT_APPLICABLE"]),
    notes: optionalNotes,
  })
  .partial()
  .refine((value) => Object.keys(value).length > 0);

export const auditItemIdSchema = z.uuid();

export type CreateAuditInput = z.output<typeof createAuditSchema>;
export type UpdateAuditInput = z.output<typeof updateAuditSchema>;
export type CreateAuditItemInput = z.output<typeof createAuditItemSchema>;
export type UpdateAuditItemInput = z.output<typeof updateAuditItemSchema>;
