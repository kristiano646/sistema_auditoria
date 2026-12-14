CREATE TABLE "CompanyDocument" (
    "id" UUID NOT NULL,
    "tenantId" UUID NOT NULL,
    "companyId" UUID NOT NULL,
    "title" VARCHAR(160) NOT NULL,
    "category" VARCHAR(100) NOT NULL,
    "fileName" VARCHAR(255) NOT NULL,
    "contentType" VARCHAR(120) NOT NULL,
    "objectKey" VARCHAR(500) NOT NULL,
    "fileSize" INTEGER NOT NULL,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "CompanyDocument_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "CompanyDocument_tenantId_companyId_sortOrder_idx"
ON "CompanyDocument"("tenantId", "companyId", "sortOrder");

CREATE INDEX "CompanyDocument_tenantId_companyId_category_idx"
ON "CompanyDocument"("tenantId", "companyId", "category");

ALTER TABLE "CompanyDocument"
ADD CONSTRAINT "CompanyDocument_tenantId_fkey"
FOREIGN KEY ("tenantId") REFERENCES "Tenant"("id")
ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "CompanyDocument"
ADD CONSTRAINT "CompanyDocument_companyId_fkey"
FOREIGN KEY ("companyId") REFERENCES "Company"("id")
ON DELETE RESTRICT ON UPDATE CASCADE;
