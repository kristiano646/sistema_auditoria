import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import type { CreateCompanyInput, UpdateCompanyInput } from "./companies.schemas.js";

function throwOnDuplicateTaxId(error: unknown): never {
  if (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === "P2002"
  ) {
    throw new HttpError(
      409,
      "DUPLICATE_TAX_ID",
      "Ya existe una empresa con ese identificador fiscal en este espacio",
    );
  }

  throw error;
}

export async function listCompanies(
  tenantId: string,
  search?: string,
  companyType?: "AUDITEE" | "AUDITOR",
) {
  const where: Prisma.CompanyWhereInput = {
    tenantId,
    archivedAt: null,
    ...(companyType ? { companyType } : {}),
  };
  if (search) {
    where.OR = [
      { name: { contains: search, mode: "insensitive" } },
      { taxId: { contains: search, mode: "insensitive" } },
      { industry: { contains: search, mode: "insensitive" } },
    ];
  }

  return getDatabase().company.findMany({
    where,
    orderBy: { name: "asc" },
    take: 200,
  });
}

export async function createCompany(tenantId: string, input: CreateCompanyInput) {
  try {
    return await getDatabase().company.create({
      data: {
        ...input,
        primaryColor: input.primaryColor ?? null,
        accentColor: input.accentColor ?? null,
        tenantId,
      },
    });
  } catch (error) {
    throwOnDuplicateTaxId(error);
  }
}

export async function updateCompany(
  tenantId: string,
  id: string,
  input: UpdateCompanyInput,
) {
  const database = getDatabase();
  try {
    const data: Prisma.CompanyUpdateManyMutationInput = {};
    if (input.name !== undefined) data.name = input.name;
    if (input.taxId !== undefined) data.taxId = input.taxId;
    if (input.industry !== undefined) data.industry = input.industry;
    if (input.contactName !== undefined) data.contactName = input.contactName;
    if (input.contactEmail !== undefined) data.contactEmail = input.contactEmail;
    if (input.contactPhone !== undefined) data.contactPhone = input.contactPhone;
    if (input.address !== undefined) data.address = input.address;
    if (input.isActive !== undefined) data.isActive = input.isActive;
    if (input.companyType !== undefined) data.companyType = input.companyType;
    if (input.primaryColor !== undefined) data.primaryColor = input.primaryColor;
    if (input.accentColor !== undefined) data.accentColor = input.accentColor;

    const result = await database.company.updateMany({
      where: { id, tenantId, archivedAt: null },
      data,
    });
    if (result.count === 0) {
      throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontro la empresa");
    }

    return await database.company.findFirstOrThrow({
      where: { id, tenantId, archivedAt: null },
    });
  } catch (error) {
    throwOnDuplicateTaxId(error);
  }
}

export async function archiveCompany(tenantId: string, id: string): Promise<void> {
  const result = await getDatabase().company.updateMany({
    where: { id, tenantId, archivedAt: null },
    data: { archivedAt: new Date() },
  });
  if (result.count === 0) {
    throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontro la empresa");
  }
}
