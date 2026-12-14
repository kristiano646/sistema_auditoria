import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { suggestClauses } from "./clause-matching.service.js";
import type {
  AddAuditProcessInput,
  CreateAuditInput,
  CreateAuditFindingInput,
  CreateAuditItemInput,
  CreateAuditQuestionTemplateInput,
  UpdateAuditFindingInput,
  UpdateAuditInput,
  UpdateAuditItemInput,
  UpdateAuditQuestionTemplateInput,
} from "./audits.schemas.js";

const auditRelations = {
  company: { select: { id: true, name: true } },
  standard: { select: { id: true, code: true, name: true, version: true } },
  processes: {
    include: {
      process: {
        select: {
          id: true,
          code: true,
          name: true,
          department: true,
        },
      },
    },
    orderBy: { createdAt: "asc" },
  },
  _count: { select: { items: true, findings: true } },
} satisfies Prisma.AuditInclude;

const auditItemRelations = {
  selectedClause: true,
  suggestedClause: true,
  process: { select: { id: true, code: true, name: true, department: true } },
} satisfies Prisma.AuditItemInclude;

const auditQuestionTemplateRelations = {
  process: { select: { id: true, code: true, name: true, department: true } },
  clause: true,
} satisfies Prisma.AuditQuestionTemplateInclude;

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
      processes: {
        include: {
          process: {
            select: {
              id: true,
              code: true,
              name: true,
              department: true,
            },
          },
        },
        orderBy: { createdAt: "asc" },
      },
      items: {
        where: { audit: { tenantId, archivedAt: null } },
        include: auditItemRelations,
        orderBy: { createdAt: "asc" },
      },
      findings: {
        orderBy: { number: "asc" },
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

  if (input.processIds.length > 0) {
    const processCount = await database.process.count({
      where: {
        id: { in: input.processIds },
        tenantId,
        companyId: input.companyId,
        archivedAt: null,
        status: "ACTIVE",
      },
    });
    if (processCount !== input.processIds.length) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_PROCESSES",
        "Selecciona procesos activos de la empresa auditada",
      );
    }
  }

  const templates = input.processIds.length === 0
    ? []
    : await database.auditQuestionTemplate.findMany({
        where: {
          tenantId,
          companyId: input.companyId,
          standardId: input.standardId,
          processId: { in: input.processIds },
        },
        select: {
          prompt: true,
          processId: true,
          clauseId: true,
          process: { select: { department: true } },
        },
      });

  const audit = await database.$transaction(async (transaction) => {
    const created = await transaction.audit.create({
      data: {
        tenantId,
        companyId: input.companyId,
        standardId: input.standardId,
        name: input.name,
        auditorCompanyName: input.auditorCompanyName,
        scheduledAt: input.scheduledAt ? new Date(input.scheduledAt) : null,
      },
      select: { id: true },
    });
    if (input.processIds.length > 0) {
      await transaction.auditProcess.createMany({
        data: input.processIds.map((processId) => ({
          auditId: created.id,
          processId,
        })),
      });
    }
    if (templates.length > 0) {
      await transaction.auditItem.createMany({
        data: templates.map((template) => ({
          auditId: created.id,
          processId: template.processId,
          department: template.process.department,
          prompt: template.prompt,
          selectedClauseId: template.clauseId,
          source: "PREPARED",
        })),
      });
    }
    return created;
  });
  return getAudit(tenantId, audit.id);
}

export async function addAuditProcess(
  tenantId: string,
  auditId: string,
  input: AddAuditProcessInput,
) {
  const database = getDatabase();
  const audit = await database.audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { id: true, companyId: true, standardId: true, status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  if (audit.status !== "IN_PROGRESS") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_PROGRESS",
      "Solo se pueden agregar procesos durante la ejecución",
    );
  }

  const process = await database.process.findFirst({
    where: {
      id: input.processId,
      tenantId,
      companyId: audit.companyId,
      archivedAt: null,
      status: "ACTIVE",
    },
    select: { id: true, department: true },
  });
  if (!process) {
    throw new HttpError(
      400,
      "INVALID_AUDIT_PROCESS",
      "Selecciona un proceso activo de la empresa auditada",
    );
  }
  const existing = await database.auditProcess.findUnique({
    where: { auditId_processId: { auditId, processId: process.id } },
    select: { auditId: true },
  });
  if (existing) {
    throw new HttpError(
      409,
      "AUDIT_PROCESS_ALREADY_ADDED",
      "El proceso ya pertenece a esta auditoría",
    );
  }

  const templates = await database.auditQuestionTemplate.findMany({
    where: {
      tenantId,
      companyId: audit.companyId,
      standardId: audit.standardId,
      processId: process.id,
    },
    select: { prompt: true, clauseId: true },
  });
  await database.$transaction(async (transaction) => {
    await transaction.auditProcess.create({
      data: { auditId, processId: process.id },
    });
    if (templates.length > 0) {
      await transaction.auditItem.createMany({
        data: templates.map((template) => ({
          auditId,
          processId: process.id,
          department: process.department,
          prompt: template.prompt,
          selectedClauseId: template.clauseId,
          source: "PREPARED",
        })),
      });
    }
  });
  return getAudit(tenantId, auditId);
}

export async function updateAudit(
  tenantId: string,
  id: string,
  input: UpdateAuditInput,
) {
  const data: Prisma.AuditUpdateManyMutationInput = {};
  if (input.name !== undefined) data.name = input.name;
  if (input.status !== undefined) {
    const currentAudit = await getDatabase().audit.findFirst({
      where: { id, tenantId, archivedAt: null },
      select: { status: true },
    });
    if (!currentAudit) {
      throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
    }
    const nextStatuses = {
      DRAFT: ["IN_PROGRESS"],
      IN_PROGRESS: ["IN_REVIEW"],
      IN_REVIEW: ["COMPLETED"],
      COMPLETED: [],
    } as const;
    if (
      input.status !== currentAudit.status &&
      !(nextStatuses[currentAudit.status] as readonly string[]).includes(input.status)
    ) {
      throw new HttpError(
        409,
        "INVALID_AUDIT_STATUS_TRANSITION",
        "La auditoría debe avanzar por ejecución, análisis final y cierre",
      );
    }
    data.status = input.status;
  }
  if (input.auditorCompanyName !== undefined) {
    data.auditorCompanyName = input.auditorCompanyName;
  }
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
    select: { id: true, companyId: true, standardId: true, status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  if (audit.status !== "IN_PROGRESS") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_PROGRESS",
      "Las preguntas ad hoc solo se agregan durante la ejecución",
    );
  }

  const suggestions = suggestClauses(
    input.prompt,
    await database.isoClause.findMany({ where: { standardId: audit.standardId } }),
  );
  let department = input.department;
  if (input.processId) {
    const process = await database.process.findFirst({
      where: {
        id: input.processId,
        tenantId,
        companyId: audit.companyId,
        archivedAt: null,
        auditProcesses: { some: { auditId } },
      },
      select: { id: true, department: true },
    });
    if (!process) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_PROCESS",
        "El proceso no pertenece a esta auditoría",
      );
    }
    department = process.department;
  }
  const bestSuggestion = suggestions[0];
  const item = await database.auditItem.create({
    data: {
      auditId,
      prompt: input.prompt,
      processId: input.processId ?? null,
      department,
      notes: input.notes,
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
    select: { id: true, companyId: true, standardId: true, status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  if (
    input.status !== undefined &&
    audit.status !== "IN_REVIEW" &&
    audit.status !== "COMPLETED"
  ) {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_REVIEW",
      "La clasificación de preguntas se habilita durante el análisis final",
    );
  }
  if (
    (input.prompt !== undefined ||
      input.processId !== undefined ||
      input.department !== undefined ||
      input.selectedClauseId !== undefined) &&
    audit.status !== "IN_PROGRESS"
  ) {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_PROGRESS",
      "Las preguntas solo se modifican durante la ejecución",
    );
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
  if (input.processId !== undefined) {
    if (input.processId === null) {
      data.processId = null;
      data.department = input.department ?? null;
    } else {
      const process = await database.process.findFirst({
        where: {
          id: input.processId,
          tenantId,
          companyId: audit.companyId,
          archivedAt: null,
          auditProcesses: { some: { auditId } },
        },
        select: { id: true, department: true },
      });
      if (!process) {
        throw new HttpError(
          400,
          "INVALID_AUDIT_PROCESS",
          "El proceso no pertenece a esta auditoría",
        );
      }
      data.processId = process.id;
      data.department = process.department;
    }
  } else if (input.department !== undefined) {
    data.department = input.department;
  }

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
  const audit = await getDatabase().audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  if (audit.status !== "IN_PROGRESS") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_PROGRESS",
      "Las preguntas solo se eliminan durante la ejecución",
    );
  }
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

export async function createAuditFinding(
  tenantId: string,
  auditId: string,
  input: CreateAuditFindingInput,
) {
  const database = getDatabase();
  const audit = await database.audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { id: true, status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  assertAuditInReview(audit.status);
  if (input.itemId) {
    const item = await database.auditItem.findFirst({
      where: {
        id: input.itemId,
        auditId,
        audit: { tenantId, archivedAt: null },
      },
      select: { id: true },
    });
    if (!item) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_FINDING_ITEM",
        "La pregunta vinculada no pertenece a esta auditoría",
      );
    }
  }

  const finding = await database.$transaction(async (transaction) => {
    await transaction.audit.update({
      where: { id: audit.id },
      data: { findingSequence: { increment: 1 } },
    });
    const sequence = await transaction.audit.findUniqueOrThrow({
      where: { id: audit.id },
      select: { findingSequence: true },
    });
    return transaction.auditFinding.create({
      data: {
        auditId,
        itemId: input.itemId,
        number: sequence.findingSequence,
        type: input.type,
        title: input.title,
        description: input.description,
        requirement: input.requirement,
        evidence: input.evidence,
        actionPlan: input.actionPlan,
      },
    });
  });
  return finding;
}

export async function updateAuditFinding(
  tenantId: string,
  auditId: string,
  findingId: string,
  input: UpdateAuditFindingInput,
) {
  const database = getDatabase();
  const audit = await database.audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { id: true, status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  assertAuditInReview(audit.status);
  if (input.itemId) {
    const item = await database.auditItem.findFirst({
      where: {
        id: input.itemId,
        auditId,
        audit: { tenantId, archivedAt: null },
      },
      select: { id: true },
    });
    if (!item) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_FINDING_ITEM",
        "La pregunta vinculada no pertenece a esta auditoría",
      );
    }
  }
  const data: Prisma.AuditFindingUncheckedUpdateManyInput = {};
  if (input.itemId !== undefined) data.itemId = input.itemId;
  if (input.type !== undefined) data.type = input.type;
  if (input.title !== undefined) data.title = input.title;
  if (input.description !== undefined) data.description = input.description;
  if (input.requirement !== undefined) data.requirement = input.requirement;
  if (input.evidence !== undefined) data.evidence = input.evidence;
  if (input.actionPlan !== undefined) data.actionPlan = input.actionPlan;
  const result = await database.auditFinding.updateMany({
    where: { id: findingId, auditId, audit: { tenantId, archivedAt: null } },
    data,
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_FINDING_NOT_FOUND", "No se encontró el hallazgo");
  }
  return database.auditFinding.findFirstOrThrow({
    where: { id: findingId, auditId },
  });
}

export async function deleteAuditFinding(
  tenantId: string,
  auditId: string,
  findingId: string,
): Promise<void> {
  const audit = await getDatabase().audit.findFirst({
    where: { id: auditId, tenantId, archivedAt: null },
    select: { status: true },
  });
  if (!audit) {
    throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
  }
  assertAuditInReview(audit.status);
  const result = await getDatabase().auditFinding.deleteMany({
    where: { id: findingId, auditId, audit: { tenantId, archivedAt: null } },
  });
  if (result.count === 0) {
    throw new HttpError(404, "AUDIT_FINDING_NOT_FOUND", "No se encontró el hallazgo");
  }
}

function assertAuditInReview(status: string): void {
  if (status !== "IN_REVIEW" && status !== "COMPLETED") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_REVIEW",
      "Los hallazgos se consolidan durante el análisis final",
    );
  }
}

export async function listAuditQuestionTemplates(
  tenantId: string,
  companyId: string,
  standardId: string,
) {
  return getDatabase().auditQuestionTemplate.findMany({
    where: { tenantId, companyId, standardId },
    include: auditQuestionTemplateRelations,
    orderBy: { createdAt: "asc" },
  });
}

export async function createAuditQuestionTemplate(
  tenantId: string,
  input: CreateAuditQuestionTemplateInput,
) {
  const database = getDatabase();
  const [company, standard, process, clause] = await Promise.all([
    database.company.findFirst({
      where: { id: input.companyId, tenantId, archivedAt: null, isActive: true },
      select: { id: true },
    }),
    database.isoStandard.findFirst({
      where: { id: input.standardId, tenantId, archivedAt: null, isActive: true },
      select: { id: true },
    }),
    database.process.findFirst({
      where: {
        id: input.processId,
        tenantId,
        companyId: input.companyId,
        archivedAt: null,
        status: "ACTIVE",
      },
      select: { id: true },
    }),
    database.isoClause.findFirst({
      where: { id: input.clauseId, standardId: input.standardId },
      select: { id: true },
    }),
  ]);
  if (!company) {
    throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontró la empresa");
  }
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma ISO");
  }
  if (!process) {
    throw new HttpError(
      400,
      "INVALID_AUDIT_PROCESS",
      "Selecciona un proceso activo de la empresa",
    );
  }
  if (!clause) {
    throw new HttpError(
      400,
      "INVALID_AUDIT_CLAUSE",
      "La cláusula no pertenece a la norma seleccionada",
    );
  }
  return database.auditQuestionTemplate.create({
    data: {
      tenantId,
      companyId: input.companyId,
      standardId: input.standardId,
      processId: input.processId,
      clauseId: input.clauseId,
      prompt: input.prompt,
    },
    include: auditQuestionTemplateRelations,
  });
}

export async function updateAuditQuestionTemplate(
  tenantId: string,
  id: string,
  input: UpdateAuditQuestionTemplateInput,
) {
  const database = getDatabase();
  const existing = await database.auditQuestionTemplate.findFirst({
    where: { id, tenantId },
    select: { id: true, standardId: true },
  });
  if (!existing) {
    throw new HttpError(
      404,
      "AUDIT_QUESTION_TEMPLATE_NOT_FOUND",
      "No se encontró la pregunta preparada",
    );
  }
  if (input.clauseId) {
    const clause = await database.isoClause.findFirst({
      where: { id: input.clauseId, standardId: existing.standardId },
      select: { id: true },
    });
    if (!clause) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_CLAUSE",
        "La cláusula no pertenece a la norma de esta pregunta",
      );
    }
  }
  const data: Prisma.AuditQuestionTemplateUncheckedUpdateManyInput = {};
  if (input.prompt !== undefined) data.prompt = input.prompt;
  if (input.clauseId !== undefined) data.clauseId = input.clauseId;
  await database.auditQuestionTemplate.updateMany({ where: { id, tenantId }, data });
  return database.auditQuestionTemplate.findFirstOrThrow({
    where: { id, tenantId },
    include: auditQuestionTemplateRelations,
  });
}

export async function deleteAuditQuestionTemplate(
  tenantId: string,
  id: string,
): Promise<void> {
  const result = await getDatabase().auditQuestionTemplate.deleteMany({
    where: { id, tenantId },
  });
  if (result.count === 0) {
    throw new HttpError(
      404,
      "AUDIT_QUESTION_TEMPLATE_NOT_FOUND",
      "No se encontró la pregunta preparada",
    );
  }
}
