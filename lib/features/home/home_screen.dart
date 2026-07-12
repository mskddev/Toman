import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flow/database/app_database.dart';
import 'package:flow/database/repositories/transaction_repository.dart';
import 'package:flow/features/banks/services/bank_connection_repository.dart';
import 'package:flow/features/banks/services/sms_sync_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isBalanceVisible = true;
  TransactionRepository? _transactionRepository;
  BankConnectionRepository? _bankConnectionRepository;
  late SmsSyncService _smsSyncService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = context.read<AppDatabase>();
    _transactionRepository ??= TransactionRepository(db);
    _bankConnectionRepository ??= BankConnectionRepository(db);
    _smsSyncService = SmsSyncService(db);
  }

  void _showConnectBankBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Connect Bank', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Blu Bank'),
              onTap: () async {
                Navigator.pop(context);
                await _smsSyncService.syncMessages();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.decimalPattern('fa');
    final colorScheme = Theme.of(context).colorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: colorScheme.brightness == Brightness.light 
          ? Brightness.dark 
          : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: colorScheme.brightness == Brightness.light 
          ? Brightness.dark 
          : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainerLow,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isBalanceVisible = !_isBalanceVisible;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'موجودی',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _isBalanceVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          size: 22,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<int?>(
                  stream: _transactionRepository!.watchTotalBalance(),
                  builder: (context, snapshot) {
                    final balance = snapshot.data ?? 0;
                    
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'تومان',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isBalanceVisible
                              ? formatter.format(balance)
                              : '*****',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                // Ghost card
                InkWell(
                  onTap: _showConnectBankBottomSheet,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: colorScheme.outlineVariant, style: BorderStyle.solid), // Changed from dash to solid to fix build
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add),
                        SizedBox(width: 8),
                        Text('Connect Bank'),
                      ],
                    ),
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
