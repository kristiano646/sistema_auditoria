import { randomUUID } from "node:crypto";
import { basename } from "node:path";
import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { logger } from "../../shared/logger.js";
import { extractPdfClauses } from "./pdf-extraction.service.js";
import {
  ensurePdfStorageConfigured,
  readPrivatePdf,
  removePrivatePdf,
  savePrivatePdf,
} from "./file-storage.service.js";
import type {
  CreateIsoClauseInput,
  CreateStandardInput,
  UpdateStandardInput,
} from "./standards.schemas.js";

const standardPublicFields = {
  id: true,
  code: true,
  name: true,
  version: true,
  description: true,
  isActive: true,
  createdAt: true,
  updatedAt: true,
  pdfFileName: true,
  pdfUploadedAt: true,
} satisfies Prisma.IsoStandardSelect;

function throwOnDuplicateCode(error: unknown): never {
  if (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === "P2002"
  ) {
    throw new HttpError(
      409,
      "DUPLICATE_STANDARD_CODE",
      "Ya existe una norma con ese código en este espacio",
    );
  }

  throw error;
}

export async function listStandards(tenantId: string, search?: string) {
  const where: Prisma.IsoStandardWhereInput = { tenantId, archivedAt: null };
  if (search) {
    where.OR = [
      { code: { contains: search, mode: "insensitive" } },
      { name: { contains: search, mode: "insensitive" } },
      { version: { contains: search, mode: "insensitive" } },
      { description: { contains: search, mode: "insensitive" } },
    ];
  }

  return getDatabase().isoStandard.findMany({
    where,
    orderBy: [{ code: "asc" }, { version: "desc" }],
    take: 200,
    select: {
      ...standardPublicFields,
      _count: { select: { clauses: true } },
    },
  });
}

export async function listStandardClauses(
  tenantId: string,
  standardId: string,
) {
  const standard = await getDatabase().isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }

  return getDatabase().isoClause.findMany({
    where: { standardId, isIncluded: true },
    select: { id: true, code: true, title: true, page: true, isIncluded: true },
    orderBy: { code: "asc" },
  });
}

export async function listAllStandardClauses(
  tenantId: string,
  standardId: string,
) {
  const standard = await getDatabase().isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }
  return getDatabase().isoClause.findMany({
    where: { standardId },
    select: {
      id: true,
      code: true,
      title: true,
      page: true,
      content: true,
      isIncluded: true,
    },
    orderBy: [{ code: "asc" }],
  });
}

export async function updateStandardClauseSelection(
  tenantId: string,
  standardId: string,
  includedClauseIds: string[],
) {
  const database = getDatabase();
  const standard = await database.isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }
  const clauseCount = await database.isoClause.count({ where: { standardId } });
  const selectedCount = await database.isoClause.count({
    where: { standardId, id: { in: includedClauseIds } },
  });
  if (selectedCount !== includedClauseIds.length) {
    throw new HttpError(
      400,
      "INVALID_CLAUSE_SELECTION",
      "La selección contiene cláusulas que no pertenecen a esta norma",
    );
  }

  await database.$transaction([
    database.isoClause.updateMany({
      where: { standardId },
      data: { isIncluded: false },
    }),
    ...(includedClauseIds.length > 0
      ? [
          database.isoClause.updateMany({
            where: { standardId, id: { in: includedClauseIds } },
            data: { isIncluded: true },
          }),
        ]
      : []),
  ]);
  return { includedCount: includedClauseIds.length, clauseCount };
}

export async function createManualStandardClause(
  tenantId: string,
  standardId: string,
  input: CreateIsoClauseInput,
) {
  const database = getDatabase();
  const standard = await database.isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }
  try {
    return await database.isoClause.create({
      data: {
        standardId,
        code: input.code,
        title: input.title,
        page: input.page,
        content: input.content || input.title,
        isIncluded: true,
      },
      select: {
        id: true,
        code: true,
        title: true,
        page: true,
        content: true,
        isIncluded: true,
      },
    });
  } catch (error) {
    if (
      typeof error === "object" &&
      error !== null &&
      "code" in error &&
      error.code === "P2002"
    ) {
      throw new HttpError(
        409,
        "DUPLICATE_CLAUSE_CODE",
        "Ya existe ese numeral en la norma",
      );
    }
    throw error;
  }
}

export async function getStandardClause(
  tenantId: string,
  standardId: string,
  clauseId: string,
) {
  const clause = await getDatabase().isoClause.findFirst({
    where: {
      id: clauseId,
      standardId,
      standard: { tenantId, archivedAt: null },
    },
  });
  if (!clause) {
    throw new HttpError(404, "CLAUSE_NOT_FOUND", "No se encontró la cláusula");
  }
  return clause;
}

export async function uploadStandardPdf(
  tenantId: string,
  standardId: string,
  file: Express.Multer.File,
) {
  ensurePdfStorageConfigured();
  if (file.buffer.subarray(0, 5).toString("ascii") !== "%PDF-") {
    throw new HttpError(415, "INVALID_PDF_FILE", "El archivo no es un PDF válido");
  }

  const database = getDatabase();
  const standard = await database.isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { id: true, pdfObjectKey: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }

  const clauses = await extractPdfClauses(file.buffer);
  const objectKey = `${tenantId}/standards/${standardId}/${randomUUID()}.pdf`;
  const fileName = basename(file.originalname)
    .replace(/[\u0000-\u001f\u007f]/gu, "_")
    .slice(0, 255);
  await savePrivatePdf(objectKey, fileName, file.buffer);

  try {
    await database.$transaction(async (transaction) => {
      const updated = await transaction.isoStandard.updateMany({
        where: { id: standardId, tenantId, archivedAt: null },
        data: {
          pdfObjectKey: objectKey,
          pdfFileName: fileName,
          pdfUploadedAt: new Date(),
        },
      });
      if (updated.count === 0) {
        throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
      }

      await transaction.isoClause.deleteMany({ where: { standardId } });
      await transaction.isoClause.createMany({
        data: clauses.map((clause) => {
          const now = new Date();
          return {
            id: randomUUID(),
            standardId,
            ...clause,
            isIncluded: true,
            createdAt: now,
            updatedAt: now,
          };
        }),
      });
    });
  } catch (error) {
    try {
      await removePrivatePdf(objectKey);
    } catch (cleanupError) {
      logger.error("No se pudo limpiar el PDF tras fallar su registro", {
        tenantId,
        standardId,
        error: cleanupError instanceof Error ? cleanupError.name : "UnknownError",
      });
    }
    throw error;
  }

  if (standard.pdfObjectKey) {
    try {
      await removePrivatePdf(standard.pdfObjectKey);
    } catch (error) {
      logger.error("No se pudo eliminar el PDF anterior de la norma", {
        tenantId,
        standardId,
        error: error instanceof Error ? error.name : "UnknownError",
      });
    }
  }

  return {
    fileName,
    clauseCount: clauses.length,
    uploadedAt: new Date().toISOString(),
  };
}

export async function readStandardPdf(
  tenantId: string,
  standardId: string,
) {
  const standard = await getDatabase().isoStandard.findFirst({
    where: { id: standardId, tenantId, archivedAt: null },
    select: { pdfObjectKey: true, pdfFileName: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }
  if (!standard.pdfObjectKey || !standard.pdfFileName) {
    throw new HttpError(404, "PDF_NOT_FOUND", "Esta norma todavía no tiene un PDF");
  }

  return {
    fileName: standard.pdfFileName,
    content: await readPrivatePdf(standard.pdfObjectKey),
  };
}

export async function createStandard(
  tenantId: string,
  input: CreateStandardInput,
) {
  try {
    return await getDatabase().isoStandard.create({
      data: { ...input, tenantId },
      select: standardPublicFields,
    });
  } catch (error) {
    throwOnDuplicateCode(error);
  }
}

export async function updateStandard(
  tenantId: string,
  id: string,
  input: UpdateStandardInput,
) {
  const database = getDatabase();
  try {
    const data: Prisma.IsoStandardUpdateManyMutationInput = {};
    if (input.code !== undefined) data.code = input.code;
    if (input.name !== undefined) data.name = input.name;
    if (input.version !== undefined) data.version = input.version;
    if (input.description !== undefined) data.description = input.description;
    if (input.isActive !== undefined) data.isActive = input.isActive;

    const result = await database.isoStandard.updateMany({
      where: { id, tenantId, archivedAt: null },
      data,
    });
    if (result.count === 0) {
      throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
    }

    return await database.isoStandard.findFirstOrThrow({
      where: { id, tenantId, archivedAt: null },
      select: standardPublicFields,
    });
  } catch (error) {
    throwOnDuplicateCode(error);
  }
}

export async function archiveStandard(tenantId: string, id: string): Promise<void> {
  const database = getDatabase();
  const standard = await database.isoStandard.findFirst({
    where: { id, tenantId, archivedAt: null },
    select: { pdfObjectKey: true },
  });
  if (!standard) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }

  const result = await database.isoStandard.updateMany({
    where: { id, tenantId, archivedAt: null },
    data: { archivedAt: new Date() },
  });
  if (result.count === 0) {
    throw new HttpError(404, "STANDARD_NOT_FOUND", "No se encontró la norma");
  }
  if (standard.pdfObjectKey) {
    try {
      await removePrivatePdf(standard.pdfObjectKey);
    } catch (error) {
      logger.error("No se pudo eliminar el PDF de la norma archivada", {
        tenantId,
        standardId: id,
        error: error instanceof Error ? error.name : "UnknownError",
      });
    }
  }
}
