import type { RequestHandler } from "express";
import { HttpError } from "../../shared/http-error.js";
import { getTenantContext } from "../../shared/auth-context.js";
import {
  companyIdSchema,
  companySearchSchema,
  companyTypeSchema,
  createCompanySchema,
  updateCompanySchema,
} from "./companies.schemas.js";
import {
  archiveCompany,
  createCompany,
  listCompanies,
  updateCompany,
} from "./companies.service.js";

export const listCompaniesController: RequestHandler = async (req, res) => {
  const search = companySearchSchema.safeParse(req.query.search);
  const companyType = companyTypeSchema.safeParse(req.query.companyType);
  if (!search.success || !companyType.success) {
    throw new HttpError(400, "INVALID_SEARCH", "El filtro de busqueda no es valido");
  }

  const { tenantId } = getTenantContext(res.locals);
  res.status(200).json({
    companies: await listCompanies(tenantId, search.data, companyType.data),
  });
};

export const createCompanyController: RequestHandler = async (req, res) => {
  const input = createCompanySchema.safeParse(req.body);
  if (!input.success) {
    throw new HttpError(400, "INVALID_COMPANY", "Revisa los datos de la empresa");
  }

  const { tenantId } = getTenantContext(res.locals);
  const company = await createCompany(tenantId, input.data);
  res.status(201).json({ company });
};

export const updateCompanyController: RequestHandler = async (req, res) => {
  const id = companyIdSchema.safeParse(req.params.id);
  const input = updateCompanySchema.safeParse(req.body);
  if (!id.success || !input.success) {
    throw new HttpError(400, "INVALID_COMPANY", "Revisa los datos de la empresa");
  }

  const { tenantId } = getTenantContext(res.locals);
  const company = await updateCompany(tenantId, id.data, input.data);
  res.status(200).json({ company });
};

export const archiveCompanyController: RequestHandler = async (req, res) => {
  const id = companyIdSchema.safeParse(req.params.id);
  if (!id.success) {
    throw new HttpError(400, "INVALID_COMPANY_ID", "El identificador de empresa no es valido");
  }

  const { tenantId } = getTenantContext(res.locals);
  await archiveCompany(tenantId, id.data);
  res.status(204).end();
};
