import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/widgets.dart' as pw;

import 'audit_service.dart';

class AuditReportService {
  const AuditReportService();

  Future<Uint8List> createPdf(
    AuditRecord audit, {
    required String auditorCompanyName,
  }) async {
    final itemsById = {for (final item in audit.items) item.id: item};
    final document = pw.Document(
      title: 'Informe final - ${audit.name}',
      author: auditorCompanyName,
    );
    final content = <pw.Widget>[
      pw.Header(level: 0, child: pw.Text('INFORME FINAL DE AUDITORÍA')),
      pw.Text('Auditoría: ${audit.name}'),
      pw.Text('Empresa auditada: ${audit.companyName}'),
      pw.Text('Norma: ${audit.standardCode} ${audit.standardVersion}'),
      pw.Text('Compañía auditora: $auditorCompanyName'),
      pw.Text('Fecha de emisión: ${_today()}'),
      pw.SizedBox(height: 12),
      pw.Header(level: 1, child: pw.Text('Resumen')),
      pw.Bullet(text: 'Preguntas: ${audit.items.length}'),
      pw.Bullet(
        text:
            'Conformes: ${audit.items.where((item) => item.status == 'COMPLIANT').length}',
      ),
      pw.Bullet(
        text:
            'No conformes: ${audit.items.where((item) => item.status == 'NON_COMPLIANT').length}',
      ),
      pw.Bullet(
        text:
            'Observaciones: ${audit.items.where((item) => item.status == 'OBSERVATION').length}',
      ),
      pw.Bullet(
        text:
            'Oportunidades de mejora: ${audit.items.where((item) => item.status == 'IMPROVEMENT_OPPORTUNITY').length}',
      ),
      pw.Bullet(
        text:
            'No aplica: ${audit.items.where((item) => item.status == 'NOT_APPLICABLE').length}',
      ),
      pw.Bullet(
        text:
            'Pendientes: ${audit.items.where((item) => item.status == 'PENDING').length}',
      ),
      pw.Bullet(text: 'Hallazgos registrados: ${audit.findings.length}'),
      pw.Bullet(
        text:
            'Hallazgos formales — NC: ${audit.findings.where((finding) => finding.type == 'NC').length} · CON: ${audit.findings.where((finding) => finding.type == 'CON').length} · OBS: ${audit.findings.where((finding) => finding.type == 'OBS').length} · OM: ${audit.findings.where((finding) => finding.type == 'OM').length}',
      ),
      pw.SizedBox(height: 12),
      pw.Header(level: 1, child: pw.Text('Preguntas y resultados')),
    ];

    if (audit.items.isEmpty) {
      content.add(pw.Text('No se registraron preguntas de auditoría.'));
    } else {
      for (var index = 0; index < audit.items.length; index++) {
        final item = audit.items[index];
        content.addAll([
          pw.Text(
            '${index + 1}. ${item.prompt}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Estado: ${_statusLabel(item.status)}'),
          if (item.processName != null) pw.Text('Proceso: ${item.processName}'),
          if (item.department != null)
            pw.Text('Departamento: ${item.department}'),
          if (item.selectedClause != null)
            pw.Text(
              'Cláusula: ${item.selectedClause!.code} · ${item.selectedClause!.title}',
            ),
          if (item.response?.isNotEmpty == true)
            pw.Text('Respuesta del auditor: ${item.response}'),
          if (item.notes?.isNotEmpty == true)
            pw.Text('Evidencia / notas: ${item.notes}'),
          pw.SizedBox(height: 8),
        ]);
      }
    }

    content.add(pw.Header(level: 1, child: pw.Text('Hallazgos')));
    if (audit.findings.isEmpty) {
      content.add(pw.Text('No se registraron hallazgos.'));
    } else {
      for (final finding in audit.findings) {
        final relatedItem = itemsById[finding.itemId];
        content.addAll([
          pw.Text(
            '${finding.reference} · ${finding.title}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Clasificación: ${_findingTypeLabel(finding.type)}'),
          pw.Text('Descripción: ${finding.description}'),
          if (finding.requirement?.isNotEmpty == true)
            pw.Text('Criterio: ${finding.requirement}'),
          pw.Text('Evidencia objetiva: ${finding.evidence}'),
          if (relatedItem != null)
            pw.Text('Pregunta relacionada: ${relatedItem.prompt}'),
          if (relatedItem?.response?.isNotEmpty == true)
            pw.Text('Respuesta del auditor: ${relatedItem!.response}'),
          if (finding.actionPlan?.isNotEmpty == true)
            pw.Text(
              'Plan de contingencia / acción correctiva: ${finding.actionPlan}',
            ),
          pw.SizedBox(height: 10),
        ]);
      }
    }

    document.addPage(pw.MultiPage(build: (_) => content));
    return document.save();
  }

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
