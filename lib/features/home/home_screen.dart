import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flow/database/app_database.dart';
import 'package:flow/database/repositories/transaction_repository.dart';
import 'package:flow/features/banks/services/bank_connection_repository.dart';
import 'package:flow/features/banks/services/sms_sync_service.dart';
import 'package:flow/features/home/widgets/bank_card.dart';
import 'package:flow/core/utils/snackbar_utils.dart';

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
  Stream<List<BankConnection>>? _connectionsStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = context.read<AppDatabase>();
    _transactionRepository ??= TransactionRepository(db);
    _bankConnectionRepository ??= BankConnectionRepository(db);
    _smsSyncService = SmsSyncService(db);
    _connectionsStream = _bankConnectionRepository!.watchConnections();
  }

  void _showConnectBankBottomSheet() {
    final colorScheme = Theme.of(context).colorScheme;
    final homeContext = context; // Capture parent context before the bottom sheet builder shadows it
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('اتصال حساب جدید', style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(fontFamily: 'PeydaFaNum')),
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                Navigator.pop(sheetContext);
                try {
                  final db = homeContext.read<AppDatabase>();
                  final connectionRepo = _bankConnectionRepository!;
                  
                  // Check if blu connection exists
                  final existing = await (db.select(db.bankConnections)..where((t) => t.bankType.equals('blu'))).get();
                  
                  if (existing.isNotEmpty) {
                    if (homeContext.mounted) {
                      showGlassyToast(
                        homeContext,
                        'بلوبانک از قبل متصل شده است!',
                        type: NotificationType.warning,
                      );
                    }
                    return;
                  }
                  
                  await connectionRepo.createConnection(
                    BankConnectionsCompanion.insert(
                      bankType: 'blu',
                      displayName: 'بلوبانک',
                      syncEnabled: const Value(true),
                    ),
                  );
                  
                  if (homeContext.mounted) {
                    showGlassyToast(
                      homeContext,
                      'حساب بلوبانک با موفقیت متصل شد',
                      type: NotificationType.success,
                    );
                  }
                  
                  // Ensure account 1 exists
                  final accountExists = await (db.select(db.accounts)..where((t) => t.id.equals(1))).getSingleOrNull();
                  if (accountExists == null) {
                    await db.into(db.accounts).insert(
                      AccountsCompanion.insert(
                        id: const Value(1),
                        name: 'حساب پیش‌فرض',
                        type: 'bank',
                      ),
                    );
                  }

                  final resultMessage = await _smsSyncService.syncMessages();
                  if (homeContext.mounted) {
                    final isSuccess = resultMessage.startsWith('همگام‌سازی انجام شد');
                    showGlassyToast(
                      homeContext,
                      resultMessage,
                      type: isSuccess ? NotificationType.success : NotificationType.warning,
                    );
                  }
                } catch (e) {
                  if (homeContext.mounted) {
                    showGlassyToast(
                      homeContext,
                      'همگام‌سازی ناموفق بود: $e',
                      type: NotificationType.error,
                    );
                  }
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      'بلوبانک',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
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
                try {
                  final db = homeContext.read<AppDatabase>();
                  final connectionRepo = _bankConnectionRepository!;
                  
                  // Check if saderat connection exists
                  final existing = await (db.select(db.bankConnections)..where((t) => t.bankType.equals('saderat'))).get();
                  
                  if (existing.isNotEmpty) {
                    if (homeContext.mounted) {
                      showGlassyToast(
                        homeContext,
                        'بانک صادرات از قبل متصل شده است!',
                        type: NotificationType.warning,
                      );
                    }
                    return;
                  }
                  
                  await connectionRepo.createConnection(
                    BankConnectionsCompanion.insert(
                      bankType: 'saderat',
                      displayName: 'بانک صادرات',
                      syncEnabled: const Value(true),
                    ),
                  );
                  
                  if (homeContext.mounted) {
                    showGlassyToast(
                      homeContext,
                      'حساب بانک صادرات با موفقیت متصل شد',
                      type: NotificationType.success,
                    );
                  }
                  
                  // Ensure account 1 exists
                  final accountExists = await (db.select(db.accounts)..where((t) => t.id.equals(1))).getSingleOrNull();
                  if (accountExists == null) {
                    await db.into(db.accounts).insert(
                      AccountsCompanion.insert(
                        id: const Value(1),
                        name: 'حساب پیش‌فرض',
                        type: 'bank',
                      ),
                    );
                  }

                  final resultMessage = await _smsSyncService.syncMessages();
                  if (homeContext.mounted) {
                    final isSuccess = resultMessage.startsWith('همگام‌سازی انجام شد');
                    showGlassyToast(
                      homeContext,
                      resultMessage,
                      type: isSuccess ? NotificationType.success : NotificationType.warning,
                    );
                  }
                } catch (e) {
                  if (homeContext.mounted) {
                    showGlassyToast(
                      homeContext,
                      'همگام‌سازی ناموفق بود: $e',
                      type: NotificationType.error,
                    );
                  }
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      'بانک صادرات',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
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
          child: RefreshIndicator(
            onRefresh: () async {
              try {
                final resultMessage = await _smsSyncService.syncMessages();
                if (context.mounted) {
                  final isSuccess = resultMessage.startsWith('همگام‌سازی انجام شد');
                  showGlassyToast(
                    context,
                    resultMessage,
                    type: isSuccess ? NotificationType.success : NotificationType.warning,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  showGlassyToast(
                    context,
                    'همگام‌سازی ناموفق بود: $e',
                    type: NotificationType.error,
                  );
                }
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start, // Top
                children: [
              Stack(
                children: [

                  /*
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16.0, top: 16.0),
                      child: IconButton(
                        icon: const Icon(Icons.delete_forever, color: Colors.red),
                        tooltip: 'بازنشانی پایگاه داده (پاک کردن تمام داده‌ها)',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('بازنشانی پایگاه داده؟', style: TextStyle(fontFamily: 'PeydaFaNum')),
                              content: const Text('با این کار تمامی حساب‌ها، تراکنش‌ها و تاریخچه پیامک‌ها حذف خواهد شد. آیا مطمئن هستید؟', style: TextStyle(fontFamily: 'PeydaFaNum')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('لغو', style: TextStyle(fontFamily: 'PeydaFaNum')),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('بازنشانی', style: TextStyle(color: Colors.red, fontFamily: 'PeydaFaNum')),
                                ),
                              ],
                            ),
                          );
                          
                          if (confirm == true && context.mounted) {
                            final db = context.read<AppDatabase>();
                            await db.delete(db.transactions).go();
                            await db.delete(db.smsMessages).go();
                            await db.delete(db.bankConnections).go();
                            await db.delete(db.accounts).go();
                            
                            if (context.mounted) {
                              showGlassyToast(
                                context,
                                'پایگاه داده با موفقیت بازنشانی شد',
                                type: NotificationType.success,
                              );
                              // Trigger a rebuild to clear UI
                              setState(() {});
                            }
                          }
                        },
                      ),
                    ),
                  ),
                  */
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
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
                        
                        return Center(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _isBalanceVisible = !_isBalanceVisible;
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/icons/toman_logo_black.png',
                                    height: 36,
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
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
              SizedBox(
                height: ((MediaQuery.of(context).size.width * 0.75 / 5) * 3) + 32,
                child: StreamBuilder<List<BankConnection>>(
                  stream: _connectionsStream,
                  builder: (context, snapshot) {
                    final connections = snapshot.data ?? [];
                    
                    final cardWidth = MediaQuery.of(context).size.width * 0.75;
                    final cardHeight = (cardWidth / 5) * 3;

                    if (connections.isEmpty) {
                      // Ghost card at start
                      return Padding(
                        padding: const EdgeInsets.only(left: 24, right: 24, top: 8, bottom: 24),
                        child: InkWell(
                          onTap: _showConnectBankBottomSheet,
                          borderRadius: BorderRadius.circular(24),
                          child: CustomPaint(
                            painter: _DashedBorderPainter(
                              color: colorScheme.outlineVariant,
                              borderRadius: 24,
                            ),
                            child: Container(
                              width: cardWidth,
                              height: cardHeight,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add, size: 48),
                                  SizedBox(height: 16),
                                  Text('اتصال حساب', style: TextStyle(fontSize: 18, fontFamily: 'PeydaFaNum')),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      padding: const EdgeInsets.only(left: 24, right: 24, top: 8, bottom: 24),
                      itemCount: connections.length + 1,
                      itemBuilder: (context, index) {
                        if (index == connections.length) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: SizedBox(
                              width: cardWidth,
                              height: cardHeight,
                              child: InkWell(
                                onTap: _showConnectBankBottomSheet,
                                borderRadius: BorderRadius.circular(24),
                                child: CustomPaint(
                                  painter: _DashedBorderPainter(
                                    color: colorScheme.outlineVariant,
                                    borderRadius: 24,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.add, size: 48),
                                        SizedBox(height: 16),
                                        Text('اتصال حساب', style: TextStyle(fontSize: 18, fontFamily: 'PeydaFaNum')),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }
                        return BankCard(
                          connection: connections[index],
                          transactionRepository: _transactionRepository!,
                          isBalanceVisible: _isBalanceVisible,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;
  final double borderRadius;

  _DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.dashWidth = 6.0,
    this.dashGap = 4.0,
    this.borderRadius = 24.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final R = borderRadius;
    final W = size.width;
    final H = size.height;

    // Draw solid corner arcs for beautiful rounded corners
    // Top-Left arc (from 180 to 270 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(R, R), radius: R - strokeWidth / 2),
      pi,
      pi / 2,
      false,
      paint,
    );
    // Top-Right arc (from 270 to 360 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(W - R, R), radius: R - strokeWidth / 2),
      -pi / 2,
      pi / 2,
      false,
      paint,
    );
    // Bottom-Right arc (from 0 to 90 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(W - R, H - R), radius: R - strokeWidth / 2),
      0,
      pi / 2,
      false,
      paint,
    );
    // Bottom-Left arc (from 90 to 180 degrees)
    canvas.drawArc(
      Rect.fromCircle(center: Offset(R, H - R), radius: R - strokeWidth / 2),
      pi / 2,
      pi / 2,
      false,
      paint,
    );

    // Draw dashed straight lines
    // Top side
    _drawDashedLine(
      canvas,
      Offset(R, strokeWidth / 2),
      Offset(W - R, strokeWidth / 2),
      paint,
    );
    // Right side
    _drawDashedLine(
      canvas,
      Offset(W - strokeWidth / 2, R),
      Offset(W - strokeWidth / 2, H - R),
      paint,
    );
    // Bottom side
    _drawDashedLine(
      canvas,
      Offset(W - R, H - strokeWidth / 2),
      Offset(R, H - strokeWidth / 2),
      paint,
    );
    // Left side
    _drawDashedLine(
      canvas,
      Offset(strokeWidth / 2, H - R),
      Offset(strokeWidth / 2, R),
      paint,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final len = sqrt(dx * dx + dy * dy);
    if (len == 0) return;
    
    final ux = dx / len;
    final uy = dy / len;
    
    double distance = 0.0;
    while (distance < len) {
      final currentDashWidth = (distance + dashWidth > len) ? len - distance : dashWidth;
      canvas.drawLine(
        p1 + Offset(ux * distance, uy * distance),
        p1 + Offset(ux * (distance + currentDashWidth), uy * (distance + currentDashWidth)),
        paint,
      );
      distance += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashGap != dashGap ||
        oldDelegate.borderRadius != borderRadius;
  }
}
