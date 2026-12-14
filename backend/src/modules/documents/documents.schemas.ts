import { z } from "zod";

const documentFields = {
  title: z.string().trim().min(1).max(160),
  category: z.string().trim().min(1).max(100),
  sortOrder: z.coerce.number().int().min(0).max(1_000_000),
};

export const createCompanyDocumentSchema = z.object({
  ...documentFields,
  sortOrder: documentFields.sortOrder.optional(),
});

export const updateCompanyDocumentSchema = z
  .object(documentFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0);

export const reorderCompanyDocumentsSchema = z
  .object({ documentIds: z.array(z.uuid()).min(1).max(1000) })
  .refine(({ documentIds }) => new Set(documentIds).size === documentIds.length);

export const companyDocumentIdSchema = z.uuid();

export type CreateCompanyDocumentInput = z.output<
  typeof createCompanyDocumentSchema
>;
export type UpdateCompanyDocumentInput = z.output<
  typeof updateCompanyDocumentSchema
>;
