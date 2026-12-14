import {
  DeleteObjectCommand,
  GetObjectCommand,
  PutObjectCommand,
  S3Client,
} from "@aws-sdk/client-s3";
import { mkdir, readFile, rm, writeFile } from "node:fs/promises";
import { dirname, resolve, sep } from "node:path";
import { env } from "../../config/env.js";
import { HttpError } from "../../shared/http-error.js";

let s3Client: S3Client | undefined;

function getS3Config() {
  if (!env.S3_BUCKET || !env.S3_ACCESS_KEY_ID || !env.S3_SECRET_ACCESS_KEY) {
    throw new HttpError(
      503,
      "PRIVATE_FILE_STORAGE_NOT_CONFIGURED",
      "El almacenamiento privado de archivos no está configurado",
    );
  }

  return {
    bucket: env.S3_BUCKET,
    client:
      s3Client ??
      (s3Client = new S3Client({
        region: env.S3_REGION,
        ...(env.S3_ENDPOINT ? { endpoint: env.S3_ENDPOINT } : {}),
        forcePathStyle: env.S3_FORCE_PATH_STYLE,
        credentials: {
          accessKeyId: env.S3_ACCESS_KEY_ID,
          secretAccessKey: env.S3_SECRET_ACCESS_KEY,
        },
      })),
  };
}

function getLocalPath(key: string): string {
  const root = resolve(env.ISO_PDF_LOCAL_DIRECTORY);
  const target = resolve(root, key);
  if (!target.startsWith(`${root}${sep}`)) {
    throw new Error("Invalid private PDF storage key");
  }
  return target;
}

export function ensurePrivateStorageConfigured(): void {
  if (env.ISO_PDF_STORAGE === "s3") {
    getS3Config();
  }
}

export const ensurePdfStorageConfigured = ensurePrivateStorageConfigured;

export function buildAttachmentDisposition(fileName: string): string {
  const fallbackName = fileName
    .replace(/[^\x20-\x7e]/gu, "_")
    .replace(/["\\]/gu, "_");
  const encodedName = encodeURIComponent(fileName).replace(
    /[!'()*]/gu,
    (character) => `%${character.charCodeAt(0).toString(16).toUpperCase()}`,
  );
  return `attachment; filename="${fallbackName}"; filename*=UTF-8''${encodedName}`;
}

export async function savePrivatePdf(
  key: string,
  fileName: string,
  content: Buffer,
): Promise<void> {
  await savePrivateFile(key, fileName, "application/pdf", content);
}

export async function savePrivateFile(
  key: string,
  fileName: string,
  contentType: string,
  content: Buffer,
): Promise<void> {
  if (env.ISO_PDF_STORAGE === "s3") {
    const { bucket, client } = getS3Config();
    await client.send(
      new PutObjectCommand({
        Bucket: bucket,
        Key: key,
        Body: content,
        ContentLength: content.byteLength,
        ContentType: contentType,
        ContentDisposition: buildAttachmentDisposition(fileName),
      }),
    );
    return;
  }

  const filePath = getLocalPath(key);
  await mkdir(dirname(filePath), { recursive: true });
  await writeFile(filePath, content, { flag: "wx" });
}

export async function readPrivatePdf(key: string): Promise<Buffer> {
  return readPrivateObject(
    key,
    "PDF_NOT_FOUND",
    "No se encontró el PDF de la norma",
  );
}

export async function readPrivateFile(key: string): Promise<Buffer> {
  return readPrivateObject(
    key,
    "PRIVATE_FILE_NOT_FOUND",
    "No se encontró el archivo",
  );
}

async function readPrivateObject(
  key: string,
  errorCode: string,
  message: string,
): Promise<Buffer> {
  if (env.ISO_PDF_STORAGE === "s3") {
    const { bucket, client } = getS3Config();
    const result = await client.send(
      new GetObjectCommand({ Bucket: bucket, Key: key }),
    );
    if (!result.Body) {
      throw new HttpError(404, errorCode, message);
    }
    return Buffer.from(await result.Body.transformToByteArray());
  }

  try {
    return await readFile(getLocalPath(key));
  } catch (error) {
    if (
      typeof error === "object" &&
      error !== null &&
      "code" in error &&
      error.code === "ENOENT"
    ) {
      throw new HttpError(404, errorCode, message);
    }
    throw error;
  }
}

export async function removePrivatePdf(key: string): Promise<void> {
  await removePrivateFile(key);
}

export async function removePrivateFile(key: string): Promise<void> {
  if (env.ISO_PDF_STORAGE === "s3") {
    const { bucket, client } = getS3Config();
    await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: key }));
    return;
  }

  await rm(getLocalPath(key), { force: true });
}
