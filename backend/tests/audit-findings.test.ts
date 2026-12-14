import assert from "node:assert/strict";
import test from "node:test";
import {
  createAuditQuestionTemplateSchema,
  createAuditFindingSchema,
  updateAuditSchema,
  updateAuditFindingSchema,
} from "../src/modules/audits/audits.schemas.js";

test("audit findings require an allowed classification and objective evidence", () => {
  const parsed = createAuditFindingSchema.safeParse({
    itemId: null,
    type: "NC",
    title: "Control documental",
    description: "No se encontró evidencia de aprobación.",
    requirement: "ISO 9001, cláusula 7.5",
    evidence: "Se revisaron cinco registros del último periodo.",
  });

  assert.equal(parsed.success, true);
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: null,
      type: "OTHER",
      title: "Control",
      description: "Falta verificar.",
      evidence: "Sin evidencia.",
    }).success,
    false,
  );
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: null,
      type: "NC",
      title: "Control",
      description: "Falta verificar.",
      evidence: "No",
    }).success,
    false,
  );
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: null,
      type: "OBS",
      title: "Seguimiento de indicadores",
      description: "Se identificó una desviación puntual.",
      evidence: "Se revisó el tablero de indicadores de octubre.",
    }).success,
    true,
  );
});

test("audit finding updates reject empty and malformed payloads", () => {
  assert.equal(updateAuditFindingSchema.safeParse({}).success, false);
  assert.equal(
    updateAuditFindingSchema.safeParse({ itemId: "not-a-uuid" }).success,
    false,
  );
  assert.equal(
    updateAuditFindingSchema.safeParse({ type: "OM" }).success,
    true,
  );
});

test("pre-audit questions require a process and a clause from the selected standard", () => {
  const validTemplate = {
    companyId: "11111111-1111-4111-8111-111111111111",
    standardId: "22222222-2222-4222-8222-222222222222",
    processId: "33333333-3333-4333-8333-333333333333",
    clauseId: "44444444-4444-4444-8444-444444444444",
    prompt: "¿Cómo se controlan las versiones de los documentos?",
  };
  assert.equal(createAuditQuestionTemplateSchema.safeParse(validTemplate).success, true);
  assert.equal(
    createAuditQuestionTemplateSchema.safeParse({
      ...validTemplate,
      clauseId: undefined,
    }).success,
    false,
  );
});

test("audit lifecycle includes a separate final-analysis stage", () => {
  assert.equal(
    updateAuditSchema.safeParse({ status: "IN_REVIEW" }).success,
    true,
  );
});
