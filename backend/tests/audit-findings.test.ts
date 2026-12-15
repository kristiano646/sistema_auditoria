import assert from "node:assert/strict";
import test from "node:test";
import {
  createAuditItemSchema,
  createAuditSchema,
  createAuditQuestionTemplateSchema,
  createAuditFindingSchema,
  updateAuditItemSchema,
  updateAuditSchema,
  updateAuditFindingSchema,
} from "../src/modules/audits/audits.schemas.js";

const auditItemId = "11111111-1111-4111-8111-111111111111";

test("audit questions accept auditor responses and all review classifications", () => {
  assert.equal(
    createAuditItemSchema.safeParse({
      prompt: "¿Se controla la información documentada?",
      response: "El procedimiento está aprobado y vigente.",
    }).success,
    true,
  );
  for (const status of [
    "PENDING",
    "COMPLIANT",
    "NON_COMPLIANT",
    "OBSERVATION",
    "IMPROVEMENT_OPPORTUNITY",
    "NOT_APPLICABLE",
  ]) {
    assert.equal(
      updateAuditItemSchema.safeParse({ status }).success,
      true,
      `status ${status} should be accepted`,
    );
  }
  assert.equal(
    updateAuditItemSchema.safeParse({ response: "x".repeat(6001) }).success,
    false,
  );
});

test("audit findings require an allowed classification and objective evidence", () => {
  const parsed = createAuditFindingSchema.safeParse({
    itemId: auditItemId,
    type: "NC",
    title: "Control documental",
    description: "No se encontró evidencia de aprobación.",
    requirement: "ISO 9001, cláusula 7.5",
    evidence: "Se revisaron cinco registros del último periodo.",
  });

  assert.equal(parsed.success, true);
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: auditItemId,
      type: "OTHER",
      title: "Control",
      description: "Falta verificar.",
      evidence: "Sin evidencia.",
    }).success,
    false,
  );
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: auditItemId,
      type: "NC",
      title: "Control",
      description: "Falta verificar.",
      evidence: "No",
    }).success,
    false,
  );
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: auditItemId,
      type: "OBS",
      title: "Seguimiento de indicadores",
      description: "Se identificó una desviación puntual.",
      evidence: "Se revisó el tablero de indicadores de octubre.",
    }).success,
    true,
  );
  assert.equal(
    createAuditFindingSchema.safeParse({
      itemId: null,
      type: "NC",
      title: "Control documental",
      description: "No se encontró evidencia de aprobación.",
      evidence: "Se revisaron cinco registros del último periodo.",
    }).success,
    false,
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

test("new audits require an auditor company selected before execution", () => {
  const input = {
    name: "Auditoría interna",
    companyId: "11111111-1111-4111-8111-111111111111",
    standardId: "22222222-2222-4222-8222-222222222222",
    auditorCompanyId: "33333333-3333-4333-8333-333333333333",
  };
  assert.equal(createAuditSchema.safeParse(input).success, true);
  assert.equal(
    createAuditSchema.safeParse({
      ...input,
      auditorCompanyId: undefined,
    }).success,
    false,
  );
});
