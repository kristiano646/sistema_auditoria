export interface ExtractedClause {
  code: string;
  title: string;
  page: number;
  content: string;
}

const clauseHeading =
  /^((?:\d{1,2}(?:\.\d{1,2}){0,3}|[A-Z]\.\d{1,2}(?:\.\d{1,2}){0,2}))[\s.)-]+(\S.{1,398})$/u;

function normalizeHeadingTitle(title: string): string {
  return title
    .replace(/[.\u2022\u00a0\t ]{2,}\s*\d{1,4}\s*$/u, "")
    .replace(/\s{2,}/gu, " ")
    .replace(/\s*\.{3,}\s*\d*\s*$/u, "")
    .trim();
}

function isTableOfContentsPage(text: string): boolean {
  const normalized = text.normalize("NFD").replace(/[\u0300-\u036f]/gu, "").toLowerCase();
  if (/\b(indice|contenido|tabla de contenido)\b/u.test(normalized)) {
    return true;
  }
  const lines = text.split(/\r?\n/u);
  const dottedLines = lines.filter((line) => /\.{3,}|[. ]{8,}\d{1,4}\s*$/u.test(line));
  const numberedLines = lines.filter((line) => clauseHeading.test(line.trim()));
  return dottedLines.length >= 3 || numberedLines.length >= 8;
}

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
    if (isTableOfContentsPage(page.text)) {
      continue;
    }
    for (const rawLine of page.text.split(/\r?\n/u)) {
      const line = rawLine.trim();
      const heading = clauseHeading.exec(line);
      const code = heading?.[1];
      const title = normalizeHeadingTitle(heading?.[2]?.trim() ?? "");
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
