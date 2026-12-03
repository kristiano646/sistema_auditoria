import cors from "cors";
import express from "express";
import helmet from "helmet";
import { env } from "./config/env.js";
import { errorHandler } from "./middlewares/error-handler.middleware.js";
import { notFoundHandler } from "./middlewares/not-found.middleware.js";
import { requestLogger } from "./middlewares/request-logger.middleware.js";
import { apiRoutes } from "./routes/api.routes.js";

export const app = express();

app.disable("x-powered-by");
app.use(helmet());
app.use(
  cors({
    origin: (origin, callback) => {
      callback(null, !origin || env.corsOrigins.includes(origin));
    },
    allowedHeaders: ["Authorization", "Content-Type", "X-Tenant-Id"],
  }),
);
app.use(requestLogger);
app.use(express.json({ limit: "1mb" }));
app.use("/api/v1", apiRoutes);
app.use(notFoundHandler);
app.use(errorHandler);
