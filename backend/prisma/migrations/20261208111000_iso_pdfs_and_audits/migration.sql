-- CreateEnum
CREATE TYPE "AuditStatus" AS ENUM ('DRAFT', 'IN_PROGRESS', 'COMPLETED');

-- CreateEnum
CREATE TYPE "AuditItemStatus" AS ENUM ('PENDING', 'COMPLIANT', 'NON_COMPLIANT', 'NOT_APPLICABLE');

-- AlterTable
ALTER TABLE "IsoStandard"
ADD COLUMN "pdfObjectKey" VARCHAR(500),
ADD COLUMN "pdfFileName" VARCHAR(255),
ADD COLUMN "pdfUploadedAt" TIMESTAMP(3);

-- CreateTable
CREATE TABLE "IsoClause" (
    "id" UUID NOT NULL,
    "standardId" UUID NOT NULL,
    "code" VARCHAR(80) NOT NULL,
    "title" VARCHAR(400) NOT NULL,
    "page" INTEGER NOT NULL,
    "content" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "IsoClause_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Audit" (
    "id" UUID NOT NULL,
    "tenantId" UUID NOT NULL,
    "companyId" UUID NOT NULL,
    "standardId" UUID NOT NULL,
    "name" VARCHAR(160) NOT NULL,
    "scheduledAt" TIMESTAMP(3),
    "status" "AuditStatus" NOT NULL DEFAULT 'DRAFT',
    "archivedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Audit_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AuditItem" (
    "id" UUID NOT NULL,
    "auditId" UUID NOT NULL,
    "prompt" VARCHAR(1000) NOT NULL,
    "selectedClauseId" UUID,
    "suggestedClauseId" UUID,
    "matchScore" DOUBLE PRECISION,
    "status" "AuditItemStatus" NOT NULL DEFAULT 'PENDING',
    "notes" VARCHAR(2000),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AuditItem_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "IsoClause_standardId_code_key" ON "IsoClause"("standardId", "code");

-- CreateIndex
CREATE INDEX "IsoClause_standardId_page_idx" ON "IsoClause"("standardId", "page");

-- CreateIndex
CREATE INDEX "Audit_tenantId_scheduledAt_idx" ON "Audit"("tenantId", "scheduledAt");

-- CreateIndex
CREATE INDEX "Audit_tenantId_status_idx" ON "Audit"("tenantId", "status");

-- CreateIndex
CREATE INDEX "AuditItem_auditId_createdAt_idx" ON "AuditItem"("auditId", "createdAt");

-- AddForeignKey
ALTER TABLE "IsoClause" ADD CONSTRAINT "IsoClause_standardId_fkey" FOREIGN KEY ("standardId") REFERENCES "IsoStandard"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Audit" ADD CONSTRAINT "Audit_tenantId_fkey" FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Audit" ADD CONSTRAINT "Audit_companyId_fkey" FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Audit" ADD CONSTRAINT "Audit_standardId_fkey" FOREIGN KEY ("standardId") REFERENCES "IsoStandard"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AuditItem" ADD CONSTRAINT "AuditItem_auditId_fkey" FOREIGN KEY ("auditId") REFERENCES "Audit"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AuditItem" ADD CONSTRAINT "AuditItem_selectedClauseId_fkey" FOREIGN KEY ("selectedClauseId") REFERENCES "IsoClause"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AuditItem" ADD CONSTRAINT "AuditItem_suggestedClauseId_fkey" FOREIGN KEY ("suggestedClauseId") REFERENCES "IsoClause"("id") ON DELETE SET NULL ON UPDATE CASCADE;
