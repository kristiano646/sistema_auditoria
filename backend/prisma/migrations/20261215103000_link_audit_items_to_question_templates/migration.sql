ALTER TABLE "AuditItem"
ADD COLUMN "questionTemplateId" UUID;

ALTER TABLE "AuditItem"
ADD CONSTRAINT "AuditItem_questionTemplateId_fkey"
FOREIGN KEY ("questionTemplateId") REFERENCES "AuditQuestionTemplate"("id")
ON DELETE SET NULL ON UPDATE CASCADE;

CREATE INDEX "AuditItem_questionTemplateId_idx"
ON "AuditItem"("questionTemplateId");

WITH possible_matches AS (
  SELECT
    item."id" AS item_id,
    template."id" AS template_id,
    template."clauseId" IS NOT DISTINCT FROM item."selectedClauseId" AS clause_matches
  FROM "AuditItem" AS item
  JOIN "Audit" AS audit ON audit."id" = item."auditId"
  JOIN "AuditQuestionTemplate" AS template
    ON template."tenantId" = audit."tenantId"
    AND template."companyId" = audit."companyId"
    AND template."standardId" = audit."standardId"
    AND template."processId" = item."processId"
    AND template."prompt" = item."prompt"
  WHERE item."source" = 'PREPARED'
    AND item."processId" IS NOT NULL
),
resolved_matches AS (
  SELECT
    item_id,
    CASE
      WHEN COUNT(*) FILTER (WHERE clause_matches) = 1
        THEN (MIN(template_id::text) FILTER (WHERE clause_matches))::uuid
      WHEN COUNT(*) = 1
        THEN MIN(template_id::text)::uuid
      ELSE NULL
    END AS template_id
  FROM possible_matches
  GROUP BY item_id
)
UPDATE "AuditItem" AS item
SET "questionTemplateId" = resolved.template_id
FROM resolved_matches AS resolved
WHERE item."id" = resolved.item_id
  AND resolved.template_id IS NOT NULL;
