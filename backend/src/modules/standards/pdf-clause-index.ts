export interface ExtractedClause {
  code: string;
  title: string;
  page: number;
  content: string;
}

const clauseHeading =
  /^((?:\d{1,2}(?:\.\d{1,2}){0,3}|[A-Z]\.\d{1,2}(?:\.\d{1,2}){0,2}))[\s.)-]+(\S.{1,398})$/u;

export function indexPdfClauses(
  pages: ReadonlyArray<{ page: number; text: string }>,
): ExtractedClause[] {
  const clauses = new Map<string, ExtractedClause>();
  let current:
    | { code: string; title: string; page: number; lines: string[] }
    | undefined;

  const saveCurrent = () => {
    if (!current) {
      return;
    }

    const content = current.lines.join("\n").trim().slice(0, 20_000);
    const existing = clauses.get(current.code);
    if (!existing || content.length > existing.content.length) {
      clauses.set(current.code, {
        code: current.code,
        title: current.title.slice(0, 400),
        page: current.page,
        content,
      });
    }
    current = undefined;
  };

  for (const page of pages) {
    for (const rawLine of page.text.split(/\r?\n/u)) {
      const line = rawLine.trim();
      const heading = clauseHeading.exec(line);
      const code = heading?.[1];
      const title = heading?.[2]?.trim();
      if (code && title) {
        saveCurrent();
        current = {
          code,
          title,
          page: page.page,
          lines: [title],
        };
      } else if (current && line) {
        current.lines.push(line);
      }
    }
  }
  saveCurrent();

  return [...clauses.values()].sort((left, right) =>
    left.code.localeCompare(right.code, undefined, { numeric: true }),
  );
}
