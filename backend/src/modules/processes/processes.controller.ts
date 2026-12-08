import type { RequestHandler } from "express";
import { getTenantContext } from "../../shared/auth-context.js";
import { HttpError } from "../../shared/http-error.js";
import {
  createProcess,
  archiveProcess,
  listProcesses,
  updateProcess,
} from "./processes.service.js";
import {
  createProcessSchema,
  processCompanyIdSchema,
  processIdSchema,
  processSearchSchema,
  updateProcessSchema,
} from "./processes.schemas.js";

function parsePathId(
  value: unknown,
  schema: typeof processIdSchema,
  name: string,
) {
  const parsed = schema.safeParse(value);
  if (!parsed.success) {
    throw new HttpError(400, "INVALID_PROCESS_ID", `El identificador de ${name} no es válido`);
  }
  return parsed.data;
}

export const listProcessesController: RequestHandler = async (req, res) => {
  const companyId = parsePathId(
    req.params.companyId,
    processCompanyIdSchema,
    "empresa",
  );
  const search = processSearchSchema.safeParse(req.query.search);
  if (!search.success) {
    throw new HttpError(400, "INVALID_SEARCH", "El filtro de búsqueda no es válido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    processes: await listProcesses(tenantId, companyId, search.data),
  });
};

export const createProcessController: RequestHandler = async (req, res) => {
  const companyId = parsePathId(
    req.params.companyId,
    processCompanyIdSchema,
    "empresa",
  );
  const input = createProcessSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_PROCESS", "Revisa los datos del proceso");
  }

  const { tenantId } = getTenantContext(res.locals);
  const process = await createProcess(tenantId, companyId, input.data);
  res.status(201).json({ process });
};

export const updateProcessController: RequestHandler = async (req, res) => {
  const companyId = parsePathId(
    req.params.companyId,
    processCompanyIdSchema,
    "empresa",
  );
  const processId = parsePathId(req.params.processId, processIdSchema, "proceso");
  const input = updateProcessSchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_PROCESS", "Revisa los datos del proceso");
  }

  const { tenantId } = getTenantContext(res.locals);
  const process = await updateProcess(
    tenantId,
    companyId,
    processId,
    input.data,
  );
  res.status(200).json({ process });
};

export const archiveProcessController: RequestHandler = async (req, res) => {
  const companyId = parsePathId(
    req.params.companyId,
    processCompanyIdSchema,
    "empresa",
  );
  const processId = parsePathId(req.params.processId, processIdSchema, "proceso");

  const { tenantId } = getTenantContext(res.locals);
  await archiveProcess(tenantId, companyId, processId);
  res.status(204).end();
};
