import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'audit_service.dart';

class AuditReportService {
  const AuditReportService();

  Future<Uint8List> createPdf(
    AuditRecord audit, {
    required String auditorCompanyName,
    String? primaryColor,
    String? accentColor,
    Uint8List? logoBytes,
    String? auditorName,
  }) async {
    final navy = _pdfColor(primaryColor, 0xFF061844);
    final gold = _pdfColor(accentColor, 0xFFF9D33D);
    final logo = logoBytes == null ? null : pw.MemoryImage(logoBytes);
    final document = pw.Document(
      title: 'Informe final - ${audit.name}',
      author: auditorCompanyName,
    );
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              height: 150,
              color: navy,
              alignment: pw.Alignment.center,
              child: logo == null
                  ? pw.Text(
                      auditorCompanyName,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 34,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    )
                  : pw.Image(logo, height: 90, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(height: 60),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 48),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(18),
                    color: gold,
                    child: pw.Text(
                      'INFORME DE AUDITORÍA',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 24),
                    ),
                  ),
                  pw.SizedBox(height: 18),
                  pw.Text(
                    '${audit.standardCode} ${audit.standardVersion}',
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 15),
                  ),
                  pw.SizedBox(height: 180),
                  pw.Align(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Container(width: 230, height: 1, color: navy),
                        pw.SizedBox(height: 8),
                        pw.Text('Elaborado por'),
                        pw.Text(auditorName ?? auditorCompanyName),
                        pw.Text('Auditoría'),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 60),
                ],
              ),
            ),
            pw.Spacer(),
            pw.Container(height: 24, color: navy),
          ],
        ),
      ),
    );

    final itemsById = {for (final item in audit.items) item.id: item};
    final counts = <String, int>{
      'C': audit.items.where((item) => item.status == 'COMPLIANT').length,
      'NC': audit.items.where((item) => item.status == 'NON_COMPLIANT').length,
      'OB': audit.items.where((item) => item.status == 'OBSERVATION').length,
      'OM': audit.items
          .where((item) => item.status == 'IMPROVEMENT_OPPORTUNITY')
          .length,
      'N/A': audit.items
          .where((item) => item.status == 'NOT_APPLICABLE')
          .length,
    };
    final content = <pw.Widget>[
      _sectionHeading('Ficha de auditoría', navy),
      _metadataTable(audit, auditorCompanyName, auditorName, navy),
      pw.SizedBox(height: 20),
      _sectionHeading('Resumen de resultados', navy),
      pw.TableHelper.fromTextArray(
        headers: const ['Clasificación', 'Símbolo', 'Cantidad'],
        data: [
          ['Cumplimiento', 'C', '${counts['C']}'],
          ['No conformidad', 'NC', '${counts['NC']}'],
          ['Observación', 'OB', '${counts['OB']}'],
          ['Oportunidad de mejora', 'OM', '${counts['OM']}'],
          ['No aplica', 'N/A', '${counts['N/A']}'],
        ],
        headerDecoration: pw.BoxDecoration(color: navy),
        headerStyle: pw.TextStyle(color: PdfColors.white),
        cellAlignment: pw.Alignment.center,
        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      ),
      pw.SizedBox(height: 20),
      _sectionHeading('Matriz de cumplimiento', navy),
      _complianceMatrix(audit, navy),
      pw.SizedBox(height: 20),
      _sectionHeading('Matriz de hallazgos', navy),
    ];

    if (audit.findings.isEmpty) {
      content.add(pw.Text('No se registraron hallazgos.'));
    } else {
      for (final finding in audit.findings) {
        final relatedItem = itemsById[finding.itemId];
        content.add(
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 75,
                  padding: const pw.EdgeInsets.all(10),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    finding.reference,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Container(width: 0.5, color: PdfColors.grey400),
                pw.Expanded(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.all(10),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          finding.title,
                          style: pw.TextStyle(
                            color: navy,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        _labelValue(
                          'Clasificación',
                          _findingTypeLabel(finding.type),
                        ),
                        if (finding.requirement?.isNotEmpty == true)
                          _labelValue('Criterio', finding.requirement!),
                        _labelValue('Descripción', finding.description),
                        _labelValue('Evidencia', finding.evidence),
                        if (relatedItem != null)
                          _labelValue(
                            'Proceso / pregunta',
                            [
                              if (relatedItem.processName != null)
                                relatedItem.processName!,
                              relatedItem.prompt,
                            ].join(' · '),
                          ),
                        if (finding.actionPlan?.isNotEmpty == true)
                          _labelValue('Plan de acción', finding.actionPlan!),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    content
      ..add(pw.SizedBox(height: 12))
      ..add(_sectionHeading('Conclusiones y recomendaciones', navy))
      ..add(
        pw.Text(
          'La auditoría evaluó ${audit.items.length} puntos de ${audit.standardCode} ${audit.standardVersion}. '
          'Se registraron ${counts['NC']} no conformidades, ${counts['OB']} observaciones '
          'y ${counts['OM']} oportunidades de mejora.',
        ),
      )
      ..add(pw.SizedBox(height: 8))
      ..add(
        pw.Text(
          audit.findings.isEmpty
              ? 'No se documentaron hallazgos en esta auditoría.'
              : 'Se recomienda priorizar el tratamiento de las no conformidades documentadas y dar seguimiento a los planes de acción para fortalecer el sistema de gestión.',
        ),
      );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 78, 42, 58),
        header: (_) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: navy, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              if (logo != null)
                pw.Image(logo, height: 34, width: 120, fit: pw.BoxFit.contain)
              else
                pw.Text(
                  auditorCompanyName,
                  style: pw.TextStyle(
                    color: navy,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Auditoría Interna',
                    style: pw.TextStyle(
                      color: navy,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text('${audit.standardCode} ${audit.standardVersion}'),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: navy, width: 2)),
          ),
          child: pw.Text(
            '${context.pageNumber} | Auditoría Interna',
            style: pw.TextStyle(color: navy, fontWeight: pw.FontWeight.bold),
          ),
        ),
        build: (_) => content,
      ),
    );
    return document.save();
  }

  pw.Widget _sectionHeading(String text, PdfColor color) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        color: color,
        fontSize: 16,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );

  pw.Widget _metadataTable(
    AuditRecord audit,
    String auditorCompanyName,
    String? auditorName,
    PdfColor color,
  ) => pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(2.4)},
    children: [
      for (final row in <List<String>>[
        ['Cliente', audit.companyName],
        [
          'Criterios',
          '${audit.standardCode} ${audit.standardVersion} ${audit.standardName}',
        ],
        [
          'Fecha de auditoría',
          audit.scheduledAt == null
              ? 'No especificada'
              : _date(audit.scheduledAt!),
        ],
        [
          'Alcance',
          audit.processes.isEmpty
              ? 'Procesos registrados en la auditoría'
              : audit.processes.map((process) => process.name).join(', '),
        ],
        [
          'Centro de trabajo auditado',
          audit.companyAddress ?? 'No especificado',
        ],
        ['Empresa auditora', auditorCompanyName],
        ['Auditor líder', auditorName ?? 'No especificado'],
        ['Fecha de elaboración', _today()],
      ])
        pw.TableRow(
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(7),
              color: PdfColors.grey200,
              child: pw.Text(
                row[0],
                style: pw.TextStyle(
                  color: color,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(7),
              child: pw.Text(row[1]),
            ),
          ],
        ),
    ],
  );

  pw.Widget _complianceMatrix(AuditRecord audit, PdfColor navy) {
    final byClause = <String, List<AuditItem>>{};
    for (final item in audit.items) {
      final clause = item.selectedClause;
      if (clause == null) continue;
      byClause.putIfAbsent(clause.code, () => []).add(item);
    }
    if (byClause.isEmpty) {
      return pw.Text('No se asignaron cláusulas ISO a los puntos auditados.');
    }
    final findingsByItem = {
      for (final finding in audit.findings)
        if (finding.itemId != null) finding.itemId!: finding.reference,
    };
    final rows = byClause.entries.toList()
      ..sort((left, right) => left.key.compareTo(right.key));
    return pw.TableHelper.fromTextArray(
      headers: const ['Requisito ISO', 'Estado', 'Código del hallazgo'],
      data: [
        for (final entry in rows)
          [
            '${entry.key} ${entry.value.first.selectedClause!.title}',
            _clauseStatus(entry.value),
            _findingReferences(entry.value, findingsByItem),
          ],
      ],
      headerDecoration: pw.BoxDecoration(color: navy),
      headerStyle: pw.TextStyle(color: PdfColors.white),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.all(6),
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    );
  }

  String _findingReferences(
    List<AuditItem> items,
    Map<String, String> findingsByItem,
  ) {
    final references = items
        .map((item) => findingsByItem[item.id])
        .whereType<String>()
        .join(', ');
    return references.isEmpty ? '-' : references;
  }

  String _clauseStatus(List<AuditItem> items) {
    if (items.any((item) => item.status == 'NON_COMPLIANT')) return 'NC';
    if (items.any((item) => item.status == 'OBSERVATION')) return 'OB';
    if (items.any((item) => item.status == 'IMPROVEMENT_OPPORTUNITY')) {
      return 'OM';
    }
    if (items.every((item) => item.status == 'NOT_APPLICABLE')) return 'N/A';
    return 'C';
  }

  pw.Widget _labelValue(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 5),
    child: pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.TextSpan(text: value),
        ],
      ),
    ),
  );

  PdfColor _pdfColor(String? value, int fallback) {
    if (value == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(value)) {
      return PdfColor.fromInt(fallback);
    }
    return PdfColor.fromInt(
      int.parse(value.substring(1), radix: 16) | 0xFF000000,
    );
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Uint8List createDocx(
    AuditRecord audit, {
    required String auditorCompanyName,
  }) {
    final itemsById = {for (final item in audit.items) item.id: item};
    final paragraphs = <String>[
      _paragraph('INFORME FINAL DE AUDITORÍA', style: 'Title'),
      _paragraph('Auditoría: ${audit.name}'),
      _paragraph('Empresa auditada: ${audit.companyName}'),
      _paragraph('Norma: ${audit.standardCode} ${audit.standardVersion}'),
      _paragraph('Compañía auditora: $auditorCompanyName'),
      _paragraph('Fecha de emisión: ${_today()}'),
      _paragraph('Resumen', style: 'Heading1'),
      _paragraph('Preguntas: ${audit.items.length}'),
      _paragraph(
        'Conformes: ${audit.items.where((item) => item.status == 'COMPLIANT').length}',
      ),
      _paragraph(
        'No conformes: ${audit.items.where((item) => item.status == 'NON_COMPLIANT').length}',
      ),
      _paragraph(
        'Observaciones: ${audit.items.where((item) => item.status == 'OBSERVATION').length}',
      ),
      _paragraph(
        'Oportunidades de mejora: ${audit.items.where((item) => item.status == 'IMPROVEMENT_OPPORTUNITY').length}',
      ),
      _paragraph(
        'No aplica: ${audit.items.where((item) => item.status == 'NOT_APPLICABLE').length}',
      ),
      _paragraph(
        'Pendientes: ${audit.items.where((item) => item.status == 'PENDING').length}',
      ),
      _paragraph('Hallazgos registrados: ${audit.findings.length}'),
      _paragraph(
        'Hallazgos formales — NC: ${audit.findings.where((finding) => finding.type == 'NC').length} · CON: ${audit.findings.where((finding) => finding.type == 'CON').length} · OBS: ${audit.findings.where((finding) => finding.type == 'OBS').length} · OM: ${audit.findings.where((finding) => finding.type == 'OM').length}',
      ),
      _paragraph('Preguntas y resultados', style: 'Heading1'),
    ];

    if (audit.items.isEmpty) {
      paragraphs.add(_paragraph('No se registraron preguntas de auditoría.'));
    } else {
      for (var index = 0; index < audit.items.length; index++) {
        final item = audit.items[index];
        paragraphs.add(
          _paragraph('${index + 1}. ${item.prompt}', style: 'Heading2'),
        );
        paragraphs.add(_paragraph('Estado: ${_statusLabel(item.status)}'));
        if (item.processName != null) {
          paragraphs.add(_paragraph('Proceso: ${item.processName}'));
        }
        if (item.department != null) {
          paragraphs.add(_paragraph('Departamento: ${item.department}'));
        }
        if (item.selectedClause != null) {
          paragraphs.add(
            _paragraph(
              'Cláusula: ${item.selectedClause!.code} · ${item.selectedClause!.title}',
            ),
          );
        }
        if (item.response?.isNotEmpty == true) {
          paragraphs.add(_paragraph('Respuesta del auditor: ${item.response}'));
        }
        if (item.notes?.isNotEmpty == true) {
          paragraphs.add(_paragraph('Evidencia / notas: ${item.notes}'));
        }
      }
    }

    paragraphs.add(_paragraph('Hallazgos', style: 'Heading1'));
    if (audit.findings.isEmpty) {
      paragraphs.add(_paragraph('No se registraron hallazgos.'));
    } else {
      for (final finding in audit.findings) {
        final relatedItem = itemsById[finding.itemId];
        paragraphs.add(
          _paragraph(
            '${finding.reference} · ${finding.title}',
            style: 'Heading2',
          ),
        );
        paragraphs.add(
          _paragraph('Clasificación: ${_findingTypeLabel(finding.type)}'),
        );
        paragraphs.add(_paragraph('Descripción: ${finding.description}'));
        if (finding.requirement?.isNotEmpty == true) {
          paragraphs.add(_paragraph('Criterio: ${finding.requirement}'));
        }
        paragraphs.add(_paragraph('Evidencia objetiva: ${finding.evidence}'));
        if (relatedItem != null) {
          paragraphs.add(
            _paragraph('Pregunta relacionada: ${relatedItem.prompt}'),
          );
          if (relatedItem.response?.isNotEmpty == true) {
            paragraphs.add(
              _paragraph('Respuesta del auditor: ${relatedItem.response}'),
            );
          }
        }
        if (finding.actionPlan?.isNotEmpty == true) {
          paragraphs.add(
            _paragraph(
              'Plan de contingencia / acción correctiva: ${finding.actionPlan}',
            ),
          );
        }
      }
    }

    final archive = Archive()
      ..addFile(
        _archiveFile(
          '[Content_Types].xml',
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''',
        ),
      )
      ..addFile(
        _archiveFile(
          '_rels/.rels',
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''',
        ),
      )
      ..addFile(
        _archiveFile(
          'word/_rels/document.xml.rels',
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''',
        ),
      )
      ..addFile(
        _archiveFile(
          'word/styles.xml',
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:rPr><w:sz w:val="22"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:rPr><w:b/><w:sz w:val="32"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:rPr><w:b/><w:sz w:val="28"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:rPr><w:b/><w:sz w:val="24"/></w:rPr></w:style>
</w:styles>''',
        ),
      )
      ..addFile(
        _archiveFile(
          'word/document.xml',
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:body>${paragraphs.join()}
<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/></w:sectPr>
</w:body></w:document>''',
        ),
      );
    return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
  }

  ArchiveFile _archiveFile(String name, String content) {
    final data = utf8.encode(content);
    return ArchiveFile(name, data.length, data);
  }

  String _paragraph(String text, {String? style}) {
    final paragraphStyle = style == null
        ? ''
        : '<w:pPr><w:pStyle w:val="$style"/></w:pPr>';
    return '<w:p>$paragraphStyle<w:r><w:t xml:space="preserve">${_escapeXml(text)}</w:t></w:r></w:p>';
  }

  String _escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  String _today() => DateTime.now().toIso8601String().substring(0, 10);

  String _statusLabel(String status) => switch (status) {
    'COMPLIANT' => 'Conforme',
    'NON_COMPLIANT' => 'No conforme',
    'OBSERVATION' => 'Observación',
    'IMPROVEMENT_OPPORTUNITY' => 'Oportunidad de mejora',
    'NOT_APPLICABLE' => 'No aplica',
    _ => 'Pendiente',
  };

  String _findingTypeLabel(String type) => switch (type) {
    'NC' => 'No conformidad',
    'CON' => 'Conformidad',
    'OBS' => 'Observación',
    _ => 'Oportunidad de mejora',
  };
}
