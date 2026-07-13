import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/sms_sync_service.dart';

class BankCard extends StatelessWidget {
  final BankConnection connection;
  final TransactionRepository transactionRepository;
  final bool isBalanceVisible;

  const BankCard({
    super.key,
    required this.connection,
    required this.transactionRepository,
    required this.isBalanceVisible,
  });

  void _showCardOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(connection.displayName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Recent Activity'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Recent activity coming soon!')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Remove Card', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                final db = context.read<AppDatabase>();
                await (db.delete(db.transactions)..where((t) => t.bankConnectionId.equals(connection.id))).go();
                await (db.delete(db.bankConnections)..where((t) => t.id.equals(connection.id))).go();
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Bank card removed')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.decimalPattern('fa');
    
    final cardWidth = MediaQuery.of(context).size.width * 0.75;
    final cardHeight = (cardWidth / 4) * 3;

    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connection.displayName,
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(Icons.more_horiz, color: colorScheme.onSurfaceVariant),
                      onPressed: () => _showCardOptions(context),
                    ),
                  ],
                ),
                const Spacer(),
                StreamBuilder<int?>(
                  stream: transactionRepository.watchBalanceByConnectionId(connection.id),
                  builder: (context, snapshot) {
                    final balance = snapshot.data ?? 0;
                    return Row(
                      children: [
                        Image.asset(
                          'assets/icons/toman_logo_black.png',
                          height: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isBalanceVisible ? formatter.format(balance) : '*****',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
