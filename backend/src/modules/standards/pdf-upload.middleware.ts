import multer from "multer";
import type { RequestHandler } from "express";
import { HttpError } from "../../shared/http-error.js";

const maximumPdfSize = 20 * 1024 * 1024;
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: maximumPdfSize, files: 1 },
  fileFilter: (_req, file, callback) => {
    if (
      file.mimetype !== "application/pdf" &&
      file.mimetype !== "application/octet-stream"
    ) {
      callback(new HttpError(415, "INVALID_PDF_FILE", "El archivo debe ser un PDF"));
      return;
    }
    callback(null, true);
  },
});

export const receiveStandardPdf: RequestHandler = (req, res, next) => {
  upload.single("pdf")(req, res, (error: unknown) => {
    if (
      error instanceof multer.MulterError &&
      error.code === "LIMIT_FILE_SIZE"
    ) {
      next(
        new HttpError(
          413,
          "PDF_TOO_LARGE",
          `El PDF no puede superar ${maximumPdfSize / (1024 * 1024)} MB`,
        ),
      );
      return;
    }
    next(error);
  });
};
