import 'package:flutter/material.dart';
import '../../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class DocumentWalletScreen extends StatelessWidget {
  const DocumentWalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final docs = [
      {'title': 'Company Profile 2024', 'type': 'PDF', 'size': '2.4 MB', 'icon': Icons.business_rounded, 'color': Colors.blue},
      {'title': 'Investment Plan A (Standard)', 'type': 'PDF', 'size': '1.1 MB', 'icon': Icons.description_rounded, 'color': Colors.green},
      {'title': 'Investment Plan B (Premium)', 'type': 'PDF', 'size': '1.2 MB', 'icon': Icons.diamond_rounded, 'color': Colors.purple},
      {'title': 'Land Development Gallery', 'type': 'IMG', 'size': '15.0 MB', 'icon': Icons.image_rounded, 'color': Colors.orange},
      {'title': 'Legal Compliance Certs', 'type': 'PDF', 'size': '3.5 MB', 'icon': Icons.gavel_rounded, 'color': Colors.red},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Document Wallet', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(24),
        itemCount: docs.length,
        itemBuilder: (context, i) {
          final doc = docs[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: (doc['color'] as Color).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(doc['icon'] as IconData, color: doc['color'] as Color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text('${doc['type']} • ${doc['size']}', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Downloading ${doc['title']}...'))),
                  icon: const Icon(Icons.download_for_offline_rounded, color: Colors.grey),
                ),
                IconButton(
                  onPressed: () => _showPreview(context, doc['title'] as String),
                  icon: const Icon(Icons.remove_red_eye_rounded, color: AppTheme.primaryColor),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPreview(BuildContext context, String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.85,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Document Preview', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade200)),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description_rounded, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(title, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
                      const Text('(Preview Mode)', style: TextStyle(color: Colors.grey, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
