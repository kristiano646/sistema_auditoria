import { z } from "zod";

const optionalText = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .nullish()
    .transform((value) => value || null);

const processFields = {
  code: z
    .string()
    .trim()
    .min(1)
    .max(60)
    .transform((value) => value.toUpperCase()),
  name: z.string().trim().min(2).max(160),
  classification: z.string().trim().min(2).max(100),
  department: optionalText(120),
  objective: optionalText(5000),
  responsible: optionalText(160),
  scope: optionalText(5000),
  inputs: optionalText(5000),
  outputs: optionalText(5000),
  activities: optionalText(10000),
  suppliers: optionalText(5000),
  customers: optionalText(5000),
  resources: optionalText(5000),
  indicators: optionalText(5000),
  risks: optionalText(5000),
  controls: optionalText(5000),
  observations: optionalText(5000),
  sortOrder: z.number().int().min(0).max(1_000_000),
  status: z.enum(["DRAFT", "ACTIVE", "INACTIVE"]),
};

export const createProcessSchema = z.object({
  ...processFields,
  sortOrder: processFields.sortOrder.optional(),
  status: processFields.status.optional(),
});

export const updateProcessSchema = z
  .object(processFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0);

export const processCompanyIdSchema = z.uuid();
export const processIdSchema = z.uuid();
export const processSearchSchema = z.string().trim().max(100).optional();

export type CreateProcessInput = z.output<typeof createProcessSchema>;
export type UpdateProcessInput = z.output<typeof updateProcessSchema>;
