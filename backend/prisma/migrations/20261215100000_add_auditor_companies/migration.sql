CREATE TYPE "CompanyType" AS ENUM ('AUDITEE', 'AUDITOR');

ALTER TABLE "Company"
ADD COLUMN "companyType" "CompanyType" NOT NULL DEFAULT 'AUDITEE',
ADD COLUMN "primaryColor" VARCHAR(7),
ADD COLUMN "accentColor" VARCHAR(7);

ALTER TABLE "Audit"
ADD COLUMN "auditorCompanyId" UUID;

ALTER TABLE "Audit"
ADD CONSTRAINT "Audit_auditorCompanyId_fkey"
FOREIGN KEY ("auditorCompanyId") REFERENCES "Company"("id")
ON DELETE RESTRICT ON UPDATE CASCADE;

CREATE INDEX "Audit_tenantId_auditorCompanyId_idx"
ON "Audit"("tenantId", "auditorCompanyId");
