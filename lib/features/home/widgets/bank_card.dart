import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/sms_sync_service.dart';
import '../../../core/utils/snackbar_utils.dart';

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
    final colorScheme = Theme.of(context).colorScheme;
    final cardContext = context; // Capture outer context
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(connection.displayName, style: Theme.of(sheetContext).textTheme.headlineSmall),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                Navigator.pop(sheetContext);
                showGlassyToast(
                  cardContext,
                  'فعالیت‌های اخیر به‌زودی اضافه می‌شود!',
                  type: NotificationType.info,
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      'Recent Activity',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () async {
                Navigator.pop(sheetContext);
                final db = cardContext.read<AppDatabase>();
                await (db.delete(db.transactions)..where((t) => t.bankConnectionId.equals(connection.id))).go();
                await (db.delete(db.smsMessages)..where((t) => t.bankConnectionId.equals(connection.id))).go();
                await (db.delete(db.bankConnections)..where((t) => t.id.equals(connection.id))).go();
                
                if (cardContext.mounted) {
                  showGlassyToast(
                    cardContext,
                    'کارت بانکی حذف شد',
                    type: NotificationType.success,
                  );
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.delete, color: Colors.red),
                    const SizedBox(width: 12),
                    const Text(
                      'Remove Card',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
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
                Text(
                  connection.displayName,
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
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
            Positioned(
              top: -12,
              right: -12,
              child: IconButton(
                icon: Icon(Icons.more_horiz, color: colorScheme.onSurfaceVariant),
                onPressed: () => _showCardOptions(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
