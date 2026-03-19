import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/medication_model.dart';
import '../models/medication_history_model.dart';

class PdfReportService {
  PdfReportService._();
  static final PdfReportService instance = PdfReportService._();

  // ── Generate Full Medication Report ──────────────────────────────────────
  Future<File?> generateMedicationReport({
    required String                         childName,
    required int                            ageMonths,
    required double                         weightKg,
    required List<MedicationModel>          medications,
    required List<MedicationHistoryEntry>   history,
    required List<Map<String, dynamic>>     dailyAdherence,
    required int                            streak,
    required double                         overallAdherence,
    String?                                 reportTitle,
  }) async {
    try {
      final pdf    = pw.Document();
      final now    = DateTime.now();
      final title  = reportTitle ?? 'Medication Report — $childName';

      pdf.addPage(
        pw.MultiPage(
          pageFormat:   PdfPageFormat.a4,
          margin:       const pw.EdgeInsets.all(32),
          header:       (context) => _buildHeader(title, now),
          footer:       (context) => _buildFooter(context),
          build:        (context) => [
            // ── Child info ─────────────────────────────────────────────────
            _buildChildInfoSection(childName, ageMonths, weightKg, now),
            pw.SizedBox(height: 20),

            // ── Summary stats ──────────────────────────────────────────────
            _buildSummarySection(
              medications:      medications,
              streak:           streak,
              overallAdherence: overallAdherence,
              history:          history,
            ),
            pw.SizedBox(height: 20),

            // ── Medications list ───────────────────────────────────────────
            _buildMedicationsSection(medications),
            pw.SizedBox(height: 20),

            // ── 7-day adherence table ──────────────────────────────────────
            if (dailyAdherence.isNotEmpty)
              _buildAdherenceTable(dailyAdherence),
            pw.SizedBox(height: 20),

            // ── Recent history ─────────────────────────────────────────────
            if (history.isNotEmpty)
              _buildHistorySection(history.take(30).toList()),

            // ── AI suggestions section ─────────────────────────────────────
            if (medications.any((m) => m.isAISuggested)) ...[
              pw.SizedBox(height: 20),
              _buildAISuggestionsSection(medications.where((m) => m.isAISuggested).toList()),
            ],

            // ── Disclaimer ─────────────────────────────────────────────────
            pw.SizedBox(height: 20),
            _buildDisclaimer(),
          ],
        ),
      );

      // Save to app documents
      final appDir   = await getApplicationDocumentsDirectory();
      final fileName = 'medication_report_${now.millisecondsSinceEpoch}.pdf';
      final file     = File('${appDir.path}/$fileName');
      await file.writeAsBytes(await pdf.save());

      debugPrint('[PdfReportService] Report saved: ${file.path}');
      return file;
    } catch (e) {
      debugPrint('[PdfReportService] Error: $e');
      return null;
    }
  }

  // ── Print report ──────────────────────────────────────────────────────────
  Future<void> printReport(File pdfFile) async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => pdfFile.readAsBytes(),
        name:     'Medication Report',
      );
    } catch (e) {
      debugPrint('[PdfReportService] Print error: $e');
    }
  }

  // ── Share report ──────────────────────────────────────────────────────────
  Future<void> shareReport(File pdfFile, String childName) async {
    try {
      await Share.shareXFiles(
        [XFile(pdfFile.path)],
        text:    '$childName — Medication Report',
        subject: 'Medication Report for $childName',
      );
    } catch (e) {
      debugPrint('[PdfReportService] Share error: $e');
    }
  }

  // ── Private builders ──────────────────────────────────────────────────────

  pw.Widget _buildHeader(String title, DateTime now) => pw.Container(
    decoration: const pw.BoxDecoration(
      color: PdfColors.orange300,
      borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
    ),
    padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            color:      PdfColors.white,
            fontSize:   14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text(
          'Generated: ${now.day}/${now.month}/${now.year}',
          style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
        ),
      ],
    ),
  );

  pw.Widget _buildFooter(pw.Context context) => pw.Container(
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300)),
    ),
    padding: const pw.EdgeInsets.only(top: 6),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text('AutiCare App — Medication Report',
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9)),
        pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9)),
      ],
    ),
  );

  pw.Widget _buildChildInfoSection(String name, int ageMonths, double weight, DateTime now) =>
      pw.Container(
        padding:    const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color:        PdfColors.orange50,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border:       pw.Border.all(color: PdfColors.orange200),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Child Information',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.orange800)),
          pw.SizedBox(height: 8),
          pw.Row(children: [
            _infoCell('Name',   name),
            pw.SizedBox(width: 20),
            _infoCell('Age',    '${(ageMonths / 12).toStringAsFixed(1)} years'),
            pw.SizedBox(width: 20),
            _infoCell('Weight', '${weight}kg'),
            pw.SizedBox(width: 20),
            _infoCell('Report Date', '${now.day}/${now.month}/${now.year}'),
          ]),
        ]),
      );

  pw.Widget _infoCell(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 9)),
      pw.SizedBox(height: 2),
      pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
    ],
  );

  pw.Widget _buildSummarySection({
    required List<MedicationModel>        medications,
    required int                          streak,
    required double                       overallAdherence,
    required List<MedicationHistoryEntry> history,
  }) =>
      pw.Container(
        padding:    const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color:        PdfColors.blue50,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Summary',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            _statBox('Total Medications', '${medications.length}',      PdfColors.blue700),
            pw.SizedBox(width: 10),
            _statBox('Weekly Adherence',  '${(overallAdherence * 100).round()}%', PdfColors.green700),
            pw.SizedBox(width: 10),
            _statBox('Current Streak',    '$streak days',               PdfColors.orange700),
            pw.SizedBox(width: 10),
            _statBox('Total Doses Given', '${history.length}',          PdfColors.purple700),
          ]),
        ]),
      );

  pw.Widget _statBox(String label, String value, PdfColor color) => pw.Expanded(
    child: pw.Container(
      padding:    const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color:        PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border:       pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        pw.Text(value,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: color)),
        pw.SizedBox(height: 4),
        pw.Text(label, textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      ]),
    ),
  );

  pw.Widget _buildMedicationsSection(List<MedicationModel> medications) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text('Current Medications',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: ['Medication', 'Dosage', 'Type', 'Times', 'Weekly %', 'Status'],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.orange400),
        cellStyle: const pw.TextStyle(fontSize: 9),
        cellAlignments: {
          0: pw.Alignment.centerLeft,
          1: pw.Alignment.center,
          2: pw.Alignment.center,
          3: pw.Alignment.center,
          4: pw.Alignment.center,
          5: pw.Alignment.center,
        },
        data: medications.map((m) => [
          m.name,
          m.dosage,
          m.type,
          m.times.join(', '),
          '${(m.weeklyAdherence * 100).round()}%',
          m.isActive ? 'Active' : 'Inactive',
        ]).toList(),
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      ),
    ],
  );

  pw.Widget _buildAdherenceTable(List<Map<String, dynamic>> data) {
    final last7 = data.length > 7 ? data.sublist(data.length - 7) : data;
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('7-Day Adherence',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: ['Date', 'Day', 'Taken', 'Total', 'Adherence'],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.blue400),
        cellStyle: const pw.TextStyle(fontSize: 9),
        data: last7.map((d) {
          final date      = d['date'] as DateTime;
          final adherence = ((d['adherence'] as double) * 100).round();
          return [
            '${date.day}/${date.month}/${date.year}',
            d['dayName'] ?? '',
            '${d['taken'] ?? 0}',
            '${d['total'] ?? 0}',
            '$adherence%',
          ];
        }).toList(),
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      ),
    ]);
  }

  pw.Widget _buildHistorySection(List<MedicationHistoryEntry> history) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text('Recent Dose History (Last 30)',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: ['Date', 'Time', 'Medication', 'Dosage', 'Given By'],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.purple400),
        cellStyle: const pw.TextStyle(fontSize: 8),
        data: history.map((e) => [
          e.formattedDate,
          e.formattedTime,
          e.medicationName,
          e.dosage,
          e.givenBy,
        ]).toList(),
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      ),
    ],
  );

  pw.Widget _buildAISuggestionsSection(List<MedicationModel> aiMeds) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text('AI-Recommended Supplements',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo700)),
      pw.SizedBox(height: 6),
      pw.Text('The following supplements were suggested by AI based on your child\'s profile:',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
      pw.SizedBox(height: 8),
      ...aiMeds.map((m) => pw.Container(
        margin:     const pw.EdgeInsets.only(bottom: 6),
        padding:    const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color:        PdfColors.indigo50,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('${m.name} — ${m.dosage}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          if (m.aiReason != null)
            pw.Text(m.aiReason!, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ]),
      )),
    ],
  );

  pw.Widget _buildDisclaimer() => pw.Container(
    padding:    const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color:        PdfColors.yellow50,
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      border:       pw.Border.all(color: PdfColors.yellow300),
    ),
    child: pw.Text(
      '⚕️ DISCLAIMER: This report is generated by AutiCare app for informational purposes only. '
          'Always consult a licensed pediatrician or healthcare provider before starting, stopping, '
          'or modifying any medication or supplement for your child.',
      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
    ),
  );
}