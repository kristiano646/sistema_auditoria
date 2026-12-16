import assert from "node:assert/strict";
import test from "node:test";
import {
  createIsoClauseSchema,
  createStandardSchema,
  isoClauseSelectionSchema,
  updateStandardSchema,
} from "../src/modules/standards/standards.schemas.js";

test("ISO standard input trims values and normalizes code", () => {
  const parsed = createStandardSchema.safeParse({
    code: "  iso 9001  ",
    name: "  Gestión de calidad  ",
    version: " 2015 ",
    description: "",
    isActive: true,
  });

  assert.equal(parsed.success, true);
  if (parsed.success) {
    assert.equal(parsed.data.code, "ISO 9001");
    assert.equal(parsed.data.name, "Gestión de calidad");
    assert.equal(parsed.data.version, "2015");
    assert.equal(parsed.data.description, null);
  }
});

test("ISO standard input rejects invalid codes and empty updates", () => {
  assert.equal(
    createStandardSchema.safeParse({
      code: "ISO 9001?",
      name: "Gestión de calidad",
      version: "2015",
      isActive: true,
    }).success,
    false,
  );
  assert.equal(updateStandardSchema.safeParse({}).success, false);
});

test("manual ISO clauses validate their numeral and PDF page", () => {
  assert.equal(
    createIsoClauseSchema.safeParse({
      code: "A.5.1",
      title: "Políticas para seguridad de la información",
      page: 42,
      content: "",
    }).success,
    true,
  );
  assert.equal(
    createIsoClauseSchema.safeParse({
      code: "",
      title: "Sin numeral",
      page: 0,
    }).success,
    false,
  );
});

test("ISO clause selection rejects duplicate identifiers", () => {
  const clauseId = "00000000-0000-4000-8000-000000000001";
  assert.equal(
    isoClauseSelectionSchema.safeParse({
      includedClauseIds: [clauseId, clauseId],
    }).success,
    false,
  );
});
