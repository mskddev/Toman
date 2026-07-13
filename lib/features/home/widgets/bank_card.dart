import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/sms_sync_service.dart';

class BankCard extends StatelessWidget {
  final BankConnection connection;
  final TransactionRepository transactionRepository;

  const BankCard({
    super.key,
    required this.connection,
    required this.transactionRepository,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.decimalPattern('fa');
    
    final cardWidth = MediaQuery.of(context).size.width * 0.75;
    final cardHeight = (cardWidth / 4) * 3;

    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: const EdgeInsets.only(right: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.3),
              border: Border.all(color: colorScheme.surface.withValues(alpha: 0.2)),
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connection.displayName,
                      style: TextStyle(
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
                        return Text(
                          'تومان ${formatter.format(balance)}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Positioned(
                  top: -12,
                  right: -12,
                  child: IconButton(
                    icon: const Icon(Icons.refresh),
                      onPressed: () async {
                        // Trigger sync
                        final syncService = SmsSyncService(Provider.of<AppDatabase>(context, listen: false));
                        try {
                          final resultMessage = await syncService.syncMessages();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(resultMessage)),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Sync failed: $e')),
                            );
                          }
                        }
                      },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
