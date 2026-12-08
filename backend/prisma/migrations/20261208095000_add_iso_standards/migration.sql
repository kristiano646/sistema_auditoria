-- CreateTable
CREATE TABLE "IsoStandard" (
    "id" UUID NOT NULL,
    "tenantId" UUID NOT NULL,
    "code" VARCHAR(40) NOT NULL,
    "name" VARCHAR(160) NOT NULL,
    "version" VARCHAR(40) NOT NULL,
    "description" VARCHAR(1000),
    "isActive" BOOLEAN NOT NULL DEFAULT true,
    "archivedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "IsoStandard_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "IsoStandard_tenantId_code_key" ON "IsoStandard"("tenantId", "code");

-- CreateIndex
CREATE INDEX "IsoStandard_tenantId_name_idx" ON "IsoStandard"("tenantId", "name");

-- CreateIndex
CREATE INDEX "IsoStandard_tenantId_archivedAt_idx" ON "IsoStandard"("tenantId", "archivedAt");

-- AddForeignKey
ALTER TABLE "IsoStandard" ADD CONSTRAINT "IsoStandard_tenantId_fkey" FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
