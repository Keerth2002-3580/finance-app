import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import 'registration_screen.dart';

class GuidelinesScreen extends StatefulWidget {
  const GuidelinesScreen({super.key});

  @override
  State<GuidelinesScreen> createState() => _GuidelinesScreenState();
}

class _GuidelinesScreenState extends State<GuidelinesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> _sections = [
    {
      "title": "Who can open an NF Plantation Investor Account?",
      "answer": "Any individual who is 18 years or older can open an NF Plantation Investor Account. Applicants must have a valid National Identity Card (NIC) or Passport, an active mobile phone number, and a valid email address to complete the registration process."
    },
    {
      "title": "Select Your Desired Investment Plan",
      "answer": "NF Plantation offers a range of plantation investment plans designed to suit different financial goals. During registration, users can choose the investment plan that best matches their investment amount, preferred duration, and expected returns."
    },
    {
      "title": "What You’ll Need",
      "answer": "To complete the registration, the applicant must have:",
      "list": [
        "A valid NIC or Passport",
        "An active mobile phone number",
        "A valid email address",
        "Bank proof (Bank book copy or Bank statement)",
        "Basic personal information such as full name, address, and date of birth"
      ]
    },
    {
      "title": "What Happens After You Apply?",
      "answer": "Once the application is submitted:",
      "list": [
        "The information will be reviewed and verified by the NF Plantation team",
        "If the application meets the requirements, it will be approved",
        "The applicant will receive a confirmation email or SMS notification",
        "After confirmation, the user can log in to the account and begin plantation investment"
      ]
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Registration Guidelines', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black, size: 18),
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: AppTheme.primaryColor),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Please read the following information carefully before proceeding with your application.',
                            style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.primaryColor, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  ..._sections.map((section) => _buildSection(section)).toList(),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  Widget _buildSection(Map<String, dynamic> section) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section['title'],
            style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 12),
          Text(
            section['answer'],
            style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade700, height: 1.6),
          ),
          if (section['list'] != null) ...[
            const SizedBox(height: 12),
            ...(section['list'] as List).map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade700, height: 1.5),
                    ),
                  ),
                ],
              ),
            )).toList(),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RegistrationScreen()));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: Text(
              'Accept and Proceed',
              style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'By proceeding, you agree to the eligibility requirements.',
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
