import assert from "node:assert/strict";
import test from "node:test";
import {
  createCompanyDocumentSchema,
  reorderCompanyDocumentsSchema,
  updateCompanyDocumentSchema,
} from "../src/modules/documents/documents.schemas.js";
import {
  getCompanyDocumentContentType,
  hasValidCompanyDocumentSignature,
} from "../src/modules/documents/file-validation.js";

test("company document metadata validates and normalizes multipart order", () => {
  const result = createCompanyDocumentSchema.safeParse({
    title: " Procedimiento ",
    category: " Operaciones ",
    sortOrder: "4",
  });

  assert.equal(result.success, true);
  if (result.success) {
    assert.deepEqual(result.data, {
      title: "Procedimiento",
      category: "Operaciones",
      sortOrder: 4,
    });
  }
  assert.equal(updateCompanyDocumentSchema.safeParse({}).success, false);
});

test("company document ordering rejects duplicate identifiers", () => {
  const duplicateId = "00000000-0000-4000-8000-000000000001";
  assert.equal(
    reorderCompanyDocumentsSchema.safeParse({
      documentIds: [duplicateId, duplicateId],
    }).success,
    false,
  );
});

test("company document files require a supported extension and matching signature", () => {
  const pdfType = getCompanyDocumentContentType("politica.PDF");
  assert.equal(pdfType, "application/pdf");
  assert.equal(
    hasValidCompanyDocumentSignature(
      pdfType!,
      Buffer.from("%PDF-1.7"),
    ),
    true,
  );
  assert.equal(getCompanyDocumentContentType("programa.exe"), null);
  assert.equal(
    hasValidCompanyDocumentSignature(
      "image/png",
      Buffer.from("%PDF-1.7"),
    ),
    false,
  );
});
