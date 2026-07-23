import 'dart:ui' as ui;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:dicebear_core/dicebear_core.dart' as dicebear;
import 'package:dicebear_styles/dicebear_styles.dart' as dicebear_styles;
import 'package:drift/drift.dart' hide Column;
import 'package:toman/database/app_database.dart';
import 'package:toman/database/repositories/transaction_repository.dart';
import 'package:toman/features/banks/services/bank_connection_repository.dart';
import 'package:toman/features/banks/services/sms_sync_service.dart';
import 'package:toman/features/home/widgets/bank_card.dart';
import 'package:toman/core/utils/snackbar_utils.dart';
import 'package:toman/core/utils/jalali_utils.dart';
import 'package:toman/features/home/widgets/transaction_detail_sheet.dart';
import 'package:toman/database/repositories/category_repository.dart';
import 'package:toman/main.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:toman/features/home/providers/home_provider.dart';
import 'package:toman/features/home/widgets/analytics_tab.dart';
import 'package:toman/features/home/widgets/ui/setting_card.dart';
import 'package:toman/features/export/services/transaction_export_service.dart';


class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isRefreshing = false;
  TransactionRepository? _transactionRepository;
  BankConnectionRepository? _bankConnectionRepository;
  CategoryRepository? _categoryRepository;
  late SmsSyncService _smsSyncService;
  Stream<List<BankConnection>>? _connectionsStream;
  late final String _avatarSvg;

  @override
  void initState() {
    super.initState();
    final style = dicebear.Style.parse(dicebear_styles.glyphs);
    final avatar = dicebear.Avatar(style, {'seed': 'Guest'});
    _avatarSvg = avatar.svg;
    final db = ref.read(databaseProvider);
    _transactionRepository = TransactionRepository(db);
    _bankConnectionRepository = BankConnectionRepository(db);
    _categoryRepository = CategoryRepository(db);
    _smsSyncService = SmsSyncService(db);
    _connectionsStream = _bankConnectionRepository!.watchConnections();
  }

  // Remove _loadSmsLimit and _saveSmsLimit
  // Replace with direct calls to ref.read(homeProvider.notifier)

  void _showConnectBankBottomSheet() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final homeContext = context; // Capture parent context before the bottom sheet builder shadows it
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('اتصال حساب جدید', style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(fontFamily: 'PeydaFaNum')),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      try {
                        final db = ref.read(databaseProvider);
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

                        final syncResult = await _smsSyncService.syncMessages(limit: ref.read(homeProvider).smsLimit);
                        if (homeContext.mounted) {
                          showGlassyToast(
                            homeContext,
                            syncResult.message,
                            type: syncResult.isSuccess ? NotificationType.success : NotificationType.warning,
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
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.account_balance, color: colorScheme.primary, size: 32),
                          const SizedBox(height: 12),
                          Text(
                            'بلوبانک',
                            style: TextStyle(
                              fontFamily: 'PeydaFaNum',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      try {
                        final db = ref.read(databaseProvider);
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

                        final syncResult = await _smsSyncService.syncMessages(limit: ref.read(homeProvider).smsLimit);
                        if (homeContext.mounted) {
                          showGlassyToast(
                            homeContext,
                            syncResult.message,
                            type: syncResult.isSuccess ? NotificationType.success : NotificationType.warning,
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
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.account_balance, color: colorScheme.primary, size: 32),
                          const SizedBox(height: 12),
                          Text(
                            'بانک صادرات',
                            style: TextStyle(
                              fontFamily: 'PeydaFaNum',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.decimalPattern('fa');
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    // tabContent is managed dynamically via IndexedStack to preserve tab states and avoid redundant database queries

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
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC),
        body: Stack(
          children: [
            // Tab contents (uses IndexedStack to preserve scroll states and prevent stream re-subscriptions)
            Positioned.fill(
              child: IndexedStack(
                index: ref.watch(homeProvider).currentIndex,
                children: [
                  _buildProfileTab(context),
                  _buildHomeTab(context, colorScheme, formatter),
                  AnalyticsTab(
                    transactionRepository: _transactionRepository!,
                    bankConnectionRepository: _bankConnectionRepository!,
                  ),
                  _buildMoneyTab(context),
                ],
              ),
            ),
            
            // Bottom vignette gradient fade (Apple style)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 130,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        (isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC)).withValues(alpha: 0.0),
                        (isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC)).withValues(alpha: 0.7),
                        isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            
            // Apple-style Glassy Floating Navigation Bar
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E1E1E) // Solid dark gray
                      : Colors.white, // Solid white
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.04),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(0, FontAwesomeIcons.user, FontAwesomeIcons.solidUser, 'Profile'),
                    _buildNavItem(1, FontAwesomeIcons.house, FontAwesomeIcons.solidHouse, 'Dashboard'),
                    _buildNavItem(2, FontAwesomeIcons.chartBar, FontAwesomeIcons.solidChartBar, 'Analytics'),
                    _buildNavItem(3, FontAwesomeIcons.creditCard, FontAwesomeIcons.solidCreditCard, 'Money'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, FaIconData outlineIcon, FaIconData solidIcon, String label) {
    final isSelected = ref.watch(homeProvider).currentIndex == index;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    
    // Actively selected tab is blue
    final activeColor = const Color(0xFF51A2FF); // Brand Sky Blue
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.black.withValues(alpha: 0.25);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          ref.read(homeProvider.notifier).setTabIndex(index);
        },
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? activeColor.withValues(alpha: 0.15) : Colors.transparent,
            ),
            child: FaIcon(
              isSelected ? solidIcon : outlineIcon,
              color: isSelected ? activeColor : inactiveColor,
              size: 24.0,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _triggerRefresh(BuildContext context) async {
    setState(() {
      _isRefreshing = true;
    });
        final dismissLoading = showGlassyToast(
      context,
      'در حال همگام‌سازی پیامک‌ها...',
      type: NotificationType.loading,
    );
    try {
      final syncResult = await _smsSyncService.syncMessages(limit: ref.read(homeProvider).smsLimit);
      if (mounted) {
        dismissLoading();
        showGlassyToast(
          context,
          syncResult.message,
          type: syncResult.isSuccess ? NotificationType.success : NotificationType.warning,
        );
      }
    } catch (e) {
      if (mounted) {
        dismissLoading();
        showGlassyToast(
          context,
          'همگام‌سازی ناموفق بود: $e',
          type: NotificationType.error,
        );
      }
    }
 finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  Widget _buildHomeTab(BuildContext context, ColorScheme colorScheme, NumberFormat formatter) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return SafeArea(
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (ScrollUpdateNotification notification) {
          // Trigger refresh if user overscrolls down by more than 80 pixels
          if (notification.metrics.pixels < -80 && !_isRefreshing) {
            _triggerRefresh(context);
          }
          return false;
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        InkWell(
                            onTap: () {
                              if (ref.read(homeProvider).isPrivacyLocked) {
                                showGlassyToast(context, 'قفل حریم خصوصی فعال است', type: NotificationType.info);
                                return;
                              }
                              ref.read(homeProvider.notifier).toggleBalanceVisibility();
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
                                  ref.watch(homeProvider).isBalanceVisible
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  size: 22,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        StreamBuilder<int?>(
                          stream: _transactionRepository!.watchTotalBalance(),
                          builder: (context, snapshot) {
                            final balance = snapshot.data ?? 0;
                            return Center(
                              child: InkWell(
                                  onTap: () {
                                    if (ref.read(homeProvider).isPrivacyLocked) {
                                      showGlassyToast(context, 'قفل حریم خصوصی فعال است', type: NotificationType.info);
                                      return;
                                    }
                                    ref.read(homeProvider.notifier).toggleBalanceVisibility();
                                  },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'تومان',
                                        style: TextStyle(
                                          fontFamily: 'PeydaFaNum',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        ref.watch(homeProvider).isBalanceVisible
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
                                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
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
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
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
                          isBalanceVisible: ref.watch(homeProvider).isBalanceVisible,
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تراکنش‌های امروز',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<List<Transaction>>(
                      stream: _transactionRepository!.watchAllTransactions(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const SizedBox(
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        final allTransactions = snapshot.data ?? [];
                        final now = DateTime.now();
                        final todayTransactions = allTransactions.where((t) {
                          final dt = t.createdAt.toLocal();
                          return dt.year == now.year &&
                              dt.month == now.month &&
                              dt.day == now.day;
                        }).toList();

                        if (todayTransactions.isEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : Colors.black.withValues(alpha: 0.02),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                                width: 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 40,
                                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'هیچ تراکنشی برای امروز ثبت نشده است',
                                  style: TextStyle(
                                    fontFamily: 'PeydaFaNum',
                                    fontSize: 14,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return SizedBox(
                          height: 300,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: EdgeInsets.zero,
                            itemCount: todayTransactions.length,
                            itemBuilder: (context, index) {
                              return _buildTransactionItem(
                                context,
                                todayTransactions[index],
                                colorScheme,
                                formatter,
                                isDark,
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 120), // Spacing for floating bottom bar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTab(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                      child: ClipOval(
                        child: SvgPicture.string(
                          _avatarSvg,
                          width: 88,
                          height: 88,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'مهمان',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
              
              
              Row(
                children: [
                  // Theme Setting Card
                  Expanded(
                    child: SettingCard(
                      icon: isDark ? FontAwesomeIcons.solidMoon : FontAwesomeIcons.moon,
                      title: 'پوسته برنامه',
                      subtitle: isDark ? 'حالت تاریک' : 'حالت روشن',
                      isOn: isDark,
                      onTap: () {
                        ref.read(themeProvider.notifier).toggleTheme();
                      },
                      colorScheme: colorScheme,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Privacy Setting Card
                  Expanded(
                    child: SettingCard(
                      icon: ref.watch(homeProvider).isPrivacyLocked ? FontAwesomeIcons.lock : FontAwesomeIcons.lockOpen,
                      title: 'قفل حریم خصوصی',
                      subtitle: 'مخفی‌سازی موجودی',
                      isOn: ref.watch(homeProvider).isPrivacyLocked,
                      onTap: () {
                        ref.read(homeProvider.notifier).togglePrivacyLock();
                      },
                      colorScheme: colorScheme,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // SMS Scan Limit Dropdown
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    FaIcon(
                      FontAwesomeIcons.envelope,
                      color: colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'تعداد پیامک برای اسکن',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: ref.read(homeProvider).smsLimit,
                          isDense: true,
                          borderRadius: BorderRadius.circular(16),
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                          dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          items: [100, 250, 500, 1000, 2000].map((value) {
                            return DropdownMenuItem<int>(
                              value: value,
                              child: Text(
                                '$value',
                                style: TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              ref.read(homeProvider.notifier).updateSmsLimit(value);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Export Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: _showExportDialog,
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    children: [
                      FaIcon(
                        FontAwesomeIcons.fileExport,
                        color: colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'خروجی گرفتن از تراکنش‌ها',
                              style: TextStyle(
                                fontFamily: 'PeydaFaNum',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'فایل CSV و JSON مناسب هوش مصنوعی',
                              style: TextStyle(
                                fontFamily: 'PeydaFaNum',
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: isDark ? 0.05 : 0.02),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: _showResetConfirmDialog,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delete_forever,
                          color: Colors.red.withValues(alpha: 0.8),
                          size: 28,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'حذف کامل داده‌ها',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'پاک کردن تمام حساب‌ها و تراکنش‌ها',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 12,
                            color: Colors.red.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 120), // Obscuration spacing
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsRow({
    required IconData icon,
    Color? iconColor,
    required String title,
    Color? titleColor,
    required String subtitle,
    Widget? trailing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? colorScheme.onSurfaceVariant, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  void _showExportDialog() async {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    ExportFormat selectedFormat = ExportFormat.json;
    ExportPeriod selectedPeriod = ExportPeriod.currentMonth;
    bool isGenerating = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: ui.TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            title: Row(
              children: [
                FaIcon(FontAwesomeIcons.fileExport, size: 20, color: colorScheme.onSurface),
                const SizedBox(width: 12),
                const Text(
                  'خروجی گرفتن از تراکنش‌ها',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: isDark ? 0.15 : 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FaIcon(FontAwesomeIcons.shield, color: Colors.amber, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'این فایل حاوی اطلاعات مالی شماست. فقط آن را با سرویس‌های هوش مصنوعی یا افراد قابل اعتماد به اشتراک بگذارید.',
                            style: TextStyle(
                              fontFamily: 'PeydaFaNum',
                              fontSize: 12.5,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'بازه زمانی خروجی:',
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<ExportPeriod>(
                        value: selectedPeriod,
                        isExpanded: true,
                        dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                        items: ExportPeriod.values.map((p) {
                          return DropdownMenuItem<ExportPeriod>(
                            value: p,
                            child: Text(
                              p.label,
                              style: TextStyle(
                                fontFamily: 'PeydaFaNum',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: isGenerating
                            ? null
                            : (val) {
                                if (val != null) setDialogState(() => selectedPeriod = val);
                              },
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'فرمت خروجی:',
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: isGenerating ? null : () => setDialogState(() => selectedFormat = ExportFormat.json),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: selectedFormat == ExportFormat.json
                            ? colorScheme.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selectedFormat == ExportFormat.json
                              ? colorScheme.primary
                              : colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Radio<ExportFormat>(
                            value: ExportFormat.json,
                            groupValue: selectedFormat,
                            onChanged: isGenerating ? null : (val) => setDialogState(() => selectedFormat = val!),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'JSON (مناسب تحلیل با AI)',
                                style: TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                'شامل متادیتا، دسته‌بندی و یادداشت‌ها',
                                style: TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: isGenerating ? null : () => setDialogState(() => selectedFormat = ExportFormat.csv),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: selectedFormat == ExportFormat.csv
                            ? colorScheme.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selectedFormat == ExportFormat.csv
                              ? colorScheme.primary
                              : colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Radio<ExportFormat>(
                            value: ExportFormat.csv,
                            groupValue: selectedFormat,
                            onChanged: isGenerating ? null : (val) => setDialogState(() => selectedFormat = val!),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CSV (مناسب اکسل)',
                                style: TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                'قابل بازکردن در اکسل و جدول‌ها',
                                style: TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isGenerating) ...[
                    const SizedBox(height: 20),
                    const Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text(
                            'در حال ساخت فایل خروجی...',
                            style: TextStyle(
                              fontFamily: 'PeydaFaNum',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.all(16),
            actions: [
              if (!isGenerating)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              setDialogState(() => isGenerating = true);
                              Navigator.pop(ctx);
                              await _performExport(selectedFormat, selectedPeriod, shareAfterExport: false);
                            },
                            icon: const FaIcon(FontAwesomeIcons.floppyDisk, size: 15),
                            label: const Text(
                              'ذخیره فایل',
                              style: TextStyle(
                                fontFamily: 'PeydaFaNum',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              setDialogState(() => isGenerating = true);
                              Navigator.pop(ctx);
                              await _performExport(selectedFormat, selectedPeriod, shareAfterExport: true);
                            },
                            icon: const FaIcon(FontAwesomeIcons.shareNodes, size: 15),
                            label: const Text(
                              'اشتراک‌گذاری',
                              style: TextStyle(
                                fontFamily: 'PeydaFaNum',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'لغو',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _performExport(
    ExportFormat format,
    ExportPeriod period, {
    bool shareAfterExport = false,
  }) async {
    try {
      print('==================== FLOW EXPORT START ====================');
      print('Export format requested: $format');
      print('Export period requested: ${period.code}');
      print('Share requested: $shareAfterExport');

      final exportService = TransactionExportService(_transactionRepository!);
      final result = await exportService.exportTransactions(
        format,
        period: period,
      );

      String? savedPath;
      if (!shareAfterExport) {
        try {
          savedPath = await exportService.saveExportFile(result);
        } catch (e) {
          print('FileSaver notice (full app restart required for native plugin): $e');
        }
      } else {
        try {
          await exportService.shareExportFile(result);
        } catch (e) {
          print('SharePlus notice (full app restart required for native plugin): $e');
        }
      }

      print('Export success! Total items: ${result.count}, File path: ${result.file.path}');
      print('==================== FLOW EXPORT END ======================');

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: ui.TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            backgroundColor: Theme.of(context).colorScheme.brightness == Brightness.dark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
            title: Row(
              children: [
                const FaIcon(FontAwesomeIcons.circleCheck, color: Colors.green, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'خروجی موفق (${result.count} تراکنش)',
                    style: const TextStyle(fontFamily: 'PeydaFaNum', fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'بازه: ${period.label}',
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  savedPath != null
                      ? 'فایل خروجی با موفقیت ذخیره شد:'
                      : 'فایل خروجی ایجاد شد:',
                  style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
                    ),
                  ),
                  child: SelectableText(
                    savedPath ?? result.file.path,
                    style: const TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            actionsPadding: const EdgeInsets.all(16),
            actions: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await exportService.shareExportFile(result);
                            } catch (e) {
                              if (mounted) {
                                showGlassyToast(context, 'برای اشتراک‌گذاری، اپلیکیشن را مجدداً اجرا (Stop & Run) کنید', type: NotificationType.warning);
                              }
                            }
                          },
                          icon: const FaIcon(FontAwesomeIcons.shareNodes, size: 15),
                          label: const Text('اشتراک‌گذاری', style: TextStyle(fontFamily: 'PeydaFaNum', fontWeight: FontWeight.bold, fontSize: 12)),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              final res = await exportService.saveExportFile(result);
                              if (mounted && res != null) {
                                showGlassyToast(context, 'فایل با موفقیت ذخیره شد', type: NotificationType.success);
                              }
                            } catch (e) {
                              if (mounted) {
                                showGlassyToast(context, 'مسیر فایل: ${result.file.path}', type: NotificationType.info);
                              }
                            }
                          },
                          icon: const FaIcon(FontAwesomeIcons.floppyDisk, size: 15),
                          label: const Text('ذخیره در سیستم', style: TextStyle(fontFamily: 'PeydaFaNum', fontWeight: FontWeight.bold, fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: result.content));
                            showGlassyToast(context, 'محتوای فایل در حافظه کپی شد', type: NotificationType.success);
                          },
                          icon: const FaIcon(FontAwesomeIcons.copy, size: 15),
                          label: const Text('کپی متن', style: TextStyle(fontFamily: 'PeydaFaNum', fontWeight: FontWeight.bold, fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('تایید و بستن', style: TextStyle(fontFamily: 'PeydaFaNum', fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } catch (e, stackTrace) {
      print('==================== FLOW EXPORT ERROR ====================');
      print('Export failed with error: $e');
      print('Stack trace:\n$stackTrace');
      print('===========================================================');
      if (mounted) {
        showGlassyToast(context, 'خطا در خروجی گرفتن: $e', type: NotificationType.error);
      }
    }
  }



  void _showResetConfirmDialog() async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: ui.TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'حذف اطلاعات اپلیکیشن؟',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'این عملیات تنها اطلاعات حساب‌ها و تراکنش‌های درون اپلیکیشن را پاک می‌کند.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 14,
              height: 1.6,
            ),
          ),
          actionsPadding: const EdgeInsets.all(20),
          actions: [
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'حذف اطلاعات',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    child: Text(
                      'لغو',
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    
    if (confirm == true && mounted) {
      final db = ref.read(databaseProvider);
      await db.delete(db.transactions).go();
      await db.delete(db.smsMessages).go();
      await db.delete(db.bankConnections).go();
      await db.delete(db.accounts).go();
      
      if (mounted) {
        showGlassyToast(
          context,
          'پایگاه داده با موفقیت بازنشانی شد',
          type: NotificationType.success,
        );
        setState(() {});
      }
    }
  }

  Widget _buildTransactionItem(
    BuildContext context,
    Transaction t,
    ColorScheme colorScheme,
    NumberFormat formatter,
    bool isDark,
  ) {
    final isTransfer = t.direction == 'transfer';
    final isExpense = t.amount < 0;
    final amountColor = isTransfer
        ? const Color(0xFF2196F3)
        : (isExpense ? Colors.red : Colors.green);

    String bankLabel = '';
    IconData bankIcon = Icons.account_balance;
    Color brandColor = colorScheme.primary;

    if (t.bankConnectionId != null) {
      if (t.type.contains('blu') || t.title?.contains('بلو') == true || t.description?.contains('بلو') == true) {
        bankLabel = 'بلوبانک';
        brandColor = const Color(0xFF51A2FF);
      } else {
        bankLabel = 'بانک صادرات';
        brandColor = const Color(0xFF0D9488);
      }
    } else {
      bankLabel = 'حساب پیش‌فرض';
    }

    String categoryLabel = 'بدون دسته‌بندی';
    if (isTransfer) {
      categoryLabel = 'انتقال';
    } else if (t.type == 'income' || t.type == 'transferIn') {
      categoryLabel = 'واریز / دریافت';
    } else if (t.type == 'expense' || t.type == 'transferOut') {
      categoryLabel = 'خرید / پرداخت';
    }

    final titleText = t.title ?? bankLabel;
    final dateFormatted = formatJalaliDateTime(t.createdAt);

    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          backgroundColor: isDark
              ? const Color(0xFF1E1E1E)
              : Colors.white,
          builder: (ctx) => TransactionDetailSheet(
            transaction: t,
            transactionRepository: _transactionRepository!,
            categoryRepository: _categoryRepository!,
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.2),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: brandColor.withValues(alpha: 0.1),
              child: Icon(bankIcon, color: brandColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (t.note != null && t.note!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      t.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'PeydaFaNum',
                        fontSize: 12,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    dateFormatted,
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isExpense ? "" : "+"}${formatter.format(t.amount)}',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: amountColor,
                  ),
                ),
                if (t.balanceAfter != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'موجودی: ${formatter.format(t.balanceAfter)}',
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                ],
                const SizedBox(height: 4),
                Text(
                  '$bankLabel • $categoryLabel',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoneyTab(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.decimalPattern('fa');
    final isDark = colorScheme.brightness == Brightness.dark;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: StreamBuilder<List<Transaction>>(
              stream: _transactionRepository!.watchAllTransactions(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final transactions = snapshot.data ?? [];
                
                if (transactions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_toggle_off, size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        Text(
                          'هیچ تراکنشی یافت نشد',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 8),
                  itemCount: transactions.length + 1,
                  itemBuilder: (context, index) {
                    if (index == transactions.length) {
                      return const SizedBox(height: 120);
                    }
                    
                    return _buildTransactionItem(
                      context,
                      transactions[index],
                      colorScheme,
                      formatter,
                      isDark,
                    );
                  },
                );
              },
            ),
          ),
        ],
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
