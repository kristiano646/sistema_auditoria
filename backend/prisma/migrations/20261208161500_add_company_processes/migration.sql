CREATE TYPE "ProcessStatus" AS ENUM ('DRAFT', 'ACTIVE', 'INACTIVE');

CREATE TABLE "Process" (
    "id" UUID NOT NULL,
    "tenantId" UUID NOT NULL,
    "companyId" UUID NOT NULL,
    "code" VARCHAR(60) NOT NULL,
    "name" VARCHAR(160) NOT NULL,
    "classification" VARCHAR(100) NOT NULL,
    "objective" TEXT,
    "responsible" VARCHAR(160),
    "scope" TEXT,
    "inputs" TEXT,
    "outputs" TEXT,
    "activities" TEXT,
    "suppliers" TEXT,
    "customers" TEXT,
    "resources" TEXT,
    "indicators" TEXT,
    "risks" TEXT,
    "controls" TEXT,
    "observations" TEXT,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "status" "ProcessStatus" NOT NULL DEFAULT 'DRAFT',
    "archivedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Process_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "Process_tenantId_companyId_code_key"
ON "Process"("tenantId", "companyId", "code");

CREATE INDEX "Process_tenantId_companyId_status_sortOrder_idx"
ON "Process"("tenantId", "companyId", "status", "sortOrder");

CREATE INDEX "Process_tenantId_companyId_archivedAt_idx"
ON "Process"("tenantId", "companyId", "archivedAt");

ALTER TABLE "Process"
ADD CONSTRAINT "Process_tenantId_fkey"
FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id")
ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "Process"
ADD CONSTRAINT "Process_companyId_fkey"
FOREIGN KEY ("companyId") REFERENCES "Company"("id")
ON DELETE RESTRICT ON UPDATE CASCADE;
