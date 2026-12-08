import assert from "node:assert/strict";
import test from "node:test";
import {
  createProcessSchema,
  updateProcessSchema,
} from "../src/modules/processes/processes.schemas.js";

test("process input normalizes code and accepts custom classifications", () => {
  const result = createProcessSchema.safeParse({
    code: " op-01 ",
    name: "Gestión operativa",
    classification: "Misional regional",
  });

  assert.equal(result.success, true);
  if (result.success) {
    assert.equal(result.data.code, "OP-01");
    assert.equal(result.data.classification, "Misional regional");
  }
});

test("process input rejects missing identity fields and empty updates", () => {
  assert.equal(
    createProcessSchema.safeParse({
      code: "",
      name: "X",
      classification: " ",
    }).success,
    false,
  );
  assert.equal(updateProcessSchema.safeParse({}).success, false);
});
