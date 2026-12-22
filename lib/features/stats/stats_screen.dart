import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import '../../core/constants/preset_exercises.dart';
import '../../core/database/session_dao.dart';
import '../../core/providers/unit_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/exercise_search_helper.dart';
import '../history/history_screen.dart';
import '../workout/add_exercise_dialog.dart';
import 'stats_provider.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _segment = 0; // 0 = Progress, 1 = History

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Row(
                  children: [
                    _ProgressSegmentButton(
                      label: lang == AppLanguage.th ? 'สถิติ & PR' : 'Progress',
                      selected: _segment == 0,
                      onTap: () => setState(() => _segment = 0),
                    ),
                    _ProgressSegmentButton(
                      label: lang.tr('nav_history'),
                      selected: _segment == 1,
                      onTap: () => setState(() => _segment = 1),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _segment == 0
                  ? const SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
                      child: StatsSection(),
                    )
                  : const HistoryScreen(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressSegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ProgressSegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: selected
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.border, width: 1),
                    )
                  : null,
              child: Text(
                label,
                style: GoogleFonts.barlowCondensed(
                  fontSize: 16,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StatsSection extends ConsumerStatefulWidget {
  const StatsSection({super.key});

  @override
  ConsumerState<StatsSection> createState() => _StatsSectionState();
}

class _StatsSectionState extends ConsumerState<StatsSection> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _selectedPeriod = '3M';
  String? _currentExercise;
  bool _showAllPrs = false;
  ExerciseCategory? _selectedPrCategory;
  String _prSearchQuery = '';
  final _prSearchCtrl = TextEditingController();

  @override
  void dispose() {
    _prSearchCtrl.dispose();
    super.dispose();
  }

  static const _defaultExercises = [
    'Bench Press',
    'Back Squat',
    'Deadlift',
    'Overhead Press',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initExerciseSelection();
    });
  }

  void _initExerciseSelection() {
    final state = ref.read(statsProvider);
    final available = state.exerciseNames.isNotEmpty
        ? state.exerciseNames
        : _defaultExercises;
    if (_currentExercise == null && available.isNotEmpty) {
      final initial = available.first;
      setState(() => _currentExercise = initial);
      ref.read(statsProvider.notifier).selectExercise(initial);
    }
  }

  void _showDaySheet(BuildContext context, String dateStr, bool isWorked) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DayDetailSheet(
        dateStr: dateStr,
        isWorked: isWorked,
        notifier: ref.read(statsProvider.notifier),
      ),
    );
  }

  List<({String dateStr, double maxWeight})> _getFilteredHistory(
    List<({String dateStr, double maxWeight})> raw,
  ) {
    if (raw.isEmpty) return [];
    if (_selectedPeriod == 'ALL') return raw;

    final now = DateTime.now();
    late DateTime cutoff;
    if (_selectedPeriod == '1M') {
      cutoff = DateTime(now.year, now.month - 1, now.day);
    } else if (_selectedPeriod == '3M') {
      cutoff = DateTime(now.year, now.month - 3, now.day);
    } else if (_selectedPeriod == '6M') {
      cutoff = DateTime(now.year, now.month - 6, now.day);
    } else {
      return raw;
    }

    return raw.where((e) {
      final parsed = DateTime.tryParse(e.dateStr);
      if (parsed != null) {
        return parsed.isAfter(cutoff) || parsed.isAtSameMomentAs(cutoff);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(statsProvider);
    final lang = ref.watch(languageProvider);
    final isLbs = ref.watch(isLbsProvider);
    final unit = isLbs ? 'lbs' : 'kg';

    final hasExercises = state.exerciseNames.isNotEmpty;
    final exercises = hasExercises ? state.exerciseNames : <String>[];
    final selectedEx = hasExercises
        ? (_currentExercise ?? exercises.first)
        : '';
    final history = hasExercises
        ? _getFilteredHistory(state.maxWeightHistory)
        : <({String dateStr, double maxWeight})>[];

    final maxVal = history.isNotEmpty
        ? history.fold<double>(
            0.0,
            (max, e) => e.maxWeight > max ? e.maxWeight : max,
          )
        : 0.0;
    final displayMaxVal = isLbs ? maxVal * kgToLbs : maxVal;

    if (state.isLoading && state.weekly == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 14),
              Text(
                lang == AppLanguage.th
                    ? 'กำลังโหลดสถิติ...'
                    : 'Loading stats...',
                style: GoogleFonts.sarabun(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.error != null && state.weekly == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Center(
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
                    ? 'ไม่สามารถโหลดสถิติได้'
                    : 'Failed to load stats',
                style: GoogleFonts.sarabun(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.read(statsProvider.notifier).load(),
                child: Text(lang == AppLanguage.th ? 'ลองใหม่' : 'Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header Title & Period Filter ────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang == AppLanguage.th
                        ? 'สถิติ & วิเคราะห์'
                        : 'Stats & Analytics',
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: lang == AppLanguage.th ? 'ดูประวัติการฝึก' : 'View history',
                    child: Material(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoryScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            lang == AppLanguage.th ? 'ประวัติ' : 'History',
                            style: GoogleFonts.sarabun(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Period Filter Tabs (1M, 3M, 6M, ALL)
              Row(
                children: ['1M', '3M', '6M', 'ALL'].map((p) {
                  final isSelected = _selectedPeriod == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: p,
                        child: Material(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(() => _selectedPeriod = p),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.transparent
                                      : AppColors.border,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                p,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? AppColors.onPrimary
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        // ── Telemetry KPI Strip ─────────────────────────────────────────────
        _StatsKpiStrip(state: state, isLbs: isLbs, lang: lang),
        const SizedBox(height: 16),

        // ── Exercises & PR Section ──────────────────────────────────────────
        if (!hasExercises)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.fitness_center_outlined,
                  size: 44,
                  color: AppColors.textMuted.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  lang == AppLanguage.th
                      ? 'ยังไม่มีข้อมูลท่าออกกำลังกาย'
                      : 'No Exercises Recorded Yet',
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  lang == AppLanguage.th
                      ? 'เมื่อเริ่มเพิ่มท่าและบันทึกเซสชันการฝึกซ้อม กราฟแนวโน้ม PR และสถิติส่วนตัวจะปรากฏขึ้นที่นี่'
                      : 'Add exercises and record workout sessions to see PR trend charts and personal records here.',
                  style: GoogleFonts.sarabun(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else ...[
          // ── PR Trend Line Chart Card with Embedded Exercise Selector ─────────
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            margin: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: PR Trend title + Dropdown Picker & Max Value
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PR TREND',
                            style: GoogleFonts.barlowCondensed(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Searchable Exercise Selector Sheet (handles 20+ exercises cleanly)
                          Semantics(
                            button: true,
                            label: lang == AppLanguage.th
                                ? 'เลือกท่าออกกำลังกาย $selectedEx'
                                : 'Select exercise $selectedEx',
                            child: Material(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () async {
                                  final picked = await showExerciseSelectorSheet(
                                    context,
                                    exercises: exercises,
                                    selectedName: selectedEx,
                                    isThai: lang == AppLanguage.th,
                                  );
                                  if (picked != null && mounted) {
                                    setState(() => _currentExercise = picked);
                                    ref
                                        .read(statsProvider.notifier)
                                        .selectExercise(picked);
                                  }
                                },
                                child: Container(
                                  height: 44,
                                  constraints: const BoxConstraints(maxWidth: 240),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          selectedEx,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.sarabun(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.search_rounded,
                                        color: AppColors.primary,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          fmtNum(displayMaxVal),
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          lang == AppLanguage.th
                              ? 'สูงสุด ($unit)'
                              : 'MAX ($unit)',
                          style: GoogleFonts.sarabun(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Line Chart
                SizedBox(
                  height: 160,
                  child: _buildPrLineChart(history, isLbs, lang, selectedEx),
                ),
              ],
            ),
          ),

          // ── Expandable Calendar / Workout Activity Map (Promoted above long PR list) ──
          _CalendarCard(
            workoutDates: state.workoutDates,
            focusedMonth: _focusedMonth,
            onMonthChanged: (m) => setState(() => _focusedMonth = m),
            onDayTap: (dateStr, isWorked) =>
                _showDaySheet(context, dateStr, isWorked),
            lang: lang,
          ),
          const SizedBox(height: 20),

          // ── Muscle Group Balance Card ──────────────────────────────────────
          if (state.exercisePrs.isNotEmpty) ...[
            _MuscleBalanceCard(exercisePrs: state.exercisePrs, lang: lang),
            const SizedBox(height: 20),
          ],

          // ── Personal PR Records Section ("สถิติส่วนตัว (PR)") ─────────────
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang == AppLanguage.th
                      ? 'สถิติส่วนตัว (PR · ${state.exercisePrs.length} ท่า)'
                      : 'PERSONAL RECORDS (${state.exercisePrs.length})',
                      style: GoogleFonts.barlowCondensed(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 0.8,
                  ),
                ),
                if (state.exercisePrs.length > 5)
                  TextButton(
                    onPressed: () => setState(() {
                      _showAllPrs = !_showAllPrs;
                      if (!_showAllPrs) {
                        _selectedPrCategory = null;
                        _prSearchQuery = '';
                        _prSearchCtrl.clear();
                      }
                    }),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _showAllPrs
                          ? (lang == AppLanguage.th ? 'ย่อรายการ' : 'Collapse')
                          : (lang == AppLanguage.th ? 'ดูทั้งหมด' : 'View All'),
                      style: GoogleFonts.sarabun(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          _buildPersonalPrList(state.exercisePrs, selectedEx, lang, isLbs),
        ],

        if (!hasExercises) ...[
          const SizedBox(height: 4),
          _CalendarCard(
            workoutDates: state.workoutDates,
            focusedMonth: _focusedMonth,
            onMonthChanged: (m) => setState(() => _focusedMonth = m),
            onDayTap: (dateStr, isWorked) =>
                _showDaySheet(context, dateStr, isWorked),
            lang: lang,
          ),
        ],
      ],
    );
  }

  Widget _buildPrLineChart(
    List<({String dateStr, double maxWeight})> history,
    bool isLbs,
    AppLanguage lang,
    String exerciseName,
  ) {
    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.insert_chart_outlined_rounded,
                size: 32,
                color: const Color(0xFF94A3B8).withValues(alpha: 0.4),
              ),
              const SizedBox(height: 8),
              Text(
                lang == AppLanguage.th
                    ? 'ยังไม่มีบันทึกเซตสำหรับท่า "$exerciseName"'
                    : 'No workout sets recorded for "$exerciseName" yet',
                style: GoogleFonts.sarabun(
                  color: const Color(0xFFFFFFFF),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                lang == AppLanguage.th
                    ? 'เริ่มเล่นและบันทึกเซต (น้ำหนัก / จำนวนครั้ง) ในหน้า Workout เพื่อดูพัฒนาการ'
                    : 'Log weight and reps in the Workout tab to see progress chart',
                style: GoogleFonts.sarabun(
                  color: const Color(0xFF94A3B8),
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final spots = history.asMap().entries.map((e) {
      final w = isLbs ? e.value.maxWeight * kgToLbs : e.value.maxWeight;
      return FlSpot(e.key.toDouble(), w);
    }).toList();

    final minY = history
        .map((e) => isLbs ? e.maxWeight * kgToLbs : e.maxWeight)
        .reduce((a, b) => a < b ? a : b);
    final maxY = history
        .map((e) => isLbs ? e.maxWeight * kgToLbs : e.maxWeight)
        .reduce((a, b) => a > b ? a : b);

    final chartMin = (minY * 0.95).floorToDouble();
    final chartMax = (maxY * 1.05).ceilToDouble();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: ((chartMax - chartMin) / 3).clamp(1.0, 1000.0),
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0x1AFFFFFF),
            strokeWidth: 1,
            dashArray: [3, 3],
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (val, _) => Text(
                '${val.toInt()}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 10,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: math.max(1.0, ((history.length - 1) / 4).ceilToDouble()),
              getTitlesWidget: (val, _) {
                if ((val - val.round()).abs() > 0.01) {
                  return const SizedBox.shrink();
                }
                final idx = val.round();
                if (idx >= 0 && idx < history.length) {
                  final date = history[idx].dateStr;
                  final parts = date.split('-');
                  final label = parts.length == 3
                      ? '${int.parse(parts[2])}/${int.parse(parts[1])}'
                      : date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: GoogleFonts.sarabun(
                        fontSize: 10,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: history.length == 1 ? -0.5 : 0,
        maxX: history.length == 1
            ? 0.5
            : (history.length - 1).toDouble().clamp(1, double.infinity),
        minY: chartMin,
        maxY: chartMax == chartMin ? chartMin + 10 : chartMax,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.primary,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                    radius: 3.5,
                    color: AppColors.primary,
                    strokeWidth: 0,
                  ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalPrList(
    List<({String name, double prKg, int prReps, int totalSets})> prs,
    String selectedEx,
    AppLanguage lang,
    bool isLbs,
  ) {
    final unit = isLbs ? 'lbs' : 'kg';
    if (prs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Text(
          lang == AppLanguage.th
              ? 'ยังไม่มีสถิติส่วนตัว (PR)'
              : 'No Personal Records Yet',
          style: GoogleFonts.sarabun(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }

    final isTh = lang == AppLanguage.th;
    final allSorted =
        List<({String name, double prKg, int prReps, int totalSets})>.from(prs);
    allSorted.sort((a, b) => b.prKg.compareTo(a.prKg));

    final maxPr = allSorted.map((e) => e.prKg).reduce(math.max);

    // Build available categories for filter chips
    final availableCats = allSorted
        .map((e) => classifyExerciseCategory(e.name))
        .toSet();
    final orderedCats = ExerciseCategory.values
        .where(availableCats.contains)
        .toList();

    // Apply category + search filtering when expanded
    var filteredPrs = allSorted;
    if (_showAllPrs && _selectedPrCategory != null) {
      filteredPrs = filteredPrs
          .where((e) => classifyExerciseCategory(e.name) == _selectedPrCategory)
          .toList();
    }
    if (_showAllPrs && _prSearchQuery.trim().isNotEmpty) {
      final matchedNames = ExerciseSearchHelper.searchAndRank(
        query: _prSearchQuery,
        candidates: filteredPrs.map((e) => e.name).toList(),
      ).toSet();
      filteredPrs =
          filteredPrs.where((e) => matchedNames.contains(e.name)).toList();
    }

    const initialLimit = 5;
    final visiblePrs = _showAllPrs
        ? filteredPrs
        : filteredPrs.take(initialLimit).toList();
    final hiddenCount = allSorted.length - visiblePrs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search & Category filter bar when expanded and list is large
        if (_showAllPrs && allSorted.length > initialLimit) ...[
          TextField(
            controller: _prSearchCtrl,
            decoration: InputDecoration(
              hintText: isTh
                  ? 'ค้นหาท่าในสถิติ PR...'
                  : 'Search exercises in PRs...',
              prefixIcon: const Icon(
                Icons.search,
                size: 18,
                color: AppColors.textMuted,
              ),
              suffixIcon: _prSearchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () {
                        _prSearchCtrl.clear();
                        setState(() => _prSearchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
            onChanged: (v) => setState(() => _prSearchQuery = v),
          ),
          if (orderedCats.length > 1) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildPrFilterChip(
                    label: isTh ? 'ทั้งหมด' : 'All',
                    selected: _selectedPrCategory == null,
                    onTap: () => setState(() => _selectedPrCategory = null),
                  ),
                  ...orderedCats.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _buildPrFilterChip(
                        label: c.label(isTh),
                        selected: _selectedPrCategory == c,
                        onTap: () => setState(() => _selectedPrCategory = c),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
        ],

        if (visiblePrs.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              isTh ? 'ไม่พบท่าที่ค้นหา' : 'No matching exercises',
              style: GoogleFonts.sarabun(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          )
        else
          ...visiblePrs.asMap().entries.map((entry) {
            final pr = entry.value;
            final rankIdx = allSorted.indexOf(pr);
            final isSelected = pr.name == selectedEx;
            final displayW = isLbs ? pr.prKg * kgToLbs : pr.prKg;
            final pct = maxPr > 0 ? (pr.prKg / maxPr) * 100 : 100.0;
            final cat = classifyExerciseCategory(pr.name);

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() => _currentExercise = pr.name);
                  ref.read(statsProvider.notifier).selectExercise(pr.name);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.6)
                          : AppColors.border,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              '#${rankIdx + 1}',
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pr.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.barlowCondensed(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${cat != ExerciseCategory.other ? '${cat.label(isTh)} · ' : ''}${pr.totalSets} ${isTh ? 'เซ็ต' : 'sets'}',
                                  style: GoogleFonts.sarabun(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: fmtNum(displayW),
                                      style: GoogleFonts.jetBrainsMono(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' $unit',
                                      style: GoogleFonts.sarabun(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '× ${pr.prReps} reps',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Stack(
                        children: [
                          Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: (pct / 100).clamp(0.0, 1.0),
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primaryVariant,
                                    AppColors.primary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(2),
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
          }),

        if (!_showAllPrs && hiddenCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _showAllPrs = true),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.expand_more_rounded, size: 18),
              label: Text(
                isTh
                    ? 'ดูสถิติ PR เพิ่มเติมอีก $hiddenCount ท่า'
                    : 'Show $hiddenCount more exercises',
                style: GoogleFonts.sarabun(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPrFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.sarabun(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ─── Calendar ────────────────────────────────────────────────────────────────

class _CalendarCard extends StatelessWidget {
  final Set<String> workoutDates;
  final DateTime focusedMonth;
  final void Function(DateTime) onMonthChanged;
  final void Function(String dateStr, bool isWorked) onDayTap;
  final AppLanguage lang;

  const _CalendarCard({
    required this.workoutDates,
    required this.focusedMonth,
    required this.onMonthChanged,
    required this.onDayTap,
    required this.lang,
  });

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _showMonthPicker(BuildContext context) {
    showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthPickerDialog(
        current: focusedMonth,
        maxMonth: DateTime(DateTime.now().year, DateTime.now().month),
        lang: lang,
      ),
    ).then((picked) {
      if (picked != null) onMonthChanged(picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final today = DateTime.now();
    final todayStr = _fmt(today);

    // Days in month
    final firstDay = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    // weekday: 1=Mon ... 7=Sun, offset so Mon=col0
    final startOffset = (firstDay.weekday - 1) % 7;

    // Month/year label
    const thaiMonths = [
      '',
      'มกราคม',
      'กุมภาพันธ์',
      'มีนาคม',
      'เมษายน',
      'พฤษภาคม',
      'มิถุนายน',
      'กรกฎาคม',
      'สิงหาคม',
      'กันยายน',
      'ตุลาคม',
      'พฤศจิกายน',
      'ธันวาคม',
    ];
    const enMonths = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final monthName = lang == AppLanguage.th
        ? thaiMonths[focusedMonth.month]
        : enMonths[focusedMonth.month];
    final yearStr = lang == AppLanguage.th
        ? '${focusedMonth.year + 543}'
        : '${focusedMonth.year}';
    final monthLabel = '$monthName $yearStr';

    final dayHeaders = lang == AppLanguage.th
        ? const ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Text(
                  lang == AppLanguage.th ? 'ปฏิทิน' : 'Calendar',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                _NavBtn(
                  icon: Icons.chevron_left,
                  onTap: () => onMonthChanged(
                    DateTime(focusedMonth.year, focusedMonth.month - 1),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => _showMonthPicker(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        monthLabel,
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _NavBtn(
                  icon: Icons.chevron_right,
                  onTap:
                      focusedMonth.year > today.year ||
                          focusedMonth.month >= today.month
                      ? null
                      : () => onMonthChanged(
                          DateTime(focusedMonth.year, focusedMonth.month + 1),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Day-of-week headers
            Row(
              children: dayHeaders
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),

            // Grid of days
            LayoutBuilder(
              builder: (context, constraints) {
                final cellSize = constraints.maxWidth / 7;
                const cellHeight = 36.0;
                final totalCells = startOffset + daysInMonth;
                final rows = (totalCells / 7).ceil();

                return Column(
                  children: List.generate(rows, (row) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: List.generate(7, (col) {
                          final cellIndex = row * 7 + col;
                          final day = cellIndex - startOffset + 1;

                          if (day < 1 || day > daysInMonth) {
                            return SizedBox(
                              width: cellSize,
                              height: cellHeight,
                            );
                          }

                          final date = DateTime(
                            focusedMonth.year,
                            focusedMonth.month,
                            day,
                          );
                          final dateStr = _fmt(date);
                          final isWorked = workoutDates.contains(dateStr);
                          final isToday = dateStr == todayStr;
                          final isFuture = date.isAfter(today);

                          return GestureDetector(
                            onTap: isFuture
                                ? null
                                : () => onDayTap(dateStr, isWorked),
                            child: SizedBox(
                              width: cellSize,
                              height: cellHeight,
                              child: Center(
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(5),
                                    color: isWorked
                                        ? accent
                                        : isToday
                                        ? Theme.of(context)
                                                  .inputDecorationTheme
                                                  .fillColor ??
                                              Theme.of(
                                                context,
                                              ).colorScheme.surface
                                        : Colors.transparent,
                                    border: isToday && !isWorked
                                        ? Border.all(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.outline,
                                            width: 1,
                                          )
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$day',
                                      style: GoogleFonts.jetBrainsMono(
                                        fontSize: 12,
                                        fontWeight: isWorked
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        color: isWorked
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onPrimary
                                            : isFuture
                                            ? Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.color
                                                  ?.withValues(alpha: 0.3)
                                            : Theme.of(
                                                context,
                                              ).textTheme.bodyMedium?.color,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  }),
                );
              },
            ),

            // Month summary + legend
            const SizedBox(height: 10),
            Row(
              children: [
                _LegendDot(
                  color: accent,
                  label: lang == AppLanguage.th ? 'เล่นแล้ว' : 'Worked',
                ),
                const SizedBox(width: 16),
                _LegendDot(
                  color: Theme.of(context).colorScheme.outline,
                  label: lang == AppLanguage.th ? 'ยังไม่ได้เล่น' : 'Rest',
                ),
                const Spacer(),
                () {
                  final prefix =
                      '${focusedMonth.year}-${focusedMonth.month.toString().padLeft(2, '0')}';
                  final count = workoutDates
                      .where((d) => d.startsWith(prefix))
                      .length;
                  if (count == 0) return const SizedBox.shrink();
                  return Text(
                    lang == AppLanguage.th
                        ? 'เดือนนี้ $count ครั้ง'
                        : '$count times this month',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  );
                }(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Legend Dot ──────────────────────────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _NavBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color:
              Theme.of(context).inputDecorationTheme.fillColor ??
              Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap == null
              ? (Theme.of(context).inputDecorationTheme.fillColor ??
                    Theme.of(context).colorScheme.surface)
              : Theme.of(context).textTheme.bodySmall?.color,
        ),
      ),
    );
  }
}

// ─── Month Picker Dialog ──────────────────────────────────────────────────────

class _MonthPickerDialog extends StatefulWidget {
  final DateTime current;
  final DateTime maxMonth;
  final AppLanguage lang;
  const _MonthPickerDialog({
    required this.current,
    required this.maxMonth,
    required this.lang,
  });

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year;

  static const _thaiMonths = [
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
  static const _enMonths = [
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

  @override
  void initState() {
    super.initState();
    _year = widget.current.year;
  }

  bool _isDisabled(int month) =>
      _year > widget.maxMonth.year ||
      (_year == widget.maxMonth.year && month > widget.maxMonth.month);

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final displayYear = widget.lang == AppLanguage.th ? _year + 543 : _year;
    final list = widget.lang == AppLanguage.th ? _thaiMonths : _enMonths;
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => _year--),
              ),
              Text(
                '$displayYear',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _year >= widget.maxMonth.year
                    ? null
                    : () => setState(() => _year++),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List.generate(4, (row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: List.generate(3, (col) {
                  final i = row * 3 + col;
                  final month = i + 1;
                  final isCurrent =
                      _year == widget.current.year &&
                      month == widget.current.month;
                  final disabled = _isDisabled(month);
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: col > 0 ? 6 : 0),
                      child: GestureDetector(
                        onTap: disabled
                            ? null
                            : () => Navigator.pop(
                                context,
                                DateTime(_year, month),
                              ),
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? accent
                                : (Theme.of(
                                        context,
                                      ).inputDecorationTheme.fillColor ??
                                      Theme.of(context).colorScheme.surface),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            list[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isCurrent
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : disabled
                                  ? Theme.of(context).textTheme.bodySmall?.color
                                        ?.withValues(alpha: 0.3)
                                  : accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Day Detail Bottom Sheet ──────────────────────────────────────────────────

class _DayDetailSheet extends ConsumerStatefulWidget {
  final String dateStr;
  final bool isWorked;
  final StatsNotifier notifier;

  const _DayDetailSheet({
    required this.dateStr,
    required this.isWorked,
    required this.notifier,
  });

  @override
  ConsumerState<_DayDetailSheet> createState() => _DayDetailSheetState();
}

class _DayDetailSheetState extends ConsumerState<_DayDetailSheet> {
  List<({String name, List<({int reps, double weightKg})> sets})>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.notifier.getDayDetail(widget.dateStr).then((data) {
      if (mounted) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    });
  }

  String _formatDate(String dateStr, AppLanguage lang) {
    final parts = dateStr.split('-');
    if (parts.length != 3) return dateStr;
    const thaiMonths = [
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
    const enMonths = [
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
    final month = int.tryParse(parts[1]) ?? 0;
    if (lang == AppLanguage.th) {
      return '${parts[2]} ${thaiMonths[month]} ${int.parse(parts[0]) + 543}';
    } else {
      return '${parts[2]} ${enMonths[month]} ${parts[0]}';
    }
  }

  Future<void> _deleteSession(BuildContext context, AppLanguage lang) async {
    final session = await SessionDao().getByDate(widget.dateStr);
    if (session == null || session.id == null) return;

    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          lang == AppLanguage.th
              ? 'ลบประวัติการออกกำลังกาย'
              : 'Delete Workout Session',
          style: GoogleFonts.barlowCondensed(
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFFFFFF),
          ),
        ),
        content: Text(
          lang == AppLanguage.th
              ? 'คุณต้องการลบประวัติการฝึกซ้อมของวันที่ ${_formatDate(widget.dateStr, lang)} ใช่หรือไม่?'
              : 'Are you sure you want to delete the workout history for ${_formatDate(widget.dateStr, lang)}?',
          style: GoogleFonts.sarabun(
            color: const Color(0xFF94A3B8),
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              lang == AppLanguage.th ? 'ยกเลิก' : 'Cancel',
              style: GoogleFonts.sarabun(color: AppColors.textMuted),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            child: Text(
              lang == AppLanguage.th ? 'ลบประวัติ' : 'Delete',
              style: GoogleFonts.sarabun(
                color: AppColors.onError,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SessionDao().delete(session.id!);
      ref.read(statsProvider.notifier).load();
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLbs = ref.watch(isLbsProvider);
    final unit = isLbs ? 'lbs' : 'kg';
    final lang = ref.watch(languageProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final dateLabel = _formatDate(widget.dateStr, lang);

    return Container(
      decoration: BoxDecoration(
        color:
            Theme.of(context).cardTheme.color ??
            Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1.0,
          ),
        ),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 20),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isWorked
                        ? accent
                        : Theme.of(context).textTheme.bodySmall?.color ??
                              AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color:
                        Theme.of(context).textTheme.bodyLarge?.color ??
                        AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                if (widget.isWorked && _data != null && _data!.isNotEmpty)
                  IconButton(
                    onPressed: () => _deleteSession(context, lang),
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: AppColors.error,
                    tooltip: lang == AppLanguage.th
                        ? 'ลบประวัติวันนี้'
                        : 'Delete Day Session',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!widget.isWorked || (_data != null && _data!.isEmpty))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.hotel_outlined,
                    size: 18,
                    color:
                        Theme.of(context).textTheme.bodySmall?.color ??
                        AppColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    lang == AppLanguage.th ? 'วันพักผ่อน' : 'Rest Day',
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          Theme.of(context).textTheme.bodySmall?.color ??
                          AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _data!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final ex = _data![i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color:
                              Theme.of(context).textTheme.bodyLarge?.color ??
                              AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...ex.sets.asMap().entries.map((e) {
                        final s = e.value;
                        final w = isLbs ? s.weightKg * kgToLbs : s.weightKg;
                        final wStr = '${fmtNum(w)} $unit';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '${e.key + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color ??
                                        AppColors.textMuted,
                                  ),
                                ),
                              ),
                              Text(
                                '$wStr × ${s.reps} reps',
                                style: TextStyle(
                                  fontSize: 13,
                                  color:
                                      Theme.of(
                                        context,
                                      ).textTheme.bodySmall?.color ??
                                      AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _StatsKpiStrip extends StatelessWidget {
  final StatsState state;
  final bool isLbs;
  final AppLanguage lang;

  const _StatsKpiStrip({
    required this.state,
    required this.isLbs,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final unit = isLbs ? 'lbs' : 'kg';
    final rawVol = state.weekly?.thisWeekVolume ?? 0.0;
    final displayVol = isLbs ? rawVol * kgToLbs : rawVol;
    final volStr = displayVol >= 1000
        ? '${(displayVol / 1000).toStringAsFixed(1)}k'
        : displayVol.toStringAsFixed(0);
    final pct = state.weekly?.percentChange;

    return Row(
      children: [
        Expanded(
          child: _KpiTile(
            label: lang == AppLanguage.th ? 'วอลุ่มสัปดาห์นี้' : 'WEEK VOL',
            value: '$volStr $unit',
            badge: pct != null
                ? '${pct >= 0 ? '+' : ''}${pct.round()}%'
                : null,
            badgePositive: pct == null || pct >= 0,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiTile(
            label: lang == AppLanguage.th ? 'เซ็ตสัปดาห์นี้' : 'WEEK SETS',
            value: '${state.thisWeekSets}',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _KpiTile(
            label: lang == AppLanguage.th ? 'วันฝึกรวม' : 'SESSIONS',
            value: '${state.workoutDates.length}',
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String? badge;
  final bool badgePositive;

  const _KpiTile({
    required this.label,
    required this.value,
    this.badge,
    this.badgePositive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.barlowCondensed(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 4),
                Text(
                  badge!,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgePositive
                        ? AppColors.primary
                        : AppColors.tertiary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MuscleBalanceCard extends StatelessWidget {
  final List<({String name, double prKg, int prReps, int totalSets})> exercisePrs;
  final AppLanguage lang;

  const _MuscleBalanceCard({
    required this.exercisePrs,
    required this.lang,
  });

  String _classify(String name) {
    switch (classifyExerciseCategory(name)) {
      case ExerciseCategory.legs:
        return 'LEGS';
      case ExerciseCategory.back:
        return 'PULL';
      case ExerciseCategory.chest:
      case ExerciseCategory.shoulders:
        return 'PUSH';
      case ExerciseCategory.arms:
      case ExerciseCategory.core:
      case ExerciseCategory.other:
        return 'ARMS / CORE';
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{
      'PUSH': 0,
      'PULL': 0,
      'LEGS': 0,
      'ARMS / CORE': 0,
    };
    for (final ex in exercisePrs) {
      final group = _classify(ex.name);
      counts[group] = (counts[group] ?? 0) + ex.totalSets;
    }
    final total = counts.values.fold<int>(0, (s, v) => s + v);
    if (total == 0) return const SizedBox.shrink();

    final colors = {
      'PUSH': AppColors.primary,
      'PULL': AppColors.secondary,
      'LEGS': AppColors.tertiary,
      'ARMS / CORE': AppColors.warning,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang == AppLanguage.th
                    ? 'สมดุลกลุ่มกล้ามเนื้อ'
                    : 'MUSCLE BALANCE',
                style: GoogleFonts.barlowCondensed(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                '$total ${lang == AppLanguage.th ? 'เซ็ต' : 'SETS'}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...counts.entries.map((entry) {
            final pct = total > 0 ? (entry.value / total) : 0.0;
            final color = colors[entry.key] ?? AppColors.primary;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: GoogleFonts.barlowCondensed(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${entry.value} (${(pct * 100).round()}%)',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: pct.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
