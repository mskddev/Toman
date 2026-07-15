import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeState {
  final int currentIndex;
  final bool isBalanceVisible;
  final bool isPrivacyLocked;
  final int smsLimit;

  HomeState({
    this.currentIndex = 1,
    this.isBalanceVisible = true,
    this.isPrivacyLocked = false,
    this.smsLimit = 500,
  });

  HomeState copyWith({
    int? currentIndex,
    bool? isBalanceVisible,
    bool? isPrivacyLocked,
    int? smsLimit,
  }) {
    return HomeState(
      currentIndex: currentIndex ?? this.currentIndex,
      isBalanceVisible: isBalanceVisible ?? this.isBalanceVisible,
      isPrivacyLocked: isPrivacyLocked ?? this.isPrivacyLocked,
      smsLimit: smsLimit ?? this.smsLimit,
    );
  }
}

class HomeNotifier extends Notifier<HomeState> {
  @override
  HomeState build() {
    _loadSmsLimit();
    return HomeState();
  }

  void setTabIndex(int index) {
    state = state.copyWith(currentIndex: index);
  }

  void toggleBalanceVisibility() {
    if (state.isPrivacyLocked) return;
    state = state.copyWith(isBalanceVisible: !state.isBalanceVisible);
  }

  void togglePrivacyLock() {
    final newState = !state.isPrivacyLocked;
    state = state.copyWith(
      isPrivacyLocked: newState,
      isBalanceVisible: newState ? false : state.isBalanceVisible,
    );
  }

  Future<void> _loadSmsLimit() async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(smsLimit: prefs.getInt('sms_scan_limit') ?? 500);
  }

  Future<void> updateSmsLimit(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sms_scan_limit', value);
    state = state.copyWith(smsLimit: value);
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeState>(HomeNotifier.new);
