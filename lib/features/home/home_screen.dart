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
import 'package:flow/database/app_database.dart';
import 'package:flow/database/repositories/transaction_repository.dart';
import 'package:flow/features/banks/services/bank_connection_repository.dart';
import 'package:flow/features/banks/services/sms_sync_service.dart';
import 'package:flow/features/home/widgets/bank_card.dart';
import 'package:flow/core/utils/snackbar_utils.dart';
import 'package:flow/main.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/analytics_tab.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 1; // Starts on Home (index 1)
  bool _isBalanceVisible = true;
  bool _isPrivacyLocked = false;
  bool _isRefreshing = false;
  int _smsLimit = 500;
  TransactionRepository? _transactionRepository;
  BankConnectionRepository? _bankConnectionRepository;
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
    _smsSyncService = SmsSyncService(db);
    _connectionsStream = _bankConnectionRepository!.watchConnections();
    _loadSmsLimit();
  }

  Future<void> _loadSmsLimit() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _smsLimit = prefs.getInt('sms_scan_limit') ?? 500;
    });
  }

  Future<void> _saveSmsLimit(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sms_scan_limit', value);
    setState(() {
      _smsLimit = value;
    });
  }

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

                        final resultMessage = await _smsSyncService.syncMessages(limit: _smsLimit);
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

                        final resultMessage = await _smsSyncService.syncMessages(limit: _smsLimit);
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
                index: _currentIndex,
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
    final isSelected = _currentIndex == index;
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
          setState(() {
            _currentIndex = index;
          });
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
      final resultMessage = await _smsSyncService.syncMessages(limit: _smsLimit);
      if (mounted) {
        dismissLoading();
        final isSuccess = resultMessage.startsWith('همگام‌سازی انجام شد');
        showGlassyToast(
          context,
          resultMessage,
          type: isSuccess ? NotificationType.success : NotificationType.warning,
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
    } finally {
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
                              setState(() {
                                if (_isPrivacyLocked) {
                                  showGlassyToast(context, 'قفل حریم خصوصی فعال است', type: NotificationType.info);
                                  return;
                                }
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
                        const SizedBox(height: 2),
                        StreamBuilder<int?>(
                          stream: _transactionRepository!.watchTotalBalance(),
                          builder: (context, snapshot) {
                            final balance = snapshot.data ?? 0;
                            return Center(
                              child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (_isPrivacyLocked) {
                                        showGlassyToast(context, 'قفل حریم خصوصی فعال است', type: NotificationType.info);
                                        return;
                                      }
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
                                      const SizedBox(width: 8),
                                      Text(
                                        'تومان',
                                        style: TextStyle(
                                          fontFamily: 'PeydaFaNum',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurfaceVariant,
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
                          isBalanceVisible: _isBalanceVisible,
                        );
                      },
                    );
                  },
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
                    child: _buildGridSettingCard(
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
                    child: _buildGridSettingCard(
                      icon: _isPrivacyLocked ? FontAwesomeIcons.lock : FontAwesomeIcons.lockOpen,
                      title: 'قفل حریم خصوصی',
                      subtitle: 'مخفی‌سازی موجودی',
                      isOn: _isPrivacyLocked,
                      onTap: () {
                        setState(() {
                          _isPrivacyLocked = !_isPrivacyLocked;
                          if (_isPrivacyLocked) {
                            _isBalanceVisible = false;
                          }
                        });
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
                          value: _smsLimit,
                          isDense: true,
                          icon: FaIcon(
                            FontAwesomeIcons.chevronDown,
                            size: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                          dropdownColor: colorScheme.surface,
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
                              _saveSmsLimit(value);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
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

  Widget _buildGridSettingCard({
    required FaIconData icon,
    required String title,
    required String subtitle,
    required bool isOn,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final activeBg = const Color(0xFF51A2FF).withValues(alpha: 0.15);
    final inactiveBg = isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02);
    final activeBorder = const Color(0xFF51A2FF);
    final inactiveBorder = colorScheme.outlineVariant.withValues(alpha: 0.3);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isOn ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isOn ? activeBorder : inactiveBorder,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
              child: FaIcon(
                icon,
                key: ValueKey<FaIconData>(icon),
                color: isOn ? const Color(0xFF51A2FF) : colorScheme.onSurfaceVariant,
                size: 24,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'PeydaFaNum',
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'PeydaFaNum',
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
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
                    
                    final t = transactions[index];
                    final isExpense = t.amount < 0;
                    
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
                    if (t.type == 'income' || t.type == 'transferIn') {
                      categoryLabel = 'واریز / دریافت';
                    } else if (t.type == 'expense' || t.type == 'transferOut') {
                      categoryLabel = 'خرید / پرداخت';
                    }
                    
                    final titleText = t.title ?? bankLabel;
                    final dateFormatted = DateFormat('yyyy/MM/dd HH:mm').format(t.createdAt);

                    return Container(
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
                                  color: isExpense ? Colors.red : Colors.green,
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
