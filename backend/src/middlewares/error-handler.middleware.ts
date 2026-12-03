import type { ErrorRequestHandler } from "express";
import { HttpError } from "../shared/http-error.js";
import { logger } from "../shared/logger.js";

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
    },
  });
};
