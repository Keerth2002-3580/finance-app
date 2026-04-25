import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';
import 'package:intl/intl.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String activeFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final wallet = Provider.of<WalletProvider>(context);
    final transactions = wallet.transactions;
    final theme = Theme.of(context);

    final filtered = transactions.where((tx) {
      if (activeFilter == 'All') return true;
      if (activeFilter == 'Deposits') return tx['type'] == 'ADD_CASH';
      if (activeFilter == 'Withdraws') return tx['type'] == 'WITHDRAW_CASH';
      if (activeFilter == 'Investments') return tx['type'] == 'INVESTMENT';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text('Transactions', style: TextStyle(color: theme.colorScheme.onSurface)),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: theme.colorScheme.onSurface),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.colorScheme.onSurface),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(theme),
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(theme)
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _TransactionListItem(tx: filtered[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(ThemeData theme) {
    final filters = ['All', 'Deposits', 'Withdraws', 'Investments'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: filters.map((f) {
            bool isSelected = activeFilter == f;
            return GestureDetector(
              onTap: () => setState(() => activeFilter = f),
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryColor : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isSelected ? AppTheme.primaryColor : theme.colorScheme.onSurface.withOpacity(0.1)),
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    color: isSelected ? Colors.white : theme.colorScheme.onSurface.withOpacity(0.6),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text('No transactions found', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.3), fontSize: 16)),
          if (activeFilter != 'All')
             TextButton(onPressed: () => setState(() => activeFilter = 'All'), child: const Text('Clear Filter')),
        ],
      ),
    );
  }
}

class _TransactionListItem extends StatelessWidget {
  final dynamic tx;
  const _TransactionListItem({required this.tx});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = tx['type'].toString().replaceAll('_', ' ');
    final date = DateTime.parse(tx['createdAt']);
    final amount = double.parse(tx['amount'].toString());
    final status = tx['status'].toString();
    final isAdd = tx['type'] == 'ADD_CASH';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isAdd ? AppTheme.secondaryColor : AppTheme.primaryColor).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isAdd ? Icons.arrow_downward : (tx['type'] == 'INVESTMENT' ? Icons.rocket_launch : Icons.arrow_upward),
              size: 20,
              color: isAdd ? AppTheme.secondaryColor : AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(type, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: theme.colorScheme.onSurface)),
                Text(DateFormat('MMM dd, yyyy • hh:mm a').format(date), style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.4))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isAdd ? '+' : '-'}${AppTheme.formatCurrency(amount)}',
                style: TextStyle(fontWeight: FontWeight.bold, color: isAdd ? AppTheme.secondaryColor : theme.colorScheme.onSurface, fontSize: 15),
              ),
              const SizedBox(height: 4),
              _statusBadge(theme, status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(ThemeData theme, String status) {
    Color color = theme.colorScheme.onSurface.withOpacity(0.4);
    if (status == 'COMPLETED' || status == 'APPROVED') color = AppTheme.secondaryColor;
    if (status == 'PENDING') color = AppTheme.warningColor;
    if (status == 'REJECTED' || status == 'FAILED') color = AppTheme.errorColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
