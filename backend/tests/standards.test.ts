import assert from "node:assert/strict";
import test from "node:test";
import {
  createStandardSchema,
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
