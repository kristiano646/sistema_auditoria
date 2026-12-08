import type { IsoClause } from "../../generated/prisma/client.js";

export interface ClauseSuggestion {
  clause: IsoClause;
  score: number;
}

const stopWords = new Set([
  "para",
  "como",
  "esta",
  "este",
  "sobre",
  "desde",
  "hasta",
  "entre",
  "cuando",
  "donde",
  "debe",
  "deben",
  "ser",
  "los",
  "las",
  "una",
  "uno",
  "con",
  "por",
  "del",
  "que",
  "the",
  "and",
  "for",
  "with",
  "from",
  "shall",
  "must",
]);

function tokens(value: string): Set<string> {
  return new Set(
    value
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/gu, "")
      .toLowerCase()
      .match(/[a-z0-9]+(?:\.[a-z0-9]+)*/gu)
      ?.filter((token) => !stopWords.has(token) && token.length > 1) ?? [],
  );
}

export function suggestClauses(
  prompt: string,
  clauses: readonly IsoClause[],
  limit = 5,
): ClauseSuggestion[] {
  const queryTokens = tokens(prompt);
  if (queryTokens.size === 0 || limit < 1) {
    return [];
  }

  const suggestions = clauses
    .map((clause) => {
      const titleTokens = tokens(`${clause.code} ${clause.title}`);
      const contentTokens = tokens(clause.content);
      let weightedHits = 0;
      let totalWeight = 0;

      for (const token of queryTokens) {
        const weight = titleTokens.has(token) ? 3 : 1;
        totalWeight += 3;
        if (titleTokens.has(token)) {
          weightedHits += weight;
        } else if (contentTokens.has(token)) {
          weightedHits += weight;
        }
      }

      return {
        clause,
        score: totalWeight === 0 ? 0 : weightedHits / totalWeight,
      };
    })
    .filter(({ score }) => score > 0)
    .sort(
      (left, right) =>
        right.score - left.score ||
        left.clause.code.localeCompare(right.clause.code, undefined, {
          numeric: true,
        }),
    );

  return suggestions.slice(0, limit);
}
