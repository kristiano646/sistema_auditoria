import assert from "node:assert/strict";
import test from "node:test";
import { indexPdfClauses } from "../src/modules/standards/pdf-clause-index.js";

test("PDF clause indexing keeps section text and page number", () => {
  const clauses = indexPdfClauses([
    {
      page: 3,
      text: [
        "4 Contexto de la organización",
        "La organización debe determinar las cuestiones pertinentes.",
        "4.1 Comprensión de la organización",
        "Se deben determinar las cuestiones externas e internas.",
      ].join("\n"),
    },
  ]);

  assert.deepEqual(
    clauses.map(({ code, page }) => ({ code, page })),
    [
      { code: "4", page: 3 },
      { code: "4.1", page: 3 },
    ],
  );
  assert.match(clauses[1]?.content ?? "", /cuestiones externas/u);
});

test("PDF clause indexing keeps the fullest duplicate section", () => {
  const clauses = indexPdfClauses([
    { page: 1, text: "7.5 Información documentada" },
    {
      page: 10,
      text: "7.5 Información documentada\nLa información se controla y conserva.",
    },
  ]);

  assert.equal(clauses.length, 1);
  assert.equal(clauses[0]?.page, 10);
  assert.match(clauses[0]?.content ?? "", /controla y conserva/u);
});

test("PDF clause indexing ignores table of contents entries", () => {
  const clauses = indexPdfClauses([
    {
      page: 2,
      text: [
        "Índice",
        "4 Contexto de la organización ........ 8",
        "5 Liderazgo ........................... 12",
        "6 Planificación ...................... 18",
      ].join("\n"),
    },
    {
      page: 8,
      text: [
        "4 Contexto de la organización",
        "La organización debe determinar las cuestiones externas e internas.",
      ].join("\n"),
    },
  ]);

  assert.equal(clauses.length, 1);
  assert.equal(clauses[0]?.code, "4");
  assert.equal(clauses[0]?.page, 8);
  assert.equal(clauses[0]?.title, "Contexto de la organización");
});
