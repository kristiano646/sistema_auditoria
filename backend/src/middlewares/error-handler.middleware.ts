import type { ErrorRequestHandler } from "express";
import { env } from "../config/env.js";
import { HttpError } from "../shared/http-error.js";
import { logger } from "../shared/logger.js";

function getInternalErrorDetails(error: unknown): Record<string, string> {
  if (typeof error !== "object" || error === null) {
    return { internalErrorType: typeof error };
  }

  const details: Record<string, string> = {};
  if ("name" in error && typeof error.name === "string") {
    details.internalErrorName = error.name;
  }
  if ("code" in error && typeof error.code === "string") {
    details.internalErrorCode = error.code;
  }
  return details;
}

export const errorHandler: ErrorRequestHandler = (error: unknown, req, res, _next) => {
  const rawStatus =
    typeof error === "object" && error !== null && "status" in error && typeof error.status === "number"
      ? error.status
      : 500;
  const status =
    error instanceof HttpError
      ? error.status
      : rawStatus >= 400 && rawStatus < 500
        ? rawStatus
        : 500;
  const isClientError = status >= 400 && status < 500;

  logger[isClientError ? "warn" : "error"]("Error al procesar solicitud", {
    requestId: res.locals.requestId,
    method: req.method,
    path: req.originalUrl,
    statusCode: status,
    errorCode:
      error instanceof HttpError
        ? error.code
        : isClientError
          ? "INVALID_REQUEST"
          : "UNEXPECTED_ERROR",
    ...(isClientError ? {} : getInternalErrorDetails(error)),
  });

  res.status(status).json({
    error: {
      code: error instanceof HttpError
        ? error.code
        : isClientError
          ? "INVALID_REQUEST"
          : "INTERNAL_SERVER_ERROR",
      message: error instanceof HttpError
        ? error.publicMessage
        : isClientError
          ? "La solicitud no es valida"
          : "Ocurrio un error interno",
      requestId: res.locals.requestId,
      ...(env.NODE_ENV === "development" && !isClientError
        ? { internal: getInternalErrorDetails(error) }
        : {}),
    },
  });
};
