const fs = require('fs');
const path = 'C:\\Users\\User\\Videos\\finance - Copy\\frontend\\lib\\screens\\customer_dashboard.dart';
let content = fs.readFileSync(path, 'utf8');

// Fix common const errors selectively
content = content.replace(/const BoxDecoration/g, 'BoxDecoration');
content = content.replace(/const TextStyle/g, 'TextStyle');
content = content.replace(/const Icon/g, 'Icon');
content = content.replace(/const Text/g, 'Text');
content = content.replace(/const Row/g, 'Row');
content = content.replace(/const Column/g, 'Column');
content = content.replace(/const Padding/g, 'Padding');
content = content.replace(/const Center/g, 'Center');
content = content.replace(/const SizedBox/g, 'SizedBox');
content = content.replace(/const ListTile/g, 'ListTile');
content = content.replace(/const Container/g, 'Container');
content = content.replace(/const FadeTransition/g, 'FadeTransition');
content = content.replace(/const AppTheme/g, 'AppTheme');
content = content.replace(/\.withOpacity/g, '.withOpacity');

// Add 'Add Cash' to Quick Actions
content = content.replace(/_actionButton\(Icons\.arrow_downward_rounded, 'Withdraw'/g, "_actionButton(Icons.add_circle_outline_rounded, 'Add Cash', AppTheme.primaryColor, () => _showAddCashDialog(context)),\n          _actionButton(Icons.arrow_downward_rounded, 'Withdraw'");

fs.writeFileSync(path, content);
console.log('File cleaned successfully');
