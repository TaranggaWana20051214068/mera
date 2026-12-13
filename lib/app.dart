import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/services/app_lock_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/mera_theme.dart';
import 'features/calendar/presentation/calendar_page.dart';
import 'features/cycle/presentation/cycle_providers.dart';
import 'features/cycle/presentation/home_page.dart';
import 'features/onboarding/presentation/onboarding_page.dart';
import 'features/settings/presentation/settings_page.dart';
import 'features/settings/presentation/settings_provider.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'features/stats/presentation/stats_page.dart';

/// Menjadwalkan ulang pengingat setiap kali data/pengaturan berubah.
final reminderSyncProvider = Provider<void>((ref) {
  final s = ref.watch(cycleSummaryProvider);
  NotificationService.instance.syncReminders(
    upcomingPeriods: [for (final p in s.projections) p.nextPeriod],
    upcomingFertileStarts: [for (final p in s.projections) p.fertileStart],
    settings: s.settings,
  );
});

class MeraApp extends ConsumerWidget {
  const MeraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(reminderSyncProvider);
    final themePref = ref.watch(settingsProvider.select((s) => s.themeMode));
    final onboardingDone =
        ref.watch(settingsProvider.select((s) => s.onboardingCompleted));
    final hasAnyLogs = ref.watch(cycleLogsProvider.select((l) => l.isNotEmpty));
    final showOnboarding = !onboardingDone && !hasAnyLogs;
    final themeMode = switch (themePref) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return MaterialApp(
      title: 'Mera',
      debugShowCheckedModeBanner: false,
      theme: MeraTheme.light(),
      darkTheme: MeraTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MeraSplashGate(
        child: _AppLockGate(
          child: showOnboarding ? const OnboardingPage() : const _Shell(),
        ),
      ),
    );
  }
}

class _AppLockGate extends ConsumerStatefulWidget {
  const _AppLockGate({required this.child});
  final Widget child;

  @override
  ConsumerState<_AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<_AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _authenticating = false;
  bool _wasPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (ref.read(settingsProvider).appLockEnabled) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = ref.read(settingsProvider).appLockEnabled;
    if (!enabled) return;

    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
      if (!_authenticating && !_locked) {
        setState(() => _locked = true);
      }
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      if (!_authenticating) {
        if (!_locked) setState(() => _locked = true);
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_authenticating) return;
    _authenticating = true;
    final ok = await AppLockService.instance.authenticate();
    _authenticating = false;
    if (!mounted) return;
    if (ok) {
      setState(() => _locked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(settingsProvider.select((s) => s.appLockEnabled));
    if (!enabled || !_locked) return widget.child;

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 36,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Mera',
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aplikasi terkunci untuk menjaga privasimu.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _authenticate,
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: const Text('Buka Kunci'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  static const _pages = [
    HomePage(),
    CalendarPage(),
    StatsPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Kalender'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Statistik'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Pengaturan'),
        ],
      ),
    );
  }
}
