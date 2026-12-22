import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/database/exercise_dao.dart';
import '../../core/database/session_dao.dart';
import '../../core/providers/unit_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/translation_provider.dart';
import '../workout/active_workout_provider.dart';
import '../workout/active_workout_screen.dart';
import '../workout/routine_provider.dart';
import 'home_provider.dart';
import '../../core/utils/routine_image_helper.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import '../profile/onboarding_metrics_dialog.dart';
import '../profile/profile_screen.dart';

const _thaiDays = [
  'จันทร์',
  'อังคาร',
  'พุธ',
  'พฤหัส',
  'ศุกร์',
  'เสาร์',
  'อาทิตย์',
];
const _thaiMonths = [
  '',
  'ม.ค.',
  'ก.พ.',
  'มี.ค.',
  'เม.ย.',
  'พ.ค.',
  'มิ.ย.',
  'ก.ค.',
  'ส.ค.',
  'ก.ย.',
  'ต.ค.',
  'พ.ย.',
  'ธ.ค.',
];

const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _enMonths = [
  '',
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _fmtVol(double v, bool isLbs) {
  final val = isLbs ? v * kgToLbs : v;
  final unit = isLbs ? 'lbs' : 'kg';
  if (val >= 1000) {
    final k = val / 1000;
    return '${fmtNum(k)}k $unit';
  }
  return '${fmtNum(val)} $unit';
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      OnboardingMetricsDialog.checkAndShow(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeProvider);
    final lang = ref.watch(languageProvider);
    return Scaffold(
      body: SafeArea(
        child: state.isLoading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primary),
                    const SizedBox(height: 14),
                    Text(
                      lang == AppLanguage.th
                          ? 'กำลังโหลดข้อมูลการฝึก...'
                          : 'Loading workout data...',
                      style: GoogleFonts.sarabun(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            : state.error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 40,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            lang == AppLanguage.th
                                ? 'ไม่สามารถโหลดข้อมูลการฝึกได้'
                                : 'Failed to load workout data',
                            style: GoogleFonts.sarabun(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () =>
                                ref.read(homeProvider.notifier).load(),
                            child: Text(
                              lang == AppLanguage.th ? 'ลองใหม่' : 'Retry',
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _HomeBody(state: state),
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  final HomeState state;
  const _HomeBody({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLbs = ref.watch(isLbsProvider);
    final lang = ref.watch(languageProvider);
    final now = DateTime.now();

    final accent = Theme.of(context).colorScheme.primary;
    final textPrimary =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;
    final divider = Theme.of(context).colorScheme.outline;

    final dayStr = lang == AppLanguage.th
        ? _thaiDays[now.weekday - 1]
        : _enDays[now.weekday - 1];
    final monthStr = lang == AppLanguage.th
        ? _thaiMonths[now.month]
        : _enMonths[now.month];
    final dateText = lang == AppLanguage.th
        ? '$dayStr  ${now.day} $monthStr'
        : '$dayStr, ${now.day} $monthStr';

    final hasWorkout = state.hasSessionToday;

    final user = ref.watch(authProvider);
    final displayName =
        (user?.userMetadata?['full_name'] as String?) ??
        (user?.userMetadata?['name'] as String?) ??
        user?.email ??
        'U';
    final initial =
        displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'U';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top bar ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'LIFT',
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                          color: AppColors.textPrimary,
                          height: 1.0,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(left: 3),
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateText,
                    style: GoogleFonts.sarabun(fontSize: 12, color: textMuted),
                  ),
                ],
              ),
              Semantics(
                button: true,
                label: lang.tr('profile_title'),
                child: Material(
                  color: AppColors.surface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Weekly Consistency ────────────────────────────────────
          _ConsistencyCalendar(
            finishedDates: state.finishedDates,
            streak: state.streak,
          ),
          const SizedBox(height: 24),

          // ── Main Body (Conditional) ──────────────────────────────
          Expanded(
            child: hasWorkout
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Telemetry Live Session Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: state.isFinishedToday
                                ? AppColors.border
                                : AppColors.borderHighlight,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              color: state.isFinishedToday
                                                  ? AppColors.textMuted
                                                  : AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            state.isFinishedToday
                                                ? (lang == AppLanguage.th
                                                    ? 'เสร็จสิ้นแล้ว'
                                                    : 'SESSION COMPLETE')
                                                : (lang == AppLanguage.th
                                                    ? 'กำลังฝึกซ้อม'
                                                    : 'LIVE TELEMETRY'),
                                            style: GoogleFonts.barlowCondensed(
                                              fontSize: 12,
                                              color: state.isFinishedToday
                                                  ? textMuted
                                                  : AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        state.sessionName ??
                                            lang.tr('home_ready'),
                                        style: GoogleFonts.barlowCondensed(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                          height: 1.1,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      lang == AppLanguage.th
                                          ? 'เวลาที่ใช้'
                                          : 'ELAPSED',
                                      style: GoogleFonts.barlowCondensed(
                                        fontSize: 11,
                                        letterSpacing: 0.8,
                                        color: textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    _TimerRow(
                                      state: state,
                                      fontSize: 26,
                                      hideDot: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _WorkoutProgressBar(state: state),
                            if (state.todayVolume > 0) ...[
                              const SizedBox(height: 10),
                              _VolumeSummaryRow(state: state, isLbs: isLbs),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, thickness: 0.5, color: divider),
                      const SizedBox(height: 16),
                      Text(
                        lang.tr('home_today'),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Active/Completed Exercise List
                      Expanded(
                        child: _ExerciseList(state: state, isLbs: isLbs),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Hero Motivation Header
                        Text(
                          lang == AppLanguage.th
                              ? 'พร้อมลุยวันนี้หรือยัง?'
                              : 'READY TO LIFT?',
                          style: GoogleFonts.barlowCondensed(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: textPrimary,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lang == AppLanguage.th
                              ? 'เลือกตารางฝึกด้านล่าง หรือกดเริ่มเพื่อบันทึกเซสชัน'
                              : 'Pick a routine below or tap Start to begin',
                          style: GoogleFonts.sarabun(
                            fontSize: 13,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        // Stats Summary Dashboard (Weekly Volume + Monthly Goal Bento)
                        _StatsSummaryDashboard(state: state, isLbs: isLbs),
                        const SizedBox(height: 24),
                        // Routines Carousel header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang == AppLanguage.th
                                  ? 'ตารางฝึกของฉัน'
                                  : 'MY ROUTINES',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Routines Carousel
                        const _RoutinesCarousel(),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          // ── Action buttons ────────────────────────────────────────
          _buildActions(context, ref, lang, accent),
        ],
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    WidgetRef ref,
    AppLanguage lang,
    Color accent,
  ) {
    if (state.isFinishedToday) {
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _viewFinished(context, ref),
                child: Text(lang.tr('home_view_summary')),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: () => _reopen(context, ref),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit_outlined, size: 15),
                  const SizedBox(width: 6),
                  Text(lang.tr('home_edit')),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (state.hasSessionToday) {
      return Row(
        children: [
          // Finish Workout
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _finish(context, ref, lang, accent),
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent.withValues(alpha: 0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  lang == AppLanguage.th ? 'เสร็จสิ้นการฝึก' : 'Finish',
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Continue Workout
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: () => _continue(context, ref),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  lang == AppLanguage.th ? 'บันทึกต่อ' : 'Continue',
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: () => _start(context, ref, lang),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          lang == AppLanguage.th ? 'เริ่มการฝึก' : 'Start Workout',
          style: GoogleFonts.barlowCondensed(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    AppLanguage lang,
  ) async {
    final result = await showDialog<({String? name, List<String> exercises})>(
      context: context,
      builder: (_) => const _WorkoutNameDialog(),
    );
    if (!context.mounted) return;
    final name = result?.name;
    final exercises = result?.exercises ?? [];
    if (exercises.isNotEmpty) {
      if (ref.read(activeWorkoutProvider).isLoading) return;
      await ref
          .read(activeWorkoutProvider.notifier)
          .startSessionFromTemplate(name, exercises);
    } else {
      await ref.read(activeWorkoutProvider.notifier).startSession(name: name);
    }
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
      );
      ref.read(homeProvider.notifier).load();
    }
  }

  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    await ref.read(activeWorkoutProvider.notifier).loadTodaySession();
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
      );
      ref.read(homeProvider.notifier).load();
    }
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(homeProvider.notifier).reopenSession();
      await ref.read(activeWorkoutProvider.notifier).loadTodaySession();
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
      );
      ref.read(homeProvider.notifier).load();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reopening workout: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _viewFinished(BuildContext context, WidgetRef ref) async {
    await ref.read(activeWorkoutProvider.notifier).loadTodaySession();
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ActiveWorkoutScreen(readOnly: true),
        ),
      );
    }
  }

  Future<void> _finish(
    BuildContext context,
    WidgetRef ref,
    AppLanguage lang,
    Color accent,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          lang == AppLanguage.th
              ? 'เสร็จสิ้นการออกกำลังกาย?'
              : 'Finish Workout?',
        ),
        content: Text(
          lang == AppLanguage.th
              ? 'ข้อมูลทั้งหมดที่บันทึกไปจะถูกเก็บไว้เรียบร้อยแล้ว\nจะไม่สามารถเพิ่มท่าหรือ set ได้อีกสำหรับวันนี้'
              : 'All logged data is saved.\nYou will not be able to add exercises or sets today.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang.tr('btn_cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            child: Text(lang.tr('home_finish')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        ref.read(activeWorkoutProvider.notifier).clearSession();
        await ref.read(homeProvider.notifier).finishSession();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error finishing workout: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, size: 16, color: accent),
                const SizedBox(width: 8),
                Text(
                  lang.tr('home_finished_today_alert'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color:
                        Theme.of(context).textTheme.bodyLarge?.color ??
                        AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            backgroundColor:
                Theme.of(context).cardTheme.color ?? AppColors.surface,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

// ─── Timer Row ────────────────────────────────────────────────────────────────

class _TimerRow extends ConsumerStatefulWidget {
  final HomeState state;
  final double? fontSize;
  final bool hideDot;
  const _TimerRow({required this.state, this.fontSize, this.hideDot = false});

  @override
  ConsumerState<_TimerRow> createState() => _TimerRowState();
}

class _TimerRowState extends ConsumerState<_TimerRow> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(_TimerRow old) {
    super.didUpdateWidget(old);
    if (old.state.sessionStartedAt != widget.state.sessionStartedAt ||
        old.state.sessionFinishedAt != widget.state.sessionFinishedAt) {
      _stopTimer();
      _startTimer();
    }
  }

  void _startTimer() {
    final s = widget.state;
    if (s.sessionStartedAt != null && s.sessionFinishedAt == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final hasSession = s.sessionStartedAt != null;
    final isActive = hasSession && s.sessionFinishedAt == null;

    final accent = Theme.of(context).colorScheme.primary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    String timerStr = '--:--';
    if (hasSession) {
      final startDt = DateTime.fromMillisecondsSinceEpoch(s.sessionStartedAt!);
      final endDt = s.sessionFinishedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(s.sessionFinishedAt!)
          : _now;
      timerStr = _fmt(endDt.difference(startDt));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.hideDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? accent : textMuted,
            ),
          ),
          const SizedBox(width: 10),
        ],
        Text(
          timerStr,
          style: GoogleFonts.jetBrainsMono(
            fontSize: widget.fontSize ?? 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: isActive ? accent : textMuted,
            shadows: isActive
                ? [Shadow(color: accent.withValues(alpha: 0.4), blurRadius: 14)]
                : null,
          ),
        ),
      ],
    );
  }
}

// ─── Workout Name Dialog ──────────────────────────────────────────────────────

typedef _Template = ({String name, int sessionId, List<String> exercises});

class _WorkoutNameDialog extends ConsumerStatefulWidget {
  const _WorkoutNameDialog();

  @override
  ConsumerState<_WorkoutNameDialog> createState() => _WorkoutNameDialogState();
}

class _WorkoutNameDialogState extends ConsumerState<_WorkoutNameDialog> {
  final _ctrl = TextEditingController();
  List<_Template> _templates = [];
  String? _selectedName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sessionDao = SessionDao();
    final exerciseDao = ExerciseDao();
    final sessions = await sessionDao.getRecentNamedSessions(limit: 20);
    final templates = await Future.wait(
      sessions.map((s) async {
        final exs = await exerciseDao.getBySession(s.id!);
        return (
          name: s.name!,
          sessionId: s.id!,
          exercises: exs.map((e) => e.name).toList(),
        );
      }),
    );
    if (mounted) setState(() => _templates = templates);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _pick(_Template t) => setState(() {
    _ctrl.text = t.name;
    _selectedName = t.name;
  });

  List<String> get _selectedExercises => _selectedName == null
      ? []
      : (_templates
            .firstWhere(
              (t) => t.name == _selectedName,
              orElse: () => (name: '', sessionId: 0, exercises: []),
            )
            .exercises);

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final textPrimary =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;
    final border = Theme.of(context).colorScheme.outline;
    final surface =
        Theme.of(context).inputDecorationTheme.fillColor ??
        AppColors.inputBg;

    return AlertDialog(
      title: Text(lang.tr('dialog_program_title')),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: _templates.isEmpty,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: lang.tr('dialog_program_hint'),
              ),
              onSubmitted: (_) => Navigator.pop(context, (
                name: _ctrl.text,
                exercises: _selectedExercises,
              )),
              onChanged: (_) {
                if (_selectedName != null) setState(() => _selectedName = null);
              },
            ),
            if (_templates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                lang.tr('dialog_program_past'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _templates.map((t) {
                      final selected = _selectedName == t.name;
                      return GestureDetector(
                        onTap: () => _pick(t),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? accent.withValues(alpha: 0.1)
                                : surface,
                            border: Border.all(
                              color: selected ? accent : border,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? accent : textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, (name: '', exercises: <String>[])),
          child: Text(lang.tr('btn_skip')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (
            name: _ctrl.text,
            exercises: _selectedExercises,
          )),
          child: Text(lang.tr('btn_start')),
        ),
      ],
    );
  }
}

// ─── Volume Summary Row ───────────────────────────────────────────────────────

class _VolumeSummaryRow extends ConsumerWidget {
  final HomeState state;
  final bool isLbs;
  const _VolumeSummaryRow({required this.state, required this.isLbs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    final vol = _fmtVol(state.todayVolume, isLbs);
    final last = state.lastSessionVolume;

    String? changeStr;
    Color changeColor = textMuted;
    if (last > 0) {
      final pct = (state.todayVolume - last) / last * 100;
      final sign = pct >= 0 ? '+' : '';
      changeStr = '$sign${pct.toStringAsFixed(1)}%';
      changeColor = pct >= 0 ? accent : AppColors.error;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '$vol total',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textMuted,
              ),
            ),
            if (changeStr != null) ...[
              const SizedBox(width: 6),
              Text(
                changeStr,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: changeColor,
                ),
              ),
              Text(
                lang.tr('home_vs_prev'),
                style: TextStyle(fontSize: 11, color: textMuted),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ─── Exercise List ────────────────────────────────────────────────────────────

class _ExerciseList extends ConsumerStatefulWidget {
  final HomeState state;
  final bool isLbs;
  const _ExerciseList({required this.state, required this.isLbs});

  @override
  ConsumerState<_ExerciseList> createState() => _ExerciseListState();
}

class _ExerciseListState extends ConsumerState<_ExerciseList> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final textPrimary =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    final exercises = widget.state.todayExercises;
    final hasWorkout =
        widget.state.hasSessionToday || widget.state.isFinishedToday;

    if (!hasWorkout) {
      return Center(
        child: Text(
          lang.tr('home_not_started'),
          style: TextStyle(fontSize: 13, color: textMuted),
        ),
      );
    }
    if (exercises.isEmpty) {
      return Center(
        child: Text(
          widget.state.isFinishedToday
              ? (lang == AppLanguage.th ? 'เสร็จสิ้น' : 'Finished')
              : lang.tr('home_warming_up'),
          style: TextStyle(fontSize: 13, color: textMuted),
        ),
      );
    }

    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    const initialCap = 4;
    final hasOverflow = exercises.length > initialCap;
    final visibleExercises = _showAll
        ? exercises
        : exercises.take(initialCap).toList();
    final hiddenCount = exercises.length - visibleExercises.length;

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: visibleExercises.length + (hasOverflow ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        if (hasOverflow && i == visibleExercises.length) {
          return TextButton.icon(
            onPressed: () => setState(() => _showAll = !_showAll),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 6),
              minimumSize: const Size(0, 34),
            ),
            icon: Icon(
              _showAll ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 18,
              color: accent,
            ),
            label: Text(
              _showAll
                  ? (lang == AppLanguage.th ? 'ย่อรายการ' : 'Show less')
                  : (lang == AppLanguage.th
                      ? 'ดูเพิ่มเติมอีก $hiddenCount ท่า'
                      : 'Show $hiddenCount more'),
              style: GoogleFonts.sarabun(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          );
        }

        final ex = visibleExercises[i];
        final w = widget.isLbs ? ex.avgWeight * kgToLbs : ex.avgWeight;
        final unit = widget.isLbs ? 'lbs' : 'kg';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.name,
                      style: GoogleFonts.sarabun(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${fmtNum(w)} $unit',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            color: textMuted,
                          ),
                        ),
                        if (ex.hasPrToday) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tertiary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PR',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onTertiary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${ex.setCount}',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    lang == AppLanguage.th ? 'เซ็ต' : 'sets',
                    style: GoogleFonts.sarabun(fontSize: 11, color: textMuted),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Consistency Calendar Widget ──────────────────────────────────────────

class _ConsistencyCalendar extends ConsumerWidget {
  final Set<String> finishedDates;
  final int streak;
  const _ConsistencyCalendar({required this.finishedDates, this.streak = 0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final textMuted = theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final textPrimary = theme.textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));

    final thaiShortDays = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'];
    final enShortDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              lang == AppLanguage.th
                  ? 'ความสม่ำเสมอสัปดาห์นี้'
                  : 'WEEKLY CONSISTENCY',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: textMuted,
              ),
            ),
            if (streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 13,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      lang == AppLanguage.th
                          ? '$streak วันต่อเนื่อง'
                          : '$streak DAY STREAK',
                      style: GoogleFonts.barlowCondensed(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (index) {
            final day = weekDays[index];
            final dayLabel = lang == AppLanguage.th
                ? thaiShortDays[index]
                : enShortDays[index];
            final dateStr =
                '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
            final isCompleted = finishedDates.contains(dateStr);
            final isToday =
                day.day == now.day &&
                day.month == now.month &&
                day.year == now.year;

            return Column(
              children: [
                Text(
                  dayLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isToday ? accent : textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.primary
                        : (isToday
                            ? AppColors.secondary.withValues(alpha: 0.15)
                            : Colors.transparent),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCompleted
                          ? AppColors.primary
                          : (isToday
                              ? AppColors.secondary
                              : theme.colorScheme.outline.withValues(
                                  alpha: 0.35,
                                )),
                      width: isCompleted || isToday ? 1.5 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isCompleted
                      ? const Icon(Icons.check, size: 16, color: AppColors.onPrimary)
                      : Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isToday
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isToday ? accent : textPrimary,
                          ),
                        ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

// ─── Stats Summary Dashboard Widget ──────────────────────────────────────────

class _StatsSummaryDashboard extends ConsumerStatefulWidget {
  final HomeState state;
  final bool isLbs;
  const _StatsSummaryDashboard({required this.state, required this.isLbs});

  @override
  ConsumerState<_StatsSummaryDashboard> createState() =>
      _StatsSummaryDashboardState();
}

class _StatsSummaryDashboardState
    extends ConsumerState<_StatsSummaryDashboard> {
  int _targetGoal = 12;

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  Future<void> _loadGoal() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _targetGoal = prefs.getInt('monthly_workout_goal') ?? 12;
      });
    }
  }

  Future<void> _saveGoal(int newGoal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('monthly_workout_goal', newGoal);
    if (mounted) {
      setState(() {
        _targetGoal = newGoal;
      });
    }
  }

  Future<void> _showSetGoalDialog(
    BuildContext context,
    AppLanguage lang,
  ) async {
    final controller = TextEditingController(text: _targetGoal.toString());
    int selected = _targetGoal;

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            title: Row(
              children: [
                const Icon(
                  Icons.flag_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Text(
                  lang == AppLanguage.th
                      ? 'กำหนดเป้าหมายรายเดือน'
                      : 'Set Monthly Goal',
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang == AppLanguage.th
                      ? 'เลือกจำนวนวันที่ตั้งใจจะฝึกซ้อมในแต่ละเดือน:'
                      : 'Select target workout days per month:',
                  style: GoogleFonts.sarabun(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [8, 12, 16, 20, 24].map((days) {
                    final isSelected = selected == days;
                    return ChoiceChip(
                      label: Text(
                        '$days ${lang == AppLanguage.th ? 'วัน' : 'days'}',
                        style: GoogleFonts.sarabun(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      onSelected: (val) {
                        if (val) {
                          setDialogState(() {
                            selected = days;
                            controller.text = days.toString();
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.jetBrainsMono(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    labelText: lang == AppLanguage.th
                        ? 'ระบุจำนวนวันเอง'
                        : 'Custom Target Days',
                    labelStyle: GoogleFonts.sarabun(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                    suffixText: lang == AppLanguage.th ? 'วัน' : 'days',
                    suffixStyle: GoogleFonts.sarabun(
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.inputBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                  onChanged: (val) {
                    final parsed = int.tryParse(val);
                    if (parsed != null && parsed > 0 && parsed <= 31) {
                      setDialogState(() {
                        selected = parsed;
                      });
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  lang == AppLanguage.th ? 'ยกเลิก' : 'Cancel',
                  style: GoogleFonts.sarabun(color: AppColors.textMuted),
                ),
              ),
              FilledButton(
                onPressed: () {
                  final customVal = int.tryParse(controller.text.trim());
                  final finalGoal =
                      (customVal != null && customVal > 0 && customVal <= 31)
                      ? customVal
                      : selected;
                  Navigator.pop(ctx, finalGoal);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                ),
                child: Text(
                  lang == AppLanguage.th ? 'บันทึก' : 'Save',
                  style: GoogleFonts.sarabun(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (result != null && result > 0) {
      _saveGoal(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);

    // Monthly Workout calculations
    final now = DateTime.now();
    final currentMonthPrefix =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-';
    final workoutsThisMonth = widget.state.finishedDates
        .where((d) => d.startsWith(currentMonthPrefix))
        .length;
    final goalRatio = _targetGoal > 0
        ? (workoutsThisMonth / _targetGoal).clamp(0.0, 1.0)
        : 0.0;

    // Weekly Volume
    final weeklyVol = _fmtVol(widget.state.thisWeekVolume, widget.isLbs);
    final pct = widget.state.percentChange;
    final volRatio = widget.state.lastWeekVolume > 0
        ? (widget.state.thisWeekVolume / widget.state.lastWeekVolume)
            .clamp(0.0, 1.0)
        : (widget.state.thisWeekVolume > 0 ? 1.0 : 0.0);

    return Row(
      children: [
        // Left Tile: Weekly Volume Telemetry Ring
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CustomPaint(
                    painter: _TelemetryArcPainter(
                      progress: volRatio,
                      color: AppColors.primary,
                      trackColor: AppColors.border,
                    ),
                    child: Center(
                      child: Text(
                        pct != null
                            ? '${pct >= 0 ? '+' : ''}${pct.round()}%'
                            : (widget.state.thisWeekVolume > 0 ? 'ON' : '0%'),
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: pct != null && pct < 0
                              ? AppColors.tertiary
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        lang == AppLanguage.th ? 'วอลุ่มสัปดาห์นี้' : 'WEEK VOL',
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        weeklyVol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        lang == AppLanguage.th ? 'เทียบสัปดาห์ก่อน' : 'vs last wk',
                        style: GoogleFonts.sarabun(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Right Tile: Monthly Goal Telemetry Ring (Tap to Edit)
        Expanded(
          child: InkWell(
            onTap: () => _showSetGoalDialog(context, lang),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: CustomPaint(
                      painter: _TelemetryArcPainter(
                        progress: goalRatio,
                        color: AppColors.secondary,
                        trackColor: AppColors.border,
                      ),
                      child: Center(
                        child: Text(
                          '${(goalRatio * 100).round()}%',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          lang == AppLanguage.th
                              ? 'เป้าหมายเดือนนี้'
                              : 'MONTH GOAL',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.barlowCondensed(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$workoutsThisMonth/$_targetGoal',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          lang == AppLanguage.th ? 'แตะเพื่อปรับเป้า' : 'Tap to edit',
                          style: GoogleFonts.sarabun(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Routines Carousel Widget ──────────────────────────────────────────

class _RoutinesCarousel extends ConsumerWidget {
  const _RoutinesCarousel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final routineState = ref.watch(routineProvider);
    final textMuted = theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final textPrimary = theme.textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    final gradientList = const [
      AppColors.cardGradient,
      LinearGradient(
        colors: [AppColors.primary, AppColors.primaryVariant],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      AppColors.cyanGradient,
    ];

    if (routineState.routines.isEmpty) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: theme.colorScheme.outline, width: 1.0),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              lang == AppLanguage.th
                  ? 'สร้างตารางฝึกซ้อมของคุณ'
                  : 'Create Workout Routines',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              lang == AppLanguage.th
                  ? 'สร้างตารางฝึกได้ง่ายๆ ที่แท็บ "ตาราง"'
                  : 'Go to the "Routines" tab to build your workout plans.',
              style: TextStyle(fontSize: 11, color: textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 155,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: routineState.routines.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final item = routineState.routines[i];
          final routine = item.routine;
          final exercises = item.exercises;
          final gradient = gradientList[i % gradientList.length];
          final exNames = exercises.map((e) => e.exercise.name).toList();
          final imageUrl = RoutineImageHelper.getImageUrl(
            routine.name,
            exNames,
          );

          return Container(
            width: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 1.0),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  // Background Image with Fallback Gradient
                  Positioned.fill(
                    child: Image.asset(
                      imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: (220 * MediaQuery.devicePixelRatioOf(context)).round(),
                      errorBuilder: (context, error, stackTrace) => Container(
                        decoration: BoxDecoration(gradient: gradient),
                      ),
                    ),
                  ),
                  // Dark Gradient Overlay for text contrast & aesthetics
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.30),
                            Colors.black.withValues(alpha: 0.85),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  // Card Content
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white24,
                                  width: 1.0,
                                ),
                              ),
                              child: Text(
                                lang == AppLanguage.th
                                    ? '${exercises.length} ท่า'
                                    : '${exercises.length} Exs',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: lang == AppLanguage.th
                                  ? 'เริ่มฝึก ${routine.name}'
                                  : 'Start ${routine.name}',
                              icon: const Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 30,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              onPressed: () async {
                                if (ref.read(activeWorkoutProvider).isLoading) return;
                                await ref
                                    .read(activeWorkoutProvider.notifier)
                                    .startSessionFromTemplate(
                                      routine.name,
                                      exNames,
                                    );
                                if (context.mounted) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ActiveWorkoutScreen(),
                                    ),
                                  );
                                  ref.read(homeProvider.notifier).load();
                                }
                              },
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          routine.name,
                          style: GoogleFonts.barlowCondensed(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          exercises.map((e) => e.exercise.name).join(', '),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white70,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Workout Progress Bar Widget ─────────────────────────────────────────

class _WorkoutProgressBar extends StatelessWidget {
  final HomeState state;
  const _WorkoutProgressBar({required this.state});

  double _computeProgress() {
    if (state.isFinishedToday) return 1.0;
    if (state.lastSessionVolume > 0 && state.todayVolume > 0) {
      return (state.todayVolume / state.lastSessionVolume).clamp(0.05, 1.0);
    }
    if (state.todayExercises.isNotEmpty) {
      final completed =
          state.todayExercises.where((e) => e.setCount > 0).length;
      return (completed / state.todayExercises.length).clamp(0.05, 1.0);
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final progress = _computeProgress();

    return Container(
      height: 3,
      width: double.infinity,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(2),
      ),
      child: AnimatedFractionallySizedBox(
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: Alignment.centerLeft,
        widthFactor: progress,
        child: Container(
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _TelemetryArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _TelemetryArcPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 3;
    const strokeWidth = 4.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}