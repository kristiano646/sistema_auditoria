import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { suggestClauses } from "./clause-matching.service.js";
import type {  AuditItemStatus, AuditStatus,Prisma } from "../../generated/prisma/client.js";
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

// ---------------------------------------------------------------------------
// Relaciones reutilizables
// ---------------------------------------------------------------------------

const auditRelations = {
  company: { select: { id: true, name: true, address: true } },
  auditorCompany: {
    select: {
      id: true,
      name: true,
      primaryColor: true,
      accentColor: true,
    },
  },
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

// ---------------------------------------------------------------------------
// Matriz de transiciones de estado
// ---------------------------------------------------------------------------

/**
 * Transiciones permitidas para una auditoría.
 * - Flujo lineal: DRAFT → IN_PROGRESS → IN_REVIEW → COMPLETED
 * - Retroceso controlado: IN_REVIEW → IN_PROGRESS (solo si no hay hallazgos)
 */
const NEXT_STATUSES: Record<string, readonly string[]> = {
  DRAFT: ["IN_PROGRESS"],
  IN_PROGRESS: ["IN_REVIEW"],
  IN_REVIEW: ["COMPLETED"],
  COMPLETED: [],
};

/**
 * Retrocesos permitidos. Se validan aparte porque requieren salvaguardas
 * (ej. no debe haber hallazgos documentados).
 */
const BACKWARD_STATUS: Record<string, string> = {
  IN_REVIEW: "IN_PROGRESS",
};

// ---------------------------------------------------------------------------
// Listado y consulta
// ---------------------------------------------------------------------------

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
      company: { select: { id: true, name: true, address: true } },
      auditorCompany: {
        select: {
          id: true,
          name: true,
          primaryColor: true,
          accentColor: true,
        },
      },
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

// ---------------------------------------------------------------------------
// Creación de auditoría
// ---------------------------------------------------------------------------

export async function createAudit(tenantId: string, input: CreateAuditInput) {
  const database = getDatabase();
  const [company, standard, auditorCompany] = await Promise.all([
    database.company.findFirst({
      where: {
        id: input.companyId,
        tenantId,
        companyType: "AUDITEE",
        archivedAt: null,
        isActive: true,
      },
      select: { id: true },
    }),
    database.isoStandard.findFirst({
      where: { id: input.standardId, tenantId, archivedAt: null, isActive: true },
      select: { id: true, pdfObjectKey: true },
    }),
    database.company.findFirst({
      where: {
        id: input.auditorCompanyId,
        tenantId,
        companyType: "AUDITOR",
        archivedAt: null,
        isActive: true,
      },
      select: { id: true, name: true },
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
  if (!auditorCompany) {
    throw new HttpError(
      404,
      "AUDITOR_COMPANY_NOT_FOUND",
      "Selecciona una empresa auditora activa",
    );
  }

  // Validación opcional de fecha futura (descomenta si la necesitas):
  // if (input.scheduledAt && new Date(input.scheduledAt) <= new Date()) {
  //   throw new HttpError(
  //     400,
  //     "INVALID_SCHEDULED_AT",
  //     "La fecha programada debe ser futura",
  //   );
  // }

  if (input.processIds.length > 0) {
    const processWhere: Prisma.ProcessWhereInput = {
      id: { in: input.processIds },
      tenantId,
      companyId: input.companyId,
      archivedAt: null,
      status: "ACTIVE",
    };
    const processCount = await database.process.count({
      where: processWhere,
    });
    if (processCount !== input.processIds.length) {
      throw new HttpError(
        400,
        "INVALID_AUDIT_PROCESSES",
        "Selecciona procesos activos de la empresa auditada",
      );
    }
  }

  const templateWhere: Prisma.AuditQuestionTemplateWhereInput = {
    tenantId,
    companyId: input.companyId,
    standardId: input.standardId,
    processId: { in: input.processIds },
  };
  const templates =
    input.processIds.length === 0
      ? []
      : await database.auditQuestionTemplate.findMany({
          where: templateWhere,
          select: {
            id: true,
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
        auditorCompanyId: auditorCompany.id,
        standardId: input.standardId,
        name: input.name,
        auditorCompanyName: auditorCompany.name,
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
          questionTemplateId: template.id,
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

// ---------------------------------------------------------------------------
// Procesos de la auditoría
// ---------------------------------------------------------------------------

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
    select: { id: true, prompt: true, clauseId: true },
  });
  await database.$transaction(async (transaction) => {
    await transaction.auditProcess.create({
      data: { auditId, processId: process.id },
    });
    if (templates.length > 0) {
      await transaction.auditItem.createMany({
        data: templates.map((template) => ({
          auditId,
          questionTemplateId: template.id,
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

// ---------------------------------------------------------------------------
// Actualización de auditoría (incluye transición de estado)
// ---------------------------------------------------------------------------

export async function updateAudit(
  tenantId: string,
  id: string,
  input: UpdateAuditInput,
) {
  const database = getDatabase();
  const data: Prisma.AuditUpdateManyMutationInput = {};

  let currentStatus: AuditStatus | undefined;

  if (input.name !== undefined) data.name = input.name;

  if (input.status !== undefined) {
    const currentAudit = await database.audit.findFirst({
      where: { id, tenantId, archivedAt: null },
      select: { status: true },
    });
    if (!currentAudit) {
      throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
    }
    currentStatus = currentAudit.status;

    if (input.status !== currentAudit.status) {
      const allowed = NEXT_STATUSES[currentAudit.status] ?? [];
      const backward = BACKWARD_STATUS[currentAudit.status];
      const isBackward = backward !== undefined && input.status === backward;

      if (isBackward) {
        // Salvaguarda: no se puede retroceder si ya hay hallazgos documentados
        const findingsCount = await database.auditFinding.count({
          where: { auditId: id },
        });
        if (findingsCount > 0) {
          throw new HttpError(
            409,
            "AUDIT_HAS_FINDINGS",
            "No puedes retroceder mientras existan hallazgos documentados",
          );
        }
      } else if (!allowed.includes(input.status)) {
        throw new HttpError(
          409,
          "INVALID_AUDIT_STATUS_TRANSITION",
          "La auditoría debe avanzar por ejecución, análisis final y cierre",
        );
      }

      if (currentAudit.status === "IN_PROGRESS" && input.status === "IN_REVIEW") {
        const [itemCount, incompleteCount] = await Promise.all([
          database.auditItem.count({ where: { auditId: id } }),
          database.auditItem.count({
            where: {
              auditId: id,
              OR: [
                { response: null },
                { response: "" },
                { selectedClauseId: null },
              ],
            },
          }),
        ]);
        if (itemCount === 0) {
          throw new HttpError(
            409,
            "AUDIT_ITEMS_REQUIRED",
            "Agrega al menos un punto de auditoría antes de habilitar los resultados",
          );
        }
        if (incompleteCount > 0) {
          throw new HttpError(
            409,
            "AUDIT_ITEMS_INCOMPLETE",
            "Registra una opinión y vincula una cláusula ISO en cada punto antes de habilitar los resultados",
          );
        }
      }

      if (currentAudit.status === "IN_REVIEW" && input.status === "COMPLETED") {
        const pendingCount = await database.auditItem.count({
          where: { auditId: id, status: "PENDING" },
        });
        if (pendingCount > 0) {
          throw new HttpError(
            409,
            "AUDIT_ITEMS_INCOMPLETE",
            "Clasifica todos los puntos de auditoría antes de cerrar la auditoría",
          );
        }
      }
    }
    data.status = input.status;
  }

  if (input.auditorCompanyName !== undefined) {
    data.auditorCompanyName = input.auditorCompanyName;
  }
  if (input.scheduledAt !== undefined) {
    data.scheduledAt = input.scheduledAt ? new Date(input.scheduledAt) : null;
  }

  // Guarda contra race condition: solo actualizar si el estado no cambió
  // desde que lo leímos (solo aplica si venía status en el input).
  const where: Prisma.AuditWhereInput = {
  id,
  tenantId,
  archivedAt: null
};
if (currentStatus !== undefined) {
  where.status = currentStatus;
}

const result = await database.audit.updateMany({ where, data });
  if (result.count === 0) {
    const exists = await database.audit.findFirst({
      where: { id, tenantId, archivedAt: null },
      select: { id: true },
    });
    if (!exists) {
      throw new HttpError(404, "AUDIT_NOT_FOUND", "No se encontró la auditoría");
    }
    throw new HttpError(
      409,
      "AUDIT_CONCURRENT_UPDATE",
      "La auditoría cambió mientras editabas. Recarga e intenta de nuevo.",
    );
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

// ---------------------------------------------------------------------------
// Ítems de auditoría (preguntas)
// ---------------------------------------------------------------------------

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
    await database.isoClause.findMany({
      where: { standardId: audit.standardId, isIncluded: true },
    }),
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
      response: input.response,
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
  // Nota: las sugerencias son de solo lectura, así que no restringimos por
  // estado. Si en el futuro quieres limitarlo a IN_PROGRESS, agrega una guarda
  // como en las otras funciones.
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
    where: { standardId: item.audit.standardId, isIncluded: true },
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

  // Clasificación (status): solo en IN_REVIEW
  if (input.status !== undefined && audit.status !== "IN_REVIEW") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_REVIEW",
      "La clasificación de preguntas se habilita durante el análisis final",
    );
  }

  if (
    input.selectedClauseId !== undefined &&
    audit.status !== "DRAFT" &&
    audit.status !== "IN_PROGRESS"
  ) {
    throw new HttpError(
      409,
      "AUDIT_CLAUSE_NOT_EDITABLE",
      "Las cláusulas solo se pueden cambiar en borrador o durante la ejecución",
    );
  }

  // Contenido editable de la pregunta: solo en IN_PROGRESS
  const hasEditableContent =
    input.prompt !== undefined ||
    input.processId !== undefined ||
    input.department !== undefined ||
    input.response !== undefined ||
    input.notes !== undefined;
  if (hasEditableContent && audit.status !== "IN_PROGRESS") {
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
        where: { standardId: audit.standardId, isIncluded: true },
      }),
    );
    data.suggestedClauseId = suggestions[0]?.clause.id ?? null;
    data.matchScore = suggestions[0]?.score ?? null;
  }
  if (input.selectedClauseId !== undefined) {
    data.selectedClauseId = input.selectedClauseId;
  }
  if (input.status !== undefined) data.status = input.status;
  if (input.response !== undefined) data.response = input.response;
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

  const { item } = await database.$transaction(async (transaction) => {
    const existingItem = await transaction.auditItem.findFirst({
      where: {
        id: itemId,
        auditId,
        audit: { tenantId, archivedAt: null },
      },
      select: { questionTemplateId: true },
    });
    if (!existingItem) {
      throw new HttpError(
        404,
        "AUDIT_ITEM_NOT_FOUND",
        "No se encontró el punto de auditoría",
      );
    }

    const result = await transaction.auditItem.updateMany({
      where: {
        id: itemId,
        auditId,
        audit: { tenantId, archivedAt: null },
      },
      data,
    });
    if (result.count === 0) {
      throw new HttpError(
        404,
        "AUDIT_ITEM_NOT_FOUND",
        "No se encontró el punto de auditoría",
      );
    }

    if (
      input.selectedClauseId !== undefined &&
      audit.status === "DRAFT" &&
      existingItem.questionTemplateId
    ) {
      const templateId = existingItem.questionTemplateId;
      const templateUpdate = await transaction.auditQuestionTemplate.updateMany({
        where: { id: templateId, tenantId },
        data: { clauseId: input.selectedClauseId },
      });
      if (templateUpdate.count > 0) {
        await transaction.auditItem.updateMany({
          where: {
            questionTemplateId: templateId,
            audit: { tenantId, archivedAt: null, status: "DRAFT" },
          },
          data: { selectedClauseId: input.selectedClauseId },
        });
      }
    }

    return {
      item: await transaction.auditItem.findFirstOrThrow({
        where: { id: itemId, auditId },
        include: auditItemRelations,
      }),
    };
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

// ---------------------------------------------------------------------------
// Hallazgos (Opción B: itemId opcional → hallazgos generales permitidos)
// ---------------------------------------------------------------------------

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

  // itemId es opcional: si viene, validar que pertenezca a la auditoría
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
        itemId: input.itemId ?? null,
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

  // Si viene itemId no nulo, validar que pertenezca a la auditoría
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
  if (status !== "IN_REVIEW") {
    throw new HttpError(
      409,
      "AUDIT_NOT_IN_REVIEW",
      "Los hallazgos se consolidan durante el análisis final",
    );
  }
}

// ---------------------------------------------------------------------------
// Plantillas de preguntas (pre-auditoría)
// ---------------------------------------------------------------------------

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
  return database.$transaction(async (transaction) => {
    const result = await transaction.auditQuestionTemplate.updateMany({
      where: { id, tenantId },
      data,
    });
    if (result.count === 0) {
      throw new HttpError(
        404,
        "AUDIT_QUESTION_TEMPLATE_NOT_FOUND",
        "No se encontró la pregunta preparada",
      );
    }
    if (input.clauseId !== undefined) {
      await transaction.auditItem.updateMany({
        where: {
          questionTemplateId: id,
          audit: { tenantId, archivedAt: null, status: "DRAFT" },
        },
        data: { selectedClauseId: input.clauseId },
      });
    }
    return transaction.auditQuestionTemplate.findFirstOrThrow({
      where: { id, tenantId },
      include: auditQuestionTemplateRelations,
    });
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