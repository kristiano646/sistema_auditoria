import { randomUUID } from "node:crypto";
import type { IsoClause } from "../../generated/prisma/client.js";
import { suggestClauses } from "./clause-matching.service.js";

type ProcessQuestionContext = {
  id: string;
  code: string;
  name: string;
  classification: string;
  department: string | null;
  objective: string | null;
  scope: string | null;
  activities: string | null;
  inputs: string | null;
  outputs: string | null;
  risks: string | null;
  controls: string | null;
};

export function buildAuditQuestionCandidates(
  auditId: string,
  processes: readonly ProcessQuestionContext[],
  clauses: readonly IsoClause[],
  existingKeys: ReadonlySet<string> = new Set(),
) {
  return processes.flatMap((process) => {
    const context = [
      process.code,
      process.name,
      process.classification,
      process.department,
      process.objective,
      process.scope,
      process.activities,
      process.inputs,
      process.outputs,
      process.risks,
      process.controls,
    ]
      .filter(Boolean)
      .join(" ");

    return suggestClauses(context, clauses, 5)
      .filter(
        ({ clause }) => !existingKeys.has(`${process.id}:${clause.id}`),
      )
      .map(({ clause, score }) => ({
        id: randomUUID(),
        auditId,
        processId: process.id,
        department: process.department,
        prompt:
          `¿Qué evidencia demuestra que el proceso «${process.name}» cumple ` +
          `el requisito ${clause.code} («${clause.title}»)?`,
        selectedClauseId: clause.id,
        suggestedClauseId: clause.id,
        matchScore: score,
        source: "GENERATED" as const,
      }));
  });
}
