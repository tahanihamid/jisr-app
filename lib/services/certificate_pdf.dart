import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

// Makes a PDF of one certificate and downloads it.
// The PDF is always in English (it is the official paper).
Future<void> downloadCertificatePdf({
  required String studentName,
  required String title,
  required String issuer,
  required String dateText,
  required String id,
  required String url,
  required bool isExperience,
  String extraLine = '',
}) async {
  final qr = await _qrImage(url);

  // Roboto has the Turkish letters too. If there is no internet we use the basic font.
  pw.Font regular;
  pw.Font bold;
  try {
    regular = await PdfGoogleFonts.robotoRegular();
    bold = await PdfGoogleFonts.robotoBold();
  } catch (_) {
    regular = pw.Font.helvetica();
    bold = pw.Font.helveticaBold();
  }

  const teal = PdfColor.fromInt(0xFF199A9E);
  final doc = pw.Document(title: 'Jisr certificate $id');

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      build: (context) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 26),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.amber400, width: 3),
          borderRadius: pw.BorderRadius.circular(14),
        ),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              children: [
                pw.Text(
                  isExperience ? 'CERTIFICATE OF EXPERIENCE' : 'OFFICIAL CREDENTIAL',
                  style: pw.TextStyle(
                      font: bold, fontSize: 16, letterSpacing: 2),
                ),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColors.grey400),
              ],
            ),
            pw.Column(
              children: [
                pw.Text('This official record certifies that',
                    style: const pw.TextStyle(
                        fontSize: 13, color: PdfColors.grey700)),
                pw.SizedBox(height: 10),
                pw.Text(studentName,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(font: bold, fontSize: 30, color: teal)),
                pw.SizedBox(height: 12),
                pw.Text('has successfully completed',
                    style: const pw.TextStyle(fontSize: 13)),
                pw.SizedBox(height: 4),
                pw.Text('"$title"',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(font: bold, fontSize: 20)),
                if (extraLine.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(extraLine,
                        style: pw.TextStyle(font: bold, fontSize: 11)),
                  ),
                ],
                pw.SizedBox(height: 12),
                pw.Text('Organization / Issuer: $issuer',
                    style: const pw.TextStyle(
                        fontSize: 12, color: PdfColors.grey700)),
                pw.Text('Date Issued: $dateText',
                    style: const pw.TextStyle(
                        fontSize: 12, color: PdfColors.grey700)),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Container(
                  width: 74,
                  height: 74,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(color: PdfColors.amber700, width: 3),
                  ),
                  child: pw.Text('OFFICIAL\nSEAL',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: bold,
                          fontSize: 9,
                          color: PdfColors.amber800)),
                ),
                pw.Column(
                  children: [
                    pw.Text('Scan to verify this certificate',
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700)),
                    pw.SizedBox(height: 4),
                    pw.UrlLink(
                      destination: url,
                      child: pw.Text(url,
                          style: const pw.TextStyle(
                              fontSize: 8, color: PdfColors.blue700)),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Image(pw.MemoryImage(qr), width: 84, height: 84),
                    pw.SizedBox(height: 3),
                    pw.Text(id, style: pw.TextStyle(font: bold, fontSize: 9)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  final bytes = await doc.save();
  await Printing.sharePdf(bytes: bytes, filename: 'Jisr-$id.pdf');
}

// QR code as a picture (the same link as in the app)
Future<Uint8List> _qrImage(String data) async {
  final painter = QrPainter(
    data: data,
    version: QrVersions.auto,
    gapless: true,
  );
  final bytes = await painter.toImageData(600, format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}
