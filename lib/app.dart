import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/providers/translation_provider.dart';
import 'core/providers/cache_provider.dart';
import 'core/providers/tab_provider.dart';
import 'core/theme/app_colors.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/home/home_provider.dart';
import 'features/home/home_screen.dart';
import 'features/workout/active_workout_provider.dart';
import 'features/workout/active_workout_screen.dart';
import 'features/workout/rest_timer_provider.dart';
import 'features/workout/routine_provider.dart';
import 'features/workout/routines_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/stats/stats_provider.dart';
import 'features/ai_coach/ai_chat_screen.dart';
import 'features/ai_coach/ai_chat_provider.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  final Set<int> _visitedTabs = {0};

  void _onTabChanged(int i) {
    final alreadyVisited = _visitedTabs.contains(i);
    if (!alreadyVisited) {
      setState(() => _visitedTabs.add(i));
    }
    ref.read(activeTabProvider.notifier).state = i;
    // Reload data when switching back to an already-mounted tab
    if (alreadyVisited) {
      if (i == 0) ref.read(homeProvider.notifier).load();
      if (i == 1) ref.read(routineProvider.notifier).load();
      if (i == 2) ref.read(statsProvider.notifier).load();
      if (i == 3) ref.read(aiChatProvider.notifier).refreshContext();
    }
  }

  static const _screens = [
    HomeScreen(),
    RoutinesScreen(),
    StatsScreen(),
    AiChatScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final isRecovery = ref.watch(passwordRecoveryProvider);
    final lang = ref.watch(languageProvider);
    final cacheInit = user != null ? ref.watch(cacheInitProvider) : null;
    final currentIndex =
        ref.watch(activeTabProvider).clamp(0, _screens.length - 1);
    _visitedTabs.add(currentIndex);

    final mainScaffold = Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: List.generate(
          _screens.length,
          (i) => _visitedTabs.contains(i) ? _screens[i] : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _LiveWorkoutMiniBar(),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1.0),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 62,
                child: Row(
                  children: [
                    _TelemetryNavItem(
                      icon: Icons.today_outlined,
                      selectedIcon: Icons.today_rounded,
                      label: lang == AppLanguage.th ? 'วันนี้' : 'Today',
                      selected: currentIndex == 0,
                      onTap: () => _onTabChanged(0),
                    ),
                    _TelemetryNavItem(
                      icon: Icons.view_list_outlined,
                      selectedIcon: Icons.view_list_rounded,
                      label: lang == AppLanguage.th ? 'ตาราง' : 'Routines',
                      selected: currentIndex == 1,
                      onTap: () => _onTabChanged(1),
                    ),
                    _TelemetryNavItem(
                      icon: Icons.trending_up_outlined,
                      selectedIcon: Icons.trending_up_rounded,
                      label: lang == AppLanguage.th ? 'สถิติ' : 'Progress',
                      selected: currentIndex == 2,
                      onTap: () => _onTabChanged(2),
                    ),
                    _TelemetryNavItem(
                      icon: Icons.sports_outlined,
                      selectedIcon: Icons.sports_rounded,
                      label: lang.tr('nav_ai'),
                      selected: currentIndex == 3,
                      onTap: () => _onTabChanged(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return MaterialApp(
      title: 'LIFT',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: _theme(ThemeMode.light),
      darkTheme: _theme(ThemeMode.light),
      home: isRecovery
          ? const ResetPasswordScreen()
          : user == null
          ? const LoginScreen()
          : cacheInit?.when(
                  data: (_) => mainScaffold,
                  loading: () => Scaffold(
                    body: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            lang == AppLanguage.th
                                ? 'กำลังโหลดข้อมูลจากคลาวด์...'
                                : 'Loading data from cloud...',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  error: (err, stack) => Scaffold(
                    body: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 40,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            lang == AppLanguage.th
                                ? 'เกิดข้อผิดพลาดในการโหลดข้อมูล'
                                : 'Error loading data from cloud',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => ref.refresh(cacheInitProvider),
                            child: Text(
                              lang == AppLanguage.th ? 'ลองใหม่' : 'Retry',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ) ??
                const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
    );
  }

  ThemeData _theme(ThemeMode mode) {
    const bg = AppColors.bg;
    const surfaceSolid = AppColors.surface;
    const border = AppColors.border;
    const accent = AppColors.primary;
    const onAccent = AppColors.onPrimary;
    const textPrimary = AppColors.textPrimary;
    const textMuted = AppColors.textMuted;
    const textSecondary = AppColors.textSecondary;

    const brightness = Brightness.light;

    final cs = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
        .copyWith(
          primary: accent,
          onPrimary: onAccent,
          secondary: AppColors.secondary,
          onSecondary: AppColors.onSecondary,
          tertiary: AppColors.tertiary,
          onTertiary: AppColors.onTertiary,
          error: AppColors.error,
          onError: AppColors.onError,
          surface: surfaceSolid,
          surfaceContainerHighest: AppColors.surfaceElevated,
          outline: border,
          onSurface: textPrimary,
        );

    final baseTextTheme = GoogleFonts.sarabunTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(bodyColor: textPrimary, displayColor: textPrimary);

    final textTheme = baseTextTheme.copyWith(
      displayLarge: GoogleFonts.barlowCondensed(
        textStyle: baseTextTheme.displayLarge,
        color: textPrimary,
      ),
      displayMedium: GoogleFonts.barlowCondensed(
        textStyle: baseTextTheme.displayMedium,
        color: textPrimary,
      ),
      headlineLarge: GoogleFonts.barlowCondensed(
        textStyle: baseTextTheme.headlineLarge,
        color: textPrimary,
      ),
      headlineMedium: GoogleFonts.barlowCondensed(
        textStyle: baseTextTheme.headlineMedium,
        color: textPrimary,
      ),
      bodyLarge: GoogleFonts.sarabun(
        textStyle: baseTextTheme.bodyLarge,
        color: textPrimary,
      ),
      bodyMedium: GoogleFonts.sarabun(
        textStyle: baseTextTheme.bodyMedium,
        color: textSecondary,
      ),
      bodySmall: GoogleFonts.sarabun(
        textStyle: baseTextTheme.bodySmall,
        color: textMuted,
      ),
      labelLarge: GoogleFonts.sarabun(
        textStyle: baseTextTheme.labelLarge,
        color: textPrimary,
      ),
      labelMedium: GoogleFonts.sarabun(
        textStyle: baseTextTheme.labelMedium,
        color: textSecondary,
      ),
      labelSmall: GoogleFonts.sarabun(
        textStyle: baseTextTheme.labelSmall,
        color: textMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: cs,
      textTheme: textTheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: AppColors.bg,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.barlowCondensed(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: const IconThemeData(color: textMuted),
        actionsIconTheme: const IconThemeData(color: textMuted),
      ),
      cardTheme: CardThemeData(
        color: surfaceSolid,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border, width: 1.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        isDense: true,
        labelStyle: const TextStyle(color: textMuted),
        hintStyle: const TextStyle(color: textMuted),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1.0, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: 0.18),
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.barlowCondensed(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            );
          }
          return GoogleFonts.barlowCondensed(
            color: textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: accent, size: 24);
          }
          return const IconThemeData(color: textMuted, size: 22);
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: const BorderSide(color: border, width: 1.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1.0),
        ),
        titleTextStyle: GoogleFonts.barlowCondensed(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(color: textMuted),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
      ),
    );
  }
}

class _LiveWorkoutMiniBar extends ConsumerWidget {
  const _LiveWorkoutMiniBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workout = ref.watch(activeWorkoutProvider);
    final timer = ref.watch(restTimerProvider);
    final lang = ref.watch(languageProvider);

    final hasLiveSession =
        workout.session != null && !workout.session!.isFinished;
    if (!hasLiveSession && !timer.isRunning) {
      return const SizedBox.shrink();
    }

    final totalSets = workout.exercises.fold<int>(
      0,
      (sum, ex) => sum + ex.sets.where((s) => !s.isWarmup).length,
    );
    final title = (workout.session?.name?.trim().isNotEmpty ?? false)
        ? workout.session!.name!
        : (lang == AppLanguage.th ? 'เซสชันวันนี้' : "Today's Workout");

    final mins = timer.secondsLeft ~/ 60;
    final secs = timer.secondsLeft % 60;
    final timeStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    void openActiveWorkout() {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
      );
    }

    return Material(
      color: AppColors.surfaceElevated,
      child: InkWell(
        onTap: hasLiveSession ? openActiveWorkout : null,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.border, width: 1.0),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: timer.isRunning
                      ? AppColors.warning
                      : AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.barlowCondensed(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      timer.isRunning
                          ? (lang == AppLanguage.th
                              ? 'กำลังพักระหว่างเซ็ต'
                              : 'Rest timer running')
                          : (lang == AppLanguage.th
                              ? '$totalSets เซ็ต • แตะเพื่อกลับเข้าฝึก'
                              : '$totalSets sets • Tap to resume'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.sarabun(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (timer.isRunning) ...[
                Text(
                  timeStr,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () =>
                      ref.read(restTimerProvider.notifier).skip(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Text(lang.tr('btn_skip')),
                ),
              ] else ...[
                FilledButton(
                  onPressed: openActiveWorkout,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(76, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(lang.tr('home_continue')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TelemetryNavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TelemetryNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: selected ? 24 : 0,
              height: 2,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            Icon(selected ? selectedIcon : icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.barlowCondensed(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
