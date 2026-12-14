import multer from "multer";
import type { RequestHandler } from "express";
import { HttpError } from "../../shared/http-error.js";
import { getCompanyDocumentContentType } from "./file-validation.js";

const maximumDocumentSize = 20 * 1024 * 1024;
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: maximumDocumentSize, files: 1 },
  fileFilter: (_req, file, callback) => {
    if (!getCompanyDocumentContentType(file.originalname)) {
      callback(
        new HttpError(
          415,
          "INVALID_DOCUMENT_FILE",
          "El formato debe ser PDF, DOCX, XLSX, PNG, JPG o WEBP",
        ),
      );
      return;
    }
    callback(null, true);
  },
});

export const receiveCompanyDocument: RequestHandler = (req, res, next) => {
  upload.single("file")(req, res, (error: unknown) => {
    if (
      error instanceof multer.MulterError &&
      error.code === "LIMIT_FILE_SIZE"
    ) {
      next(
        new HttpError(
          413,
          "DOCUMENT_TOO_LARGE",
          `El archivo no puede superar ${maximumDocumentSize / (1024 * 1024)} MB`,
        ),
      );
      return;
    }
    next(error);
  });
};
