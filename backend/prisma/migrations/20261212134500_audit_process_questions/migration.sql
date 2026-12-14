CREATE TYPE "AuditItemSource" AS ENUM ('MANUAL', 'GENERATED');

CREATE TABLE "AuditProcess" (
    "auditId" UUID NOT NULL,
    "processId" UUID NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AuditProcess_pkey" PRIMARY KEY ("auditId", "processId")
);

ALTER TABLE "Audit"
ADD COLUMN "auditorCompanyName" VARCHAR(160);

ALTER TABLE "AuditItem"
ADD COLUMN "processId" UUID,
ADD COLUMN "department" VARCHAR(120),
ADD COLUMN "source" "AuditItemSource" NOT NULL DEFAULT 'MANUAL';

ALTER TABLE "Process"
ADD COLUMN "department" VARCHAR(120);

CREATE INDEX "AuditProcess_processId_idx" ON "AuditProcess"("processId");
CREATE INDEX "AuditItem_auditId_department_createdAt_idx"
ON "AuditItem"("auditId", "department", "createdAt");

ALTER TABLE "AuditProcess"
ADD CONSTRAINT "AuditProcess_auditId_fkey"
FOREIGN KEY ("auditId") REFERENCES "Audit"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "AuditProcess"
ADD CONSTRAINT "AuditProcess_processId_fkey"
FOREIGN KEY ("processId") REFERENCES "Process"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "AuditItem"
ADD CONSTRAINT "AuditItem_processId_fkey"
FOREIGN KEY ("processId") REFERENCES "Process"("id")
ON DELETE SET NULL ON UPDATE CASCADE;
