import { z } from "zod";

const optionalDescription = z
  .string()
  .trim()
  .max(1000)
  .nullish()
  .transform((value) => value || null);

const standardFields = {
  code: z
    .string()
    .trim()
    .min(2)
    .max(40)
    .regex(/^[A-Za-z0-9][A-Za-z0-9 ./-]*$/)
    .transform((value) => value.toUpperCase()),
  name: z.string().trim().min(2).max(160),
  version: z.string().trim().min(1).max(40),
  description: optionalDescription,
  isActive: z.boolean(),
};

export const createStandardSchema = z.object(standardFields);
export const updateStandardSchema = z
  .object(standardFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0);
export const standardSearchSchema = z.string().trim().max(100).optional();
export const standardIdSchema = z.uuid();
export const isoClauseIdSchema = z.uuid();
export const isoClauseSelectionSchema = z.object({
  includedClauseIds: z.array(isoClauseIdSchema).max(5000),
}).refine(
  ({ includedClauseIds }) =>
    new Set(includedClauseIds).size === includedClauseIds.length,
  "No repitas cláusulas seleccionadas",
);
export const createIsoClauseSchema = z.object({
  code: z.string().trim().min(1).max(80),
  title: z.string().trim().min(1).max(400),
  page: z.number().int().min(1).max(5000),
  content: z.string().trim().max(20_000).optional(),
});

export type CreateStandardInput = z.output<typeof createStandardSchema>;
export type UpdateStandardInput = z.output<typeof updateStandardSchema>;
export type CreateIsoClauseInput = z.output<typeof createIsoClauseSchema>;
