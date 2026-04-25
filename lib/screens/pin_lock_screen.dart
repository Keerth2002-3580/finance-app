import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class PinLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const PinLockScreen({super.key, required this.onUnlocked});
  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> with SingleTickerProviderStateMixin {
  String _entered = '';
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;
  // Demo PIN
  static const _correctPin = '1234';

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _shakeAnim = Tween<double>(begin: 0, end: 10).chain(CurveTween(curve: Curves.elasticIn)).animate(_shakeCtrl);
  }

  @override
  void dispose() { _shakeCtrl.dispose(); super.dispose(); }

  void _onKey(String val) {
    if (_entered.length >= 4) return;
    setState(() => _entered += val);
    if (_entered.length == 4) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (_entered == _correctPin) {
          widget.onUnlocked();
        } else {
          _shakeCtrl.forward(from: 0);
          setState(() => _entered = '');
        }
      });
    }
  }

  void _onDelete() { if (_entered.isNotEmpty) setState(() => _entered = _entered.substring(0, _entered.length - 1)); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.lightBg,
    body: SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 60),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppTheme.surfaceLight, shape: BoxShape.circle, border: Border.all(color: AppTheme.borderColor, width: 2)),
            child: const Icon(Icons.lock_rounded, color: AppTheme.primaryColor, size: 44),
          ),
          const SizedBox(height: 24),
          Text('Enter PIN', style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryLight)),
          const SizedBox(height: 8),
          const Text('Enter your 4-digit security PIN', style: TextStyle(color: AppTheme.textSecondaryLight)),
          const SizedBox(height: 40),

          // PIN dots
          AnimatedBuilder(
            animation: _shakeAnim,
            builder: (_, child) => Transform.translate(offset: Offset(_shakeCtrl.isAnimating ? _shakeAnim.value * (_shakeCtrl.value.toInt().isEven ? 1 : -1) : 0, 0), child: child),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 18, height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _entered.length ? AppTheme.primaryColor : Colors.transparent,
                  border: Border.all(color: i < _entered.length ? AppTheme.primaryColor : AppTheme.borderColor, width: 2),
                ),
              )),
            ),
          ),
          const Spacer(),
          // Numpad
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                for (var row in [['1','2','3'],['4','5','6'],['7','8','9'],['','0','⌫']]) Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: row.map((k) => _keyButton(k)).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Biometric authentication not available'), behavior: SnackBarBehavior.floating)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.fingerprint, color: AppTheme.primaryColor), SizedBox(width: 8), Text('Use Biometric', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold))]),
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );

  Widget _keyButton(String k) {
    if (k.isEmpty) return const SizedBox(width: 72, height: 72);
    return GestureDetector(
      onTap: () => k == '⌫' ? _onDelete() : _onKey(k),
      child: Container(
        width: 72, height: 72,
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: k == '⌫' ? AppTheme.errorColor.withOpacity(0.08) : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderColor),
        ),
        alignment: Alignment.center,
        child: k == '⌫'
          ? const Icon(Icons.backspace_outlined, color: AppTheme.errorColor, size: 22)
          : Text(k, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryLight)),
      ),
    );
  }
}
