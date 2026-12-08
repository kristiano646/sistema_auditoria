import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { suggestClauses } from "./clause-matching.service.js";
import type {
  CreateAuditInput,
  CreateAuditItemInput,
  UpdateAuditInput,
  UpdateAuditItemInput,
} from "./audits.schemas.js";

const auditRelations = {
  company: { select: { id: true, name: true } },
  standard: { select: { id: true, code: true, name: true, version: true } },
  _count: { select: { items: true } },
} satisfies Prisma.AuditInclude;

const auditItemRelations = {
  selectedClause: true,
  suggestedClause: true,
} satisfies Prisma.AuditItemInclude;

export async function listAudits(tenantId: string) {
  return getDatabase().audit.findMany({
    where: { tenantId, archivedAt: null },
    include: auditRelations,
    orderBy: [{ scheduledAt: "asc" }, { createdAt: "desc" }],
    take: 200,
  });
}

export async function getAudit(tenantId: string, id: string) {
  const audit = await getDatabase().audit.findFirst({
    where: { id, tenantId, archivedAt: null },
    include: {
      company: { select: { id: true, name: true } },
      standard: { select: { id: true, code: true, name: true, version: true } },
      items: {
        where: { audit: { tenantId, archivedAt: null } },
        include: auditItemRelations,
        orderBy: { createdAt: "asc" },
      },
    },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  return audit;
}

export async function createAudit(tenantId: string, input: CreateAuditInput) {
  const database = getDatabase();
  const [company, standard] = await Promise.all([
    database.company.findFirst({
      where: { id: input.companyId, tenantId, archivedAt: null, isActive: true },
      select: { id: true },
    }),
    database.isoStandard.findFirst({
      where: { id: input.standardId, tenantId, archivedAt: null, isActive: true },
      select: { id: true, pdfObjectKey: true },
    }),
  ]);
  if (!company) {
    throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontró la empresa");
  }
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma ISO");
  }
  if (!standard.pdfObjectKey) {
    throw new HttpError(
      409,
      "STANDARD_PDF_REQUIRED",
      "Sube el PDF de la norma antes de crear una auditoría",
    );
  }

  return database.audit.create({
    data: {
      tenantId,
      companyId: input.companyId,
      standardId: input.standardId,
      name: input.name,
      scheduledAt: input.scheduledAt ? new Date(input.scheduledAt) : null,
    },
    include: auditRelations,
  });
}

export async function updateAudit(
  tenantId: string,
  id: string,
  input: UpdateAuditInput,
) {
  const data: Prisma.AuditUpdateManyMutationInput = {};
  if (input.name !== undefined) data.name = input.name;
  if (input.status !== undefined) data.status = input.status;
  if (input.scheduledAt !== undefined) {
    data.scheduledAt = input.scheduledAt ? new Date(input.scheduledAt) : null;
  }

  const result = await getDatabase().audit.updateMany({
    where: { id, tenantId, archivedAt: null },
    data,
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  return getAudit(tenantId, id);
}

export async function archiveAudit(tenantId: string, id: string): Promise<void> {
  const result = await getDatabase().audit.updateMany({
    where: { id, tenantId, archivedAt: null },
    data: { archivedAt: new Date() },
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
}

export async function createAuditItem(
  tenantId: string,
  auditId: string,
  input: CreateAuditItemInput,
) {
  const database = getDatabase();
  const audit = await database.audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { id: true, standardId: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }

  const suggestions = suggestClauses(
    input.prompt,
    await database.isoClause.findMany({ where: { standardId: audit.standardId } }),
  );
  const bestSuggestion = suggestions[0];
  const item = await database.auditItem.create({
    data: {
      auditId,
      prompt: input.prompt,
      suggestedClauseId: bestSuggestion?.clause.id ?? null,
      matchScore: bestSuggestion?.score ?? null,
    },
    include: auditItemRelations,
  });
  return { item, suggestions };
}

export async function getAuditItemSuggestions(
  tenantId: string,
  auditId: string,
  itemId: string,
) {
  const item = await getDatabase().auditItem.findFirst({
    where: {
      id: itemId,
      auditId,
      audit: { tenantId, archivedAt: null },
    },
    select: {
      prompt: true,
      audit: { select: { standardId: true } },
    },
  });
  if (!item) {
    throw new HttpError(404, "AUDIT_ITEM_NOT_FOUND", "No se encontró el punto de auditoría");
  }

  const clauses = await getDatabase().isoClause.findMany({
    where: { standardId: item.audit.standardId },
  });
  return suggestClauses(item.prompt, clauses);
}

export async function updateAuditItem(
  tenantId: string,
  auditId: string,
  itemId: string,
  input: UpdateAuditItemInput,
) {
  const database = getDatabase();
  const audit = await database.audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { id: true, standardId: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }

  let suggestions: ReturnType<typeof suggestClauses> = [];
  if (input.selectedClauseId) {
    const clause = await database.isoClause.findFirst({
      where: { id: input.selectedClauseId, standardId: audit.standardId },
      select: { id: true },
    });
    if (!clause) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_CLAUSE",
        "La cláusula no pertenece a la norma de esta auditoría",
      );
    }
  }

  const data: Prisma.AuditItemUncheckedUpdateManyInput = {};
  if (input.prompt !== undefined) {
    data.prompt = input.prompt;
    data.selectedClauseId = null;
    suggestions = suggestClauses(
      input.prompt,
      await database.isoClause.findMany({
        where: { standardId: audit.standardId },
      }),
    );
    data.suggestedClauseId = suggestions[0]?.clause.id ?? null;
    data.matchScore = suggestions[0]?.score ?? null;
  }
  if (input.selectedClauseId !== undefined) {
    data.selectedClauseId = input.selectedClauseId;
  }
  if (input.status !== undefined) data.status = input.status;
  if (input.notes !== undefined) data.notes = input.notes;

  const result = await database.auditItem.updateMany({
    where: {
      id: itemId,
      auditId,
      audit: { tenantId, archivedAt: null },
    },
    data,
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_ITEM_NOT_FOUND", "No se encontró el punto de auditoría");
  }

  const item = await database.auditItem.findFirstOrThrow({
    where: { id: itemId, auditId },
    include: auditItemRelations,
  });
  return { item, suggestions };
}

export async function deleteAuditItem(
  tenantId: string,
  auditId: string,
  itemId: string,
): Promise<void> {
  const result = await getDatabase().auditItem.deleteMany({
    where: {
      id: itemId,
      auditId,
      audit: { tenantId, archivedAt: null },
    },
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_ITEM_NOT_FOUND", "No se encontró el punto de auditoría");
  }
}
