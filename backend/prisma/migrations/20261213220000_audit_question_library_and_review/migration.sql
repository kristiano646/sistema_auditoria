ALTER TYPE "AuditStatus" ADD VALUE 'IN_REVIEW';
ALTER TYPE "AuditItemSource" ADD VALUE 'PREPARED';
ALTER TYPE "AuditFindingType" ADD VALUE 'OBS';

CREATE TABLE "AuditQuestionTemplate" (
    "id" UUID NOT NULL,
    "tenantId" UUID NOT NULL,
    "companyId" UUID NOT NULL,
    "standardId" UUID NOT NULL,
    "processId" UUID NOT NULL,
    "clauseId" UUID,
    "prompt" VARCHAR(1000) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AuditQuestionTemplate_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "AuditQuestionTemplate_tenantId_companyId_standardId_process_idx"
ON "AuditQuestionTemplate"("tenantId", "companyId", "standardId", "processId", "createdAt");
CREATE INDEX "AuditQuestionTemplate_clauseId_idx"
ON "AuditQuestionTemplate"("clauseId");

ALTER TABLE "AuditQuestionTemplate"
ADD CONSTRAINT "AuditQuestionTemplate_tenantId_fkey"
FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "AuditQuestionTemplate"
ADD CONSTRAINT "AuditQuestionTemplate_companyId_fkey"
FOREIGN KEY ("companyId") REFERENCES "Company"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "AuditQuestionTemplate"
ADD CONSTRAINT "AuditQuestionTemplate_standardId_fkey"
FOREIGN KEY ("standardId") REFERENCES "IsoStandard"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "AuditQuestionTemplate"
ADD CONSTRAINT "AuditQuestionTemplate_processId_fkey"
FOREIGN KEY ("processId") REFERENCES "Process"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "AuditQuestionTemplate"
ADD CONSTRAINT "AuditQuestionTemplate_clauseId_fkey"
FOREIGN KEY ("clauseId") REFERENCES "IsoClause"("id") ON DELETE SET NULL ON UPDATE CASCADE;
