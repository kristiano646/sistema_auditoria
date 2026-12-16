import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import type {
  CreateProcessInput,
  UpdateProcessInput,
} from "./processes.schemas.js";

function throwOnDuplicateCode(error: unknown): never {
  if (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === "P2002"
  ) {
    throw new HttpError(
      409,
      "DUPLICATE_PROCESS_CODE",
      "Ya existe un proceso con ese código para esta empresa",
    );
  }

  throw error;
}

async function ensureCompanyExists(tenantId: string, companyId: string) {
  const company = await getDatabase().company.findFirst({
    where: { id: companyId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!company) {
    throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontró la empresa");
  }
}

export async function listProcesses(
  tenantId: string,
  companyId: string,
  search?: string,
) {
  await ensureCompanyExists(tenantId, companyId);

  const where: Prisma.ProcessWhereInput = {
    tenantId,
    companyId,
    archivedAt: null,
  };
  if (search) {
    where.OR = [
      { code: { contains: search, mode: "insensitive" } },
      { name: { contains: search, mode: "insensitive" } },
      { classification: { contains: search, mode: "insensitive" } },
      { department: { contains: search, mode: "insensitive" } },
      { objective: { contains: search, mode: "insensitive" } },
      { scope: { contains: search, mode: "insensitive" } },
      { responsible: { contains: search, mode: "insensitive" } },
    ];
  }

  return getDatabase().process.findMany({
    where,
    orderBy: [{ sortOrder: "asc" }, { code: "asc" }],
  });
}

export async function createProcess(
  tenantId: string,
  companyId: string,
  input: CreateProcessInput,
) {
  await ensureCompanyExists(tenantId, companyId);

  try {
    return await getDatabase().process.create({
      data: {
        ...input,
        sortOrder: input.sortOrder ?? 0,
        status: input.status ?? "ACTIVE",
        tenantId,
        companyId,
      },
    });
  } catch (error) {
    throwOnDuplicateCode(error);
  }
}

export async function updateProcess(
  tenantId: string,
  companyId: string,
  processId: string,
  input: UpdateProcessInput,
) {
  const database = getDatabase();
  const data: Prisma.ProcessUpdateManyMutationInput = {};
  if (input.code !== undefined) data.code = input.code;
  if (input.name !== undefined) data.name = input.name;
  if (input.classification !== undefined) data.classification = input.classification;
  if (input.department !== undefined) data.department = input.department;
  if (input.objective !== undefined) data.objective = input.objective;
  if (input.responsible !== undefined) data.responsible = input.responsible;
  if (input.scope !== undefined) data.scope = input.scope;
  if (input.inputs !== undefined) data.inputs = input.inputs;
  if (input.outputs !== undefined) data.outputs = input.outputs;
  if (input.activities !== undefined) data.activities = input.activities;
  if (input.suppliers !== undefined) data.suppliers = input.suppliers;
  if (input.customers !== undefined) data.customers = input.customers;
  if (input.resources !== undefined) data.resources = input.resources;
  if (input.indicators !== undefined) data.indicators = input.indicators;
  if (input.risks !== undefined) data.risks = input.risks;
  if (input.controls !== undefined) data.controls = input.controls;
  if (input.observations !== undefined) data.observations = input.observations;
  if (input.sortOrder !== undefined) data.sortOrder = input.sortOrder;
  if (input.status !== undefined) data.status = input.status;

  try {
    const result = await database.process.updateMany({
      where: {
        id: processId,
        tenantId,
        companyId,
        archivedAt: null,
      },
      data,
    });
    if (result.count === 0) {
      throw new HttpError(404, "PROCESS_NOT_FOUND", "No se encontró el proceso");
    }

    return await database.process.findFirstOrThrow({
      where: { id: processId, tenantId, companyId, archivedAt: null },
    });
  } catch (error) {
    throwOnDuplicateCode(error);
  }
}

export async function archiveProcess(
  tenantId: string,
  companyId: string,
  processId: string,
): Promise<void> {
  const result = await getDatabase().process.updateMany({
    where: {
      id: processId,
      tenantId,
      companyId,
      archivedAt: null,
    },
    data: { archivedAt: new Date() },
  });
  if (result.count === 0) {
    throw new HttpError(404, "PROCESS_NOT_FOUND", "No se encontró el proceso");
  }
}
