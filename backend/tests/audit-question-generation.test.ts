import assert from "node:assert/strict";
import test from "node:test";
import type { IsoClause } from "../src/generated/prisma/client.js";
import { buildAuditQuestionCandidates } from "../src/modules/audits/question-generation.service.js";

const clause: IsoClause = {
  id: "clause-id",
  standardId: "standard-id",
  code: "7.5",
  title: "Control de la información documentada",
  page: 18,
  content: "La organización debe controlar la información documentada.",
  createdAt: new Date(0),
  updatedAt: new Date(0),
};

const process = {
  id: "process-id",
  code: "CAL-01",
  name: "Gestión de calidad",
  classification: "Estratégico",
  department: "Calidad",
  objective: "Controlar documentos y registros",
  scope: null,
  activities: null,
  inputs: null,
  outputs: null,
  risks: null,
  controls: null,
};

test("generates process questions tied to matching ISO clauses and department", () => {
  const generated = buildAuditQuestionCandidates(
    "audit-id",
    [process],
    [clause],
  );

  assert.equal(generated.length, 1);
  assert.equal(generated[0].department, "Calidad");
  assert.equal(generated[0].selectedClauseId, clause.id);
  assert.match(generated[0].prompt, /Gestión de calidad/u);
  assert.equal(generated[0].source, "GENERATED");
});

test("does not generate a duplicate process and clause question", () => {
  const generated = buildAuditQuestionCandidates(
    "audit-id",
    [process],
    [clause],
    new Set([`${process.id}:${clause.id}`]),
  );

  assert.deepEqual(generated, []);
});
