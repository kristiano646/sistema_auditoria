import { randomUUID } from "node:crypto";
import { basename } from "node:path";
import type { Prisma } from "../../generated/prisma/client.js";
import { getDatabase } from "../../shared/database.js";
import { HttpError } from "../../shared/http-error.js";
import { logger } from "../../shared/logger.js";
import {
  ensurePrivateStorageConfigured,
  readPrivateFile,
  removePrivateFile,
  savePrivateFile,
} from "../standards/file-storage.service.js";
import {
  getCompanyDocumentContentType,
  hasValidCompanyDocumentSignature,
} from "./file-validation.js";
import type {
  CreateCompanyDocumentInput,
  UpdateCompanyDocumentInput,
} from "./documents.schemas.js";

const companyDocumentPublicFields = {
  id: true,
  title: true,
  category: true,
  fileName: true,
  contentType: true,
  fileSize: true,
  sortOrder: true,
  createdAt: true,
  updatedAt: true,
} satisfies Prisma.CompanyDocumentSelect;

async function requireCompany(tenantId: string, companyId: string) {
  const company = await getDatabase().company.findFirst({
    where: { id: companyId, tenantId, archivedAt: null },
    select: { id: true },
  });
  if (!company) {
    throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontró la empresa");
  }
}

export async function listCompanyDocuments(
  tenantId: string,
  companyId: string,
) {
  await requireCompany(tenantId, companyId);
  return getDatabase().companyDocument.findMany({
    where: { tenantId, companyId },
    select: companyDocumentPublicFields,
    orderBy: [{ sortOrder: "asc" }, { category: "asc" }, { title: "asc" }],
  });
}

export async function uploadCompanyDocument(
  tenantId: string,
  companyId: string,
  input: CreateCompanyDocumentInput,
  file: Express.Multer.File,
) {
  ensurePrivateStorageConfigured();
  const contentType = getCompanyDocumentContentType(file.originalname);
  if (!contentType || !hasValidCompanyDocumentSignature(contentType, file.buffer)) {
    throw new HttpError(
      415,
      "INVALID_DOCUMENT_FILE",
      "El contenido no coincide con un PDF, DOCX, XLSX o imagen válida",
    );
  }
  await requireCompany(tenantId, companyId);

  const database = getDatabase();
  const order =
    input.sortOrder ??
    ((await database.companyDocument.aggregate({
      where: { tenantId, companyId },
      _max: { sortOrder: true },
    }))._max.sortOrder ?? -1) + 1;
  const fileName = basename(file.originalname.replace(/\\/gu, "/"))
    .replace(/[\u0000-\u001f\u007f]/gu, "_")
    .slice(0, 255);
  const objectKey = `${tenantId}/company-documents/${companyId}/${randomUUID()}`;
  await savePrivateFile(objectKey, fileName, contentType, file.buffer);

  try {
    return await database.companyDocument.create({
      data: {
        tenantId,
        companyId,
        title: input.title,
        category: input.category,
        fileName,
        contentType,
        objectKey,
        fileSize: file.size,
        sortOrder: order,
      },
      select: companyDocumentPublicFields,
    });
  } catch (error) {
    try {
      await removePrivateFile(objectKey);
    } catch (cleanupError) {
      logger.error("No se pudo limpiar el archivo tras fallar su registro", {
        tenantId,
        companyId,
        error:
          cleanupError instanceof Error ? cleanupError.name : "UnknownError",
      });
    }
    throw error;
  }
}

export async function updateCompanyDocument(
  tenantId: string,
  companyId: string,
  documentId: string,
  input: UpdateCompanyDocumentInput,
) {
  const data: Prisma.CompanyDocumentUpdateManyMutationInput = {};
  if (input.title !== undefined) data.title = input.title;
  if (input.category !== undefined) data.category = input.category;
  if (input.sortOrder !== undefined) data.sortOrder = input.sortOrder;

  const database = getDatabase();
  const updated = await database.companyDocument.updateMany({
    where: { id: documentId, tenantId, companyId },
    data,
  });
  if (updated.count === 0) {
    throw new HttpError(404, "DOCUMENT_NOT_FOUND", "No se encontró el documento");
  }

  return database.companyDocument.findFirstOrThrow({
    where: { id: documentId, tenantId, companyId },
    select: companyDocumentPublicFields,
  });
}

export async function reorderCompanyDocuments(
  tenantId: string,
  companyId: string,
  documentIds: string[],
) {
  const database = getDatabase();
  await database.$transaction(async (transaction) => {
    const company = await transaction.company.findFirst({
      where: { id: companyId, tenantId, archivedAt: null },
      select: { id: true },
    });
    if (!company) {
      throw new HttpError(404, "COMPANY_NOT_FOUND", "No se encontró la empresa");
    }

    const [companyDocumentCount, documents] = await Promise.all([
      transaction.companyDocument.count({ where: { tenantId, companyId } }),
      transaction.companyDocument.findMany({
        where: { id: { in: documentIds }, tenantId, companyId },
        select: { id: true },
      }),
    ]);
    if (
      documents.length !== documentIds.length ||
      companyDocumentCount !== documentIds.length
    ) {
      throw new HttpError(
        400,
        "INVALID_DOCUMENT_ORDER",
        "La lista debe incluir todos los documentos de la empresa",
      );
    }

    await Promise.all(
      documentIds.map((id, sortOrder) =>
        transaction.companyDocument.updateMany({
          where: { id, tenantId, companyId },
          data: { sortOrder },
        }),
      ),
    );
  });
}

export async function readCompanyDocument(
  tenantId: string,
  companyId: string,
  documentId: string,
) {
  const document = await getDatabase().companyDocument.findFirst({
    where: { id: documentId, tenantId, companyId },
    select: {
      fileName: true,
      contentType: true,
      objectKey: true,
    },
  });
  if (!document) {
    throw new HttpError(404, "DOCUMENT_NOT_FOUND", "No se encontró el documento");
  }

  return {
    ...document,
    content: await readPrivateFile(document.objectKey),
  };
}

export async function deleteCompanyDocument(
  tenantId: string,
  companyId: string,
  documentId: string,
): Promise<void> {
  const database = getDatabase();
  const document = await database.companyDocument.findFirst({
    where: { id: documentId, tenantId, companyId },
    select: { objectKey: true },
  });
  if (!document) {
    throw new HttpError(404, "DOCUMENT_NOT_FOUND", "No se encontró el documento");
  }

  await database.companyDocument.deleteMany({
    where: { id: documentId, tenantId, companyId },
  });
  try {
    await removePrivateFile(document.objectKey);
  } catch (error) {
    logger.error("No se pudo eliminar el archivo privado de la empresa", {
      tenantId,
      companyId,
      documentId,
      error: error instanceof Error ? error.name : "UnknownError",
    });
  }
}
