import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../utils/theme.dart';

class StatementService {
  static Future<void> generateInvestmentStatement(String userName, List<dynamic> investments) async {
    final pdf = pw.Document();
    final logoBytes = await rootBundle.load('assets/images/logo.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Container(
                        width: 50, height: 50,
                        child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(width: 10),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('NF PLANTATION', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.green)),
                          pw.Text('Investment Statement', style: const pw.TextStyle(fontSize: 16, color: PdfColors.grey)),
                        ],
                      ),
                    ]
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Date: ${DateTime.now().toString().split(' ')[0]}'),
                      pw.Text('Customer: $userName'),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 40),
              
              // Summary
              pw.Text('Portfolio Summary', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Divider(),
              pw.SizedBox(height: 10),
              
              // Table Header
              pw.Container(
                color: PdfColors.grey200,
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(flex: 2, child: pw.Text('Plan Name', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Expanded(child: pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Expanded(child: pw.Text('Status', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                    pw.Expanded(child: pw.Text('Maturity', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  ],
                ),
              ),
              
              // Table Rows
              ...investments.map((inv) {
                return pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Row(
                    children: [
                      pw.Expanded(flex: 2, child: pw.Text(inv['plan']['name'])),
                      pw.Expanded(child: pw.Text('Rs. ${inv['amount']}')),
                      pw.Expanded(child: pw.Text(inv['status'])),
                      pw.Expanded(child: pw.Text(inv['maturityDate']?.split('T')[0] ?? 'N/A')),
                    ],
                  ),
                );
              }).toList(),
              
              pw.Divider(),
              pw.SizedBox(height: 40),
              pw.Text('Note:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text('This is a computer-generated statement and does not require a signature.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }
}
