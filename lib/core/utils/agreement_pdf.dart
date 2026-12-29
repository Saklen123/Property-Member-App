import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> buildAgreementPdf({
  required String pageTitle,
  required String agreementTitle,
  required String version,
  String societyName = '—',
  required String unitLabel,
  required String residentLabel,
  required String acceptedLabel,
  required String memberType,
  required String content,
}) async {
  final document = pw.Document();
  final baseFont = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
  );
  final boldFont = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Medium.ttf'),
  );
  final paragraphs = content
      .split(RegExp(r'\n{2,}'))
      .map((paragraph) => paragraph.trim())
      .where((paragraph) => paragraph.isNotEmpty);
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(30),
      theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
      build: (_) => [
        pw.Text(
          pageTitle,
          style: pw.TextStyle(
            color: PdfColor.fromHex('#1E7E43'),
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          agreementTitle,
          style: pw.TextStyle(
            color: PdfColor.fromHex('#374151'),
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          societyName,
          style: const pw.TextStyle(
            color: PdfColor(0.33, 0.36, 0.4),
            fontSize: 10,
          ),
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: const ['Field', 'Details'],
          data: [
            ['Version', version],
            ['Block / Unit', unitLabel],
            ['Resident', residentLabel],
            ['Accepted', acceptedLabel],
            ['Member Type', memberType],
          ],
          headerStyle: const pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
          ),
          headerDecoration: const pw.BoxDecoration(
            color: PdfColor(0.118, 0.494, 0.263),
          ),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 6,
          ),
          border: pw.TableBorder.all(
            color: PdfColor.fromHex('#E2E8F0'),
            width: 0.5,
          ),
        ),
        pw.SizedBox(height: 18),
        for (final paragraph in paragraphs)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(
              paragraph,
              style: const pw.TextStyle(
                fontSize: 10,
                lineSpacing: 3,
              ),
              textAlign: pw.TextAlign.justify,
            ),
          ),
      ],
    ),
  );
  return document.save();
}
