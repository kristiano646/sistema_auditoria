import { getDocument } from "pdfjs-dist/legacy/build/pdf.mjs";
import { HttpError } from "../../shared/http-error.js";
import { indexPdfClauses } from "./pdf-clause-index.js";

const maximumPages = 500;

export async function extractPdfClauses(buffer: Buffer) {
  const task = getDocument({
    data: new Uint8Array(buffer),
    isEvalSupported: false,
  });

  try {
    const document = await task.promise;
    if (document.numPages > maximumPages) {
      await document.destroy();
      throw new HttpError(
        413,
        "PDF_TOO_MANY_PAGES",
        `El PDF supera el límite de ${maximumPages} páginas`,
      );
    }

    const pages: Array<{ page: number; text: string }> = [];
    for (let pageNumber = 1; pageNumber <= document.numPages; pageNumber += 1) {
      const page = await document.getPage(pageNumber);
      const textContent = await page.getTextContent();
      const lines: string[] = [];
      let lastY: number | undefined;
      let currentLine = "";
      const items = textContent.items
        .filter((item): item is typeof item & { str: string; transform: number[] } =>
          "str" in item && typeof item.str === "string" && item.str.trim().length > 0,
        )
        .sort((left, right) => {
          const yDifference =
            (right.transform[5] ?? 0) - (left.transform[5] ?? 0);
          return Math.abs(yDifference) > 2
            ? yDifference
            : (left.transform[4] ?? 0) - (right.transform[4] ?? 0);
        });

      for (const item of items) {
        if (!("str" in item) || !item.str.trim()) {
          continue;
        }

        const y = Math.round(item.transform[5] ?? 0);
        if (lastY === undefined || Math.abs(y - lastY) < 3) {
          currentLine = currentLine
            ? `${currentLine} ${item.str.trim()}`
            : item.str.trim();
        } else {
          lines.push(currentLine);
          currentLine = item.str.trim();
        }
        lastY = y;
      }
      if (currentLine) {
        lines.push(currentLine);
      }

      pages.push({ page: pageNumber, text: lines.join("\n") });
      await page.cleanup();
    }
    await document.destroy();

    const clauses = indexPdfClauses(pages);
    if (clauses.length === 0) {
      throw new HttpError(
        422,
        "PDF_HAS_NO_INDEXABLE_CLAUSES",
        "No se detectaron cláusulas numeradas. Comprueba que el PDF permita seleccionar texto y que no sea un escaneo.",
      );
    }

    return clauses;
  } catch (error) {
    if (error instanceof HttpError) {
      throw error;
    }
    if (
      error instanceof Error &&
      ["InvalidPDFException", "PasswordException", "FormatError"].includes(error.name)
    ) {
      throw new HttpError(
        422,
        "INVALID_STANDARD_PDF",
        "No se pudo leer el PDF. Verifica que sea válido y no tenga contraseña.",
      );
    }
    throw error;
  }
}
