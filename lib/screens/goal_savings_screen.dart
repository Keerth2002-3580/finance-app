import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class GoalSavingsScreen extends StatefulWidget {
  const GoalSavingsScreen({super.key});
  @override
  State<GoalSavingsScreen> createState() => _GoalSavingsScreenState();
}

class _GGoalItem {
  String name;
  double target;
  double saved;
  IconData icon;
  Color color;
  _GGoalItem({required this.name, required this.target, required this.saved, required this.icon, required this.color});
}

class _GoalSavingsScreenState extends State<GoalSavingsScreen> {
  final List<_GGoalItem> goals = [
    _GGoalItem(name: 'New Vehicle', target: 5000000, saved: 1250000, icon: Icons.directions_car_rounded, color: AppTheme.primaryColor),
    _GGoalItem(name: 'Home Construction', target: 8000000, saved: 2000000, icon: Icons.home_rounded, color: Colors.indigo),
    _GGoalItem(name: 'Education Fund', target: 1500000, saved: 720000, icon: Icons.school_rounded, color: Colors.orange),
    _GGoalItem(name: 'Emergency Savings', target: 1000000, saved: 1000000, icon: Icons.shield_rounded, color: Colors.green),
  ];

  void _showAddGoal() {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 32, top: 32, left: 24, right: 24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Set New Financial Goal', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'What are you saving for?', prefixIcon: Icon(Icons.flag_rounded))),
            const SizedBox(height: 16),
            TextField(controller: targetCtrl, decoration: const InputDecoration(labelText: 'Target Amount (Rs.)', prefixIcon: Icon(Icons.savings_rounded)), keyboardType: TextInputType.number),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.isNotEmpty && targetCtrl.text.isNotEmpty) {
                  setState(() {
                    goals.add(_GGoalItem(name: nameCtrl.text, target: double.tryParse(targetCtrl.text) ?? 0, saved: 0, icon: Icons.star_rounded, color: AppTheme.accentColor));
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add My Goal'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      appBar: AppBar(
        title: Text('Goal Planner', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.lightBg,
        actions: [IconButton(icon: const Icon(Icons.add_circle_rounded, color: AppTheme.primaryColor, size: 28), onPressed: _showAddGoal)],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: goals.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (ctx, i) {
          final g = goals[i];
          final pct = (g.saved / g.target).clamp(0.0, 1.0);
          final done = pct >= 1.0;
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: done ? g.color.withOpacity(0.5) : AppTheme.borderColor, width: done ? 2 : 1),
              boxShadow: [
                if (done) BoxShadow(color: g.color.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: g.color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)), child: Icon(g.icon, color: g.color, size: 24)),
                    const SizedBox(width: 16),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(done ? '✨ Goal Achieved!' : '${AppTheme.formatCurrency(g.saved)} of ${AppTheme.formatCurrency(g.target)}', style: TextStyle(color: done ? g.color : AppTheme.textSecondary, fontSize: 12)),
                      ],
                    )),
                    Text('${(pct * 100).toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.bold, color: g.color, fontSize: 20)),
                  ],
                ),
                const SizedBox(height: 20),
                Stack(
                  children: [
                    Container(height: 10, width: double.infinity, decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(10))),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      height: 10,
                      width: MediaQuery.of(context).size.width * 0.7 * pct,
                      decoration: BoxDecoration(color: g.color, borderRadius: BorderRadius.circular(10)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!done)
                   Text('Rs. ${(g.target - g.saved).toStringAsFixed(0)} remaining', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, fontStyle: FontStyle.italic)),
              ],
            ),
          );
        },
      ),
    );
  }
}
