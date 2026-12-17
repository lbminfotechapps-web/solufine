import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';


import '../domain/fertilizer_models.dart';

class FertilizerPdfService {
  String formatKg(double value) {
    return '${value.toStringAsFixed(2)} kg';
  }

  // =======================================================
  // GENERATE PDF
  // =======================================================

  Future<Uint8List> build(
    FertilizerResult result,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,

        margin: const pw.EdgeInsets.all(25),

        build: (context) => [
          // HEADER

          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: PdfColors.green900,
              borderRadius:
                  pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment:
                  pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SOLUFINE',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'Smart Fertilizer Calculator',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // FARM DETAILS

          pw.Text(
            'Farm Information',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 10),

          pw.Text('Crop: ${result.input.crop}'),

          pw.Text(
            'Land Area: ${result.input.area} '
            '${result.input.unit.label}',
          ),

          pw.Text(
            'Equivalent Hectare: '
            '${result.input.hectares.toStringAsFixed(4)}',
          ),

          pw.SizedBox(height: 20),

          // TOTAL FERTILIZER REQUIREMENT

          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: PdfColors.green100,
              borderRadius:
                  pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              children: [
                pw.Text(
                  'TOTAL FERTILIZER REQUIRED',
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  formatKg(result.totalKg),
                  style: pw.TextStyle(
                    fontSize: 30,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green900,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // PRODUCT TABLE

          pw.Text(
            'Fertilizer Breakdown',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 10),

          pw.TableHelper.fromTextArray(
            headers: [
              'Fertilizer',
              'NPK Grade',
              'Quantity',
            ],
            data: result.products
                .map(
                  (product) => [
                    product.name,
                    product.grade,
                    formatKg(product.kg),
                  ],
                )
                .toList(),
            headerDecoration:
                const pw.BoxDecoration(
              color: PdfColors.green800,
            ),
            headerStyle: const pw.TextStyle(
              color: PdfColors.white,
            ),
            cellPadding:
                const pw.EdgeInsets.all(10),
          ),

          pw.SizedBox(height: 20),

          // NUTRIENT BALANCE TABLE

          pw.Text(
            'Nutrient Balance',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 10),

          pw.TableHelper.fromTextArray(
            headers: [
              'Nutrient',
              'Required',
              'Supplied',
            ],
            data: result.nutrients
                .map(
                  (nutrient) => [
                    nutrient.name,
                    formatKg(nutrient.requiredKg),
                    formatKg(nutrient.suppliedKg),
                  ],
                )
                .toList(),
            headerDecoration:
                const pw.BoxDecoration(
              color: PdfColors.green800,
            ),
            headerStyle: const pw.TextStyle(
              color: PdfColors.white,
            ),
            cellPadding:
                const pw.EdgeInsets.all(10),
          ),

          pw.SizedBox(height: 15),

          pw.Text(
            result.balanced
                ? 'All entered NPK targets are balanced.'
                : 'WARNING: Excess nitrogen. '
                    'Change fertilizer combination before use.',
            style: pw.TextStyle(
              color: result.balanced
                  ? PdfColors.green900
                  : PdfColors.red900,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 15),

          pw.Text(
            'Note: This report uses manually entered '
            'nutrient targets. Verify crop requirements '
            'and fertilizer composition with an agronomist.',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey700,
            ),
          ),

          pw.SizedBox(height: 20),

          pw.Center(
            child: pw.Text(
              'Powered by Solufine Smart Agriculture',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  // =======================================================
  // SHARE PDF
  // =======================================================

  Future<void> share(
    FertilizerResult result,
  ) async {
    final bytes = await build(result);

    await Printing.sharePdf(
      bytes: bytes,
      filename: 'fertilizer_report.pdf',
    );
  }
}