import 'package:flutter/material.dart';
import '../../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class ResourceCenterScreen extends StatelessWidget {
  const ResourceCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Resource Center', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildActionHeader(),
            const SizedBox(height: 32),
            Text('OFFICIAL DOCUMENTS', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.blueGrey, letterSpacing: 1.5)),
            const SizedBox(height: 16),
            _resourceItem(
              'Customer Agreement.pdf', 
              'Standard legal contract for new investments.',
              Icons.description_rounded, 
              Colors.blue,
              '2.4 MB'
            ),
            _resourceItem(
              'Plantation ROI Plan 2026.pdf', 
              'Updated interest rates and plan durations.',
              Icons.receipt_long_rounded, 
              Colors.green,
              '1.1 MB'
            ),
            _resourceItem(
              'KYC Requirements Guide.pdf', 
              'Valid documents list for different customer types.',
              Icons.verified_user_rounded, 
              Colors.orange,
              '0.8 MB'
            ),
            const SizedBox(height: 32),
            Text('MARKETING MATERIALS', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.blueGrey, letterSpacing: 1.5)),
            const SizedBox(height: 16),
            _resourceItem(
              'Branch Flyer - English.png', 
              'Digital brochure for easy WhatsApp sharing.',
              Icons.image_rounded, 
              Colors.purple,
              '4.2 MB'
            ),
            _resourceItem(
              'Investment Presentation.pptx', 
              'Full sales deck for corporate clients.',
              Icons.analytics_rounded, 
              Colors.indigo,
              '12.5 MB'
            ),
            const SizedBox(height: 48),
            _buildQuickTips(context),
          ],
        ),
      ),
    );
  }

  Widget _buildActionHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_download_rounded, color: Colors.white, size: 40),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Download Hub', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text('Access latest official templates offline.', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resourceItem(String name, String desc, IconData icon, Color color, String size) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: color),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(desc, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            const SizedBox(height: 4),
            Text('Size: $size', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.share_rounded, size: 20, color: AppTheme.primaryColor),
          onPressed: () {},
        ),
        onTap: () {},
      ),
    );
  }

  Widget _buildQuickTips(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline_rounded, color: Colors.amber),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sales PRO Tip', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.amber)),
                const SizedBox(height: 4),
                Text(
                  'Always use the official agreement template (2026 Edition) for every new customer signature to ensure legal validity.',
                  style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
