CREATE TYPE "AuditFindingType" AS ENUM ('NC', 'CON', 'OM');

ALTER TABLE "Audit"
ADD COLUMN "findingSequence" INTEGER NOT NULL DEFAULT 0;

CREATE TABLE "AuditFinding" (
    "id" UUID NOT NULL,
    "auditId" UUID NOT NULL,
    "itemId" UUID,
    "number" INTEGER NOT NULL,
    "type" "AuditFindingType" NOT NULL,
    "title" VARCHAR(200) NOT NULL,
    "description" TEXT NOT NULL,
    "requirement" TEXT,
    "evidence" TEXT NOT NULL,
    "actionPlan" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AuditFinding_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "AuditFinding_auditId_number_key"
ON "AuditFinding"("auditId", "number");
CREATE INDEX "AuditFinding_auditId_type_number_idx"
ON "AuditFinding"("auditId", "type", "number");

ALTER TABLE "AuditFinding"
ADD CONSTRAINT "AuditFinding_auditId_fkey"
FOREIGN KEY ("auditId") REFERENCES "Audit"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "AuditFinding"
ADD CONSTRAINT "AuditFinding_itemId_fkey"
FOREIGN KEY ("itemId") REFERENCES "AuditItem"("id")
ON DELETE SET NULL ON UPDATE CASCADE;
