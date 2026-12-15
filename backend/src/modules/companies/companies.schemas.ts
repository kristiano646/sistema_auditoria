import { z } from "zod";

const optionalText = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .nullish()
    .transform((value) => value || null);

const companyFields = {
  name: z.string().trim().min(2).max(160),
  companyType: z.enum(["AUDITEE", "AUDITOR"]).default("AUDITEE"),
  primaryColor: z.string().regex(/^#[0-9A-Fa-f]{6}$/u).nullish(),
  accentColor: z.string().regex(/^#[0-9A-Fa-f]{6}$/u).nullish(),
  taxId: optionalText(40),
  industry: optionalText(120),
  contactName: optionalText(160),
  contactEmail: z
    .string()
    .trim()
    .email()
    .max(254)
    .nullish()
    .transform((value) => value || null),
  contactPhone: optionalText(40),
  address: optionalText(300),
  isActive: z.boolean(),
};

export const createCompanySchema = z.object(companyFields);

export const updateCompanySchema = z
  .object(companyFields)
  .partial()
  .refine((value) => Object.keys(value).length > 0);

export const companySearchSchema = z.string().trim().max(100).optional();
export const companyTypeSchema = z.enum(["AUDITEE", "AUDITOR"]).optional();

export const companyIdSchema = z.uuid();

export type CreateCompanyInput = z.output<typeof createCompanySchema>;
export type UpdateCompanyInput = z.output<typeof updateCompanySchema>;
