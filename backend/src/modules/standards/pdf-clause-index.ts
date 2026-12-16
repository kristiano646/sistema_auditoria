export interface ExtractedClause {
  code: string;
  title: string;
  page: number;
  content: string;
}

const clauseHeading =
  /^((?:\d{1,2}(?:\.\d{1,2}){0,4}|[A-Z](?:\.\d{1,2}){0,4}))[\s.)\-]+(\S.{1,398})$/u;

const namedClauseHeading =
  /^(?:(?:Anexo|Annex|Ap[eé]ndice|Appendix)\s+([A-Z](?:\.\d{1,2}){0,4})(?:\s*[\u2013\u2014\-:]?\s*(.*))?|(?:Bibliograf[ií]a|Bibliography|References|Normative references|Referencias normativas)\s*[:\-]?\s*(.*))$/iu;

function normalizeHeadingTitle(title: string): string {
  return title
    .replace(/[.\u2022\u00a0\t ]{2,}\s*\d{1,4}\s*$/u, "")
    .replace(/\s{2,}/gu, " ")
    .replace(/\s*\.{3,}\s*\d*\s*$/u, "")
    .trim();
}

function isExcludedHeading(code: string, title: string): boolean {
  const normalized = `${code} ${title}`.normalize("NFD").replace(/[\u0300-\u036f]/gu, "").toLowerCase();
  return (
    /copyright|todos los derechos reservados|all rights reserved|^iso(?:\/iec)?\b/u.test(normalized) ||
    /^[^a-z0-9]*(©|copyright)/iu.test(normalized) ||
    /\b(iso\/iec)\b/u.test(normalized) ||
    /\b(sistema de gestion)\b/u.test(normalized) && title.length < 20
  );
}

function parseHeading(line: string): { code: string; title: string } | undefined {
  const numbered = clauseHeading.exec(line);
  if (numbered) {
    const code = numbered[1];
    const title = normalizeHeadingTitle(numbered[2] ?? "");
    if (code && title && !isExcludedHeading(code, title)) {
      return { code, title };
    }
  }

  const named = namedClauseHeading.exec(line.trim());
  if (named) {
    const code = named[1] ?? line.match(/^(Bibliograf[ií]a|Bibliography|References|Normative references|Referencias normativas)/iu)?.[1] ?? "";
    const title = normalizeHeadingTitle(named[2] ?? named[3] ?? "");
    if (code) {
      return {
        code: code.length <= 4 ? code : normalizeHeadingTitle(code),
        title: title || line.trim(),
      };
    }
  }

  return undefined;
}

function isTableOfContentsPage(text: string): boolean {
  const normalize = (value: string) =>
    value
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/gu, "")
      .toLowerCase()
      .replace(/[^a-z ]/gu, "")
      .trim();
  const lines = text.split(/\r?\n/u);
  const firstLines = lines.slice(0, 6).map(normalize);
  if (
    firstLines.some((line) =>
      /^(indice|contenido|tabla de contenido|table of contents)$/u.test(line),
    )
  ) {
    return true;
  }
  const dottedLines = lines.filter((line) => /\.{3,}|[. ]{8,}\d{1,4}\s*$/u.test(line));
  const numberedLines = lines.filter((line) => clauseHeading.test(line.trim()));
  return dottedLines.length >= 3 || (numberedLines.length >= 8 && lines.length <= 18);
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
      saveCurrent();
      continue;
    }
    for (const rawLine of page.text.split(/\r?\n/u)) {
      const line = rawLine.trim();
      const heading = parseHeading(line);
      if (heading) {
        saveCurrent();
        current = {
          code: heading.code,
          title: heading.title,
          page: page.page,
          lines: [heading.title],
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
