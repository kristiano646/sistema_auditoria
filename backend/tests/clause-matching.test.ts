import assert from "node:assert/strict";
import test from "node:test";
import type { IsoClause } from "../src/generated/prisma/client.js";
import { suggestClauses } from "../src/modules/audits/clause-matching.service.js";

const makeClause = (
  code: string,
  title: string,
  content: string,
): IsoClause =>
  ({
    id: code,
    standardId: "standard-id",
    code,
    title,
    content,
    page: 1,
    createdAt: new Date(0),
    updatedAt: new Date(0),
  });

test("clause suggestions rank matching headings above body-only matches", () => {
  const suggestions = suggestClauses("gestión de riesgos operativos", [
    makeClause("6.1", "Acciones para abordar riesgos", "gestión y tratamiento"),
    makeClause("7.2", "Competencia", "los riesgos deben identificarse"),
  ]);

  assert.equal(suggestions[0]?.clause.code, "6.1");
  assert.ok((suggestions[0]?.score ?? 0) > (suggestions[1]?.score ?? 0));
});

test("clause suggestions handle accents and return no empty-query matches", () => {
  const clause = makeClause("7.5", "Información documentada", "control de documentos");

  assert.equal(suggestClauses("informacion documentada", [clause])[0]?.clause, clause);
  assert.deepEqual(suggestClauses("para con los", [clause]), []);
});
