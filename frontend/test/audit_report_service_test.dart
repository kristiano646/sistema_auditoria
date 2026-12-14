import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/services/audit_report_service.dart';
import 'package:flutter_application_1/core/services/audit_service.dart';

void main() {
  final audit = AuditRecord(
    id: 'audit-id',
    name: 'Auditoría de calidad',
    status: 'COMPLETED',
    companyId: 'company-id',
    companyName: 'Empresa & Asociados',
    standardId: 'standard-id',
    standardCode: 'ISO 9001',
    standardName: 'Gestión de calidad',
    standardVersion: '2015',
    itemCount: 2,
    items: [
      AuditItem(
        id: 'item-id',
        prompt: 'Verificar control documental',
        status: 'NON_COMPLIANT',
        createdAt: DateTime.utc(2026),
        response: 'El procedimiento no estaba aprobado.',
      ),
      AuditItem(
        id: 'observation-item-id',
        prompt: 'Verificar seguimiento de indicadores',
        status: 'OBSERVATION',
        createdAt: DateTime.utc(2026),
        response: 'El indicador se revisa trimestralmente.',
      ),
    ],
    findings: [
      AuditFinding(
        id: 'finding-id',
        number: 1,
        type: 'NC',
        title: 'Control documental incompleto',
        description: 'No se encontró la aprobación.',
        evidence: 'Se revisaron cinco registros.',
        actionPlan: 'Contener los registros pendientes de aprobación.',
        itemId: 'item-id',
      ),
      AuditFinding(
        id: 'observation-id',
        number: 2,
        type: 'OBS',
        title: 'Seguimiento de indicadores',
        description: 'El seguimiento puede documentarse con mayor frecuencia.',
        evidence: 'Se revisó el reporte trimestral de indicadores.',
      ),
    ],
  );

  test('PDF output is generated with the audit report content', () async {
    final pdf = await const AuditReportService().createPdf(
      audit,
      auditorCompanyName: 'BCCOMPLY',
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });

  test('Word output is a valid package containing classified evidence', () {
    final docx = const AuditReportService().createDocx(
      audit,
      auditorCompanyName: 'OISEA',
    );
    final package = ZipDecoder().decodeBytes(docx);
    final document = package.findFile('word/document.xml');

    expect(document, isNotNull);
    final xml = utf8.decode(document!.content as List<int>);
    expect(xml, contains('NC-01'));
    expect(xml, contains('NC: 1'));
    expect(xml, contains('OBS: 1'));
    expect(xml, contains('No conformes: 1'));
    expect(xml, contains('Observaciones: 1'));
    expect(
      xml,
      contains('Respuesta del auditor: El procedimiento no estaba aprobado.'),
    );
    expect(
      xml,
      contains(
        'Respuesta del auditor: El indicador se revisa trimestralmente.',
      ),
    );
    expect(xml, contains('Clasificación: Observación'));
    expect(xml, contains('Control documental incompleto'));
    expect(xml, contains('Se revisaron cinco registros.'));
    expect(xml, contains('Contener los registros pendientes de aprobación.'));
    expect(xml, contains('Pregunta relacionada: Verificar control documental'));
    expect(xml, contains('Empresa &amp; Asociados'));
    expect(xml, contains('OISEA'));
  });
}
