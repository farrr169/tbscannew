import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/models.dart';
import '../utils/config.dart';

class PdfService {
  static Future<Uint8List> generateReport({
    required ExaminationModel exam,
    required PatientModel     patient,
    UserModel?  medis,
    bool        isEffectivelyPositive = false,
    Uint8List?  xrayBytes,
    Uint8List?  heatmapBytes,
  }) async {
    final pdf   = pw.Document();
    final font  = await PdfGoogleFonts.notoSansRegular();
    final fontB = await PdfGoogleFonts.notoSansBold();
    final fmt   = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID');

    final primaryColor  = PdfColor.fromHex('#1565C0');
    final labelColor    = isEffectivelyPositive
        ? PdfColor.fromHex('#C62828')
        : PdfColor.fromHex('#2E7D32');
    final effectiveLabel = isEffectivelyPositive ? 'TB POSITIF' : 'NORMAL';

    // Apakah confidence borderline (antara 50-75%)
    final isBorderline = !isEffectivelyPositive &&
        exam.confidence >= 50.0 &&
        exam.confidence < AppConstants.confidenceThreshold;

    pw.ImageProvider? xrayImage;
    pw.ImageProvider? heatmapImage;
    if (xrayBytes    != null) xrayImage    = pw.MemoryImage(xrayBytes);
    if (heatmapBytes != null) heatmapImage = pw.MemoryImage(heatmapBytes);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),

        // ── Header ────────────────────────────────────────────────────────
        header: (ctx) => pw.Column(children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('TBScan', style: pw.TextStyle(
                    font: fontB, fontSize: 24, color: primaryColor)),
                  pw.Text('TB Detection with Explainable AI',
                    style: pw.TextStyle(font: font, fontSize: 11,
                      color: PdfColors.grey700)),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: labelColor,
                  borderRadius: pw.BorderRadius.circular(6)),
                child: pw.Text(effectiveLabel, style: pw.TextStyle(
                  font: fontB, fontSize: 14, color: PdfColors.white)),
              ),
            ],
          ),
          pw.Divider(color: primaryColor, thickness: 2),
          pw.SizedBox(height: 4),
        ]),

        // ── Body ──────────────────────────────────────────────────────────
        build: (ctx) => [

          // Catatan borderline (confidence antara 50-75%)
          if (isBorderline) ...[
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFF3E0'),
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(
                  color: PdfColor.fromHex('#F57F17'), width: 1)),
              child: pw.Text(
                'CATATAN: Confidence model ${exam.confidence.toStringAsFixed(1)}% '
                '(borderline, di bawah batas ${AppConstants.confidenceThreshold.toInt()}%). '
                'Disarankan pemeriksaan lanjutan.',
                style: pw.TextStyle(font: fontB, fontSize: 10,
                  color: PdfColor.fromHex('#E65100')),
              ),
            ),
            pw.SizedBox(height: 14),
          ],

          // Data Pasien
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#EEF2FF'),
              borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Data Pasien', style: pw.TextStyle(
                  font: fontB, fontSize: 14, color: primaryColor)),
                pw.SizedBox(height: 8),
                _row('Nama',            patient.name, font, fontB),
                _row('Usia',            '${patient.age} tahun', font, fontB),
                _row('Jenis Kelamin',
                  patient.gender == 'L' ? 'Laki-laki' : 'Perempuan',
                  font, fontB),
                _row('Tempat Lahir',    patient.birthPlace, font, fontB),
                _row('Tanggal Lahir',
                  DateFormat('dd MMMM yyyy', 'id_ID').format(patient.birthDate),
                  font, fontB),
                _row('Tanggal Pemeriksaan',
                  fmt.format(exam.createdAt.toLocal()), font, fontB),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Tenaga Medis
          if (medis != null) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#E3F2FD'),
                borderRadius: pw.BorderRadius.circular(8)),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Tenaga Medis yang Menangani', style: pw.TextStyle(
                    font: fontB, fontSize: 14, color: primaryColor)),
                  pw.SizedBox(height: 8),
                  _row('Nama',  medis.name, font, fontB),
                  _row('Peran',
                    medis.role == 'admin' ? 'Administrator' : 'Tenaga Medis',
                    font, fontB),
                  if (medis.faskes != null && medis.faskes!.isNotEmpty)
                    _row('Faskes', medis.faskes!, font, fontB),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
          ],

          // Hasil Analisis AI
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: isEffectivelyPositive
                  ? PdfColor.fromHex('#FFEBEE')
                  : PdfColor.fromHex('#E8F5E9'),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: labelColor, width: 1.5)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Hasil Analisis AI', style: pw.TextStyle(
                  font: fontB, fontSize: 14, color: primaryColor)),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Hasil Prediksi:',
                      style: pw.TextStyle(font: fontB, fontSize: 13)),
                    pw.Text(effectiveLabel, style: pw.TextStyle(
                      font: fontB, fontSize: 15, color: labelColor)),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Confidence Score:',
                      style: pw.TextStyle(font: fontB, fontSize: 13)),
                    pw.Text('${exam.confidence.toStringAsFixed(1)}%',
                      style: pw.TextStyle(font: fontB, fontSize: 15,
                        color: labelColor)),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Batas Threshold:',
                      style: pw.TextStyle(font: fontB, fontSize: 13)),
                    pw.Text(
                      '${AppConstants.confidenceThreshold.toInt()}%',
                      style: pw.TextStyle(font: font, fontSize: 13,
                        color: PdfColors.grey700)),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Text('Rekomendasi:',
                  style: pw.TextStyle(font: fontB, fontSize: 12)),
                pw.SizedBox(height: 4),
                pw.Text(exam.recommendation,
                  style: pw.TextStyle(font: font, fontSize: 11)),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // Citra X-Ray & Heatmap
          if (xrayImage != null || heatmapImage != null) ...[
            pw.Text('Citra X-Ray & Visualisasi Grad-CAM',
              style: pw.TextStyle(font: fontB, fontSize: 14,
                color: primaryColor)),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
              children: [
                if (xrayImage != null)
                  pw.Column(children: [
                    pw.Image(xrayImage,
                      width: 200, height: 200, fit: pw.BoxFit.cover),
                    pw.SizedBox(height: 4),
                    pw.Text('X-Ray Original',
                      style: pw.TextStyle(font: font, fontSize: 10)),
                  ]),
                if (heatmapImage != null)
                  pw.Column(children: [
                    pw.Image(heatmapImage,
                      width: 200, height: 200, fit: pw.BoxFit.cover),
                    pw.SizedBox(height: 4),
                    pw.Text('Grad-CAM Heatmap',
                      style: pw.TextStyle(font: font, fontSize: 10)),
                  ]),
              ],
            ),
            pw.SizedBox(height: 14),
          ],

          // Disclaimer
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FFF9C4'),
              borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Text(
              'DISCLAIMER: Hasil ini adalah skrining awal AI, bukan diagnosis '
              'medis resmi. Konsultasikan dengan dokter untuk pemeriksaan lanjutan.',
              style: pw.TextStyle(font: font, fontSize: 10,
                color: PdfColors.brown700)),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _row(
      String label, String value, pw.Font font, pw.Font fontB) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(children: [
        pw.SizedBox(
          width: 140,
          child: pw.Text('$label:',
            style: pw.TextStyle(font: fontB, fontSize: 11))),
        pw.Expanded(
          child: pw.Text(value,
            style: pw.TextStyle(font: font, fontSize: 11))),
      ]),
    );
  }
}
