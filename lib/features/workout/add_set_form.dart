import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/providers/unit_provider.dart';

// ลบสีค่าคงที่ฮาร์ดโค้ดออกเพื่อให้ใช้สีระบบตาม Theme ได้อย่างสมบูรณ์แบบ

class AddSetForm extends ConsumerStatefulWidget {
  final void Function(double weight, int reps, bool isWarmup) onAdd;
  final VoidCallback? onAfterAdd;
  final List<({double weight, int reps, bool isWarmup})> previousSets;
  final List<({double weight, int reps})> lastSessionSets;
  final List<({double weight, int reps})> lastSessionWarmupSets;
  final int repMin;
  final int repMax;

  const AddSetForm({
    super.key,
    required this.onAdd,
    this.onAfterAdd,
    this.previousSets = const [],
    this.lastSessionSets = const [],
    this.lastSessionWarmupSets = const [],
    this.repMin = kRepMin,
    this.repMax = kRepMax,
  });

  @override
  ConsumerState<AddSetForm> createState() => _AddSetFormState();
}

class _AddSetFormState extends ConsumerState<AddSetForm> {
  final _weightCtrl = TextEditingController();
  final _repsCtrl = TextEditingController();
  bool _isWarmup = false;
  String? _validationError;

  int get currentWarmupsCount =>
      widget.previousSets.where((s) => s.isWarmup).length;
  int get currentWorkingCount =>
      widget.previousSets.where((s) => !s.isWarmup).length;

  List<({double weight, int reps})> get currentWorkingSets => widget.previousSets
      .where((s) => !s.isWarmup)
      .map((s) => (weight: s.weight, reps: s.reps))
      .toList();

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  @override
  void didUpdateWidget(AddSetForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.previousSets.length < widget.previousSets.length) {
      _syncFields();
    }
  }

  // Fills weight+reps from the matching last-session set index.
  // Falls back to keeping weight + clearing reps once past last-session set count.
  void _syncFields() {
    final isLbs = ref.read(isLbsProvider);
    final targetLastSets = _isWarmup
        ? widget.lastSessionWarmupSets
        : widget.lastSessionSets;
    final currentSameTypeSets = widget.previousSets
        .where((s) => s.isWarmup == _isWarmup)
        .toList();
    final nextIdx = currentSameTypeSets.length;

    if (nextIdx < targetLastSets.length) {
      final src = targetLastSets[nextIdx];
      _weightCtrl.text = fmtNum(isLbs ? src.weight * kgToLbs : src.weight);
      _repsCtrl.text = src.reps.toString();
    } else if (currentSameTypeSets.isNotEmpty) {
      final last = currentSameTypeSets.last;
      _weightCtrl.text = fmtNum(isLbs ? last.weight * kgToLbs : last.weight);
      _repsCtrl.text = last.reps.toString();
    } else if (!_isWarmup && widget.previousSets.isNotEmpty) {
      if (widget.lastSessionSets.isNotEmpty) {
        final src = widget.lastSessionSets.first;
        _weightCtrl.text = fmtNum(isLbs ? src.weight * kgToLbs : src.weight);
        _repsCtrl.text = src.reps.toString();
      } else {
        final last = widget.previousSets.last;
        _weightCtrl.text = fmtNum(isLbs ? last.weight * kgToLbs : last.weight);
        _repsCtrl.text = '10';
      }
    }
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    super.dispose();
  }

  void _stepField(
    TextEditingController ctrl,
    double delta, {
    bool isInt = false,
  }) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(ctrl.text) ?? 0;
    final next = (current + delta).clamp(0.0, double.maxFinite);
    setState(() {
      _validationError = null;
      ctrl.text = isInt ? next.toInt().toString() : fmtNum(next);
    });
  }

  void _submit(bool isLbs, AppLanguage lang) {
    final weightText = _weightCtrl.text.trim();
    final rawWeight = weightText.isEmpty ? 0.0 : double.tryParse(weightText);
    final reps = int.tryParse(_repsCtrl.text.trim());
    if (rawWeight == null || rawWeight < 0) {
      HapticFeedback.vibrate();
      setState(() {
        _validationError = lang == AppLanguage.th
            ? 'กรุณากรอกน้ำหนักที่ถูกต้อง (ใส่ 0 ได้สำหรับ Bodyweight)'
            : 'Enter a valid weight (0 allowed for bodyweight)';
      });
      return;
    }
    if (reps == null || reps <= 0) {
      HapticFeedback.vibrate();
      setState(() {
        _validationError = lang == AppLanguage.th
            ? 'กรุณากรอกจำนวนครั้งอย่างน้อย 1'
            : 'Enter at least 1 rep';
      });
      return;
    }
    if (_validationError != null) {
      setState(() => _validationError = null);
    }
    HapticFeedback.mediumImpact();
    final weightKg = inputToKg(rawWeight, isLbs);
    widget.onAdd(weightKg, reps, _isWarmup);
    if (!_isWarmup) widget.onAfterAdd?.call();
  }

  Widget _stepBtn(IconData icon, String semanticLabel, VoidCallback onTap) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final border = theme.colorScheme.outline;
    final surfaceHi =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: surfaceHi,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
        ),
      ),
    );
  }

  Widget _microStepBtn(String label, String semanticLabel, VoidCallback onTap) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final border = theme.colorScheme.outline;
    final surfaceHi =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: surfaceHi,
                  border: Border.all(color: border),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLbs = ref.watch(isLbsProvider);
    final lang = ref.watch(languageProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final unit = isLbs ? 'lbs' : 'kg';
    final weightStep = isLbs ? 5.0 : 2.5;

    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final textSec =
        theme.textTheme.bodyMedium?.color ?? AppColors.textSecondary;
    final textMuted =
        theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final border = theme.colorScheme.outline;
    final surfaceHi =
        theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Previous session hint ──────────────────────────────
        if (_isWarmup) ...[
          if (widget.lastSessionWarmupSets.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  lang == AppLanguage.th ? 'วอร์มครั้งก่อน  ' : 'Prev warm-up  ',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                    letterSpacing: 0.5,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.lastSessionWarmupSets
                          .asMap()
                          .entries
                          .map((e) {
                        final s = e.value;
                        final w = isLbs ? s.weight * kgToLbs : s.weight;
                        final wStr = fmtNum(w);
                        final isCurrent = e.key == currentWarmupsCount;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            'W${e.key + 1}: $wStr $unit × ${s.reps}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isCurrent
                                  ? AppColors.warning
                                  : textSec,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ] else ...[
          if (widget.lastSessionSets.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  lang == AppLanguage.th ? 'ครั้งก่อน  ' : 'Previous  ',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: textMuted,
                    letterSpacing: 0.5,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.lastSessionSets.asMap().entries.map((e) {
                        final s = e.value;
                        final w = isLbs ? s.weight * kgToLbs : s.weight;
                        final wStr = fmtNum(w);
                        final isCurrent = e.key == currentWorkingCount;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '${e.key + 1}: $wStr $unit × ${s.reps}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isCurrent ? accent : textSec,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _ProgressionHint(
              lastSessionSets: widget.lastSessionSets,
              previousSets: currentWorkingSets,
              isLbs: isLbs,
              lang: lang,
              repMin: widget.repMin,
              repMax: widget.repMax,
            ),
            const SizedBox(height: 6),
          ],
        ],

        // ── Warmup toggle ──────────────────────────────────────
        Row(
          children: [
            Semantics(
              button: true,
              toggled: _isWarmup,
              label: lang == AppLanguage.th
                  ? 'สลับโหมดเซ็ตวอร์มอัพ'
                  : 'Toggle warm-up set',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _isWarmup = !_isWarmup;
                      _validationError = null;
                      _syncFields();
                    });
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _isWarmup
                              ? AppColors.warning.withValues(alpha: 0.18)
                              : surfaceHi,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _isWarmup ? AppColors.warning : border,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Warm-up',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _isWarmup ? AppColors.warning : textSec,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // ── Weight / Reps inputs with steppers (Two-Column Layout) ──
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Left Column: Weight
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLbs) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _microStepBtn(
                          '−2.5',
                          lang == AppLanguage.th
                              ? 'ลดน้ำหนัก 2.5 ปอนด์'
                              : 'Decrease weight by 2.5 lbs',
                          () => _stepField(_weightCtrl, -2.5),
                        ),
                        const SizedBox(width: 4),
                        _microStepBtn(
                          '+2.5',
                          lang == AppLanguage.th
                              ? 'เพิ่มน้ำหนัก 2.5 ปอนด์'
                              : 'Increase weight by 2.5 lbs',
                          () => _stepField(_weightCtrl, 2.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                  Row(
                    children: [
                      _stepBtn(
                        Icons.remove,
                        lang == AppLanguage.th
                            ? 'ลดน้ำหนัก'
                            : 'Decrease weight',
                        () => _stepField(_weightCtrl, -weightStep),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14),
                          onChanged: (_) {
                            if (_validationError != null) {
                              setState(() => _validationError = null);
                            }
                          },
                          decoration: InputDecoration(
                            labelText: unit,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _stepBtn(
                        Icons.add,
                        lang == AppLanguage.th
                            ? 'เพิ่มน้ำหนัก'
                            : 'Increase weight',
                        () => _stepField(_weightCtrl, weightStep),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12), // Spacer between columns
            // Right Column: Reps
            Expanded(
              child: Row(
                children: [
                  _stepBtn(
                    Icons.remove,
                    lang == AppLanguage.th ? 'ลดจำนวนครั้ง' : 'Decrease reps',
                    () => _stepField(_repsCtrl, -1, isInt: true),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: _repsCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                      onChanged: (_) {
                        if (_validationError != null) {
                          setState(() => _validationError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: lang == AppLanguage.th ? 'ครั้ง' : 'reps',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                      ),
                      onSubmitted: (_) => _submit(isLbs, lang),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _stepBtn(
                    Icons.add,
                    lang == AppLanguage.th ? 'เพิ่มจำนวนครั้ง' : 'Increase reps',
                    () => _stepField(_repsCtrl, 1, isInt: true),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_validationError != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 14, color: AppColors.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _validationError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        // Full Width Add Set Button (52px gym thumb-zone CTA)
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            onPressed: () => _submit(isLbs, lang),
            style: _isWarmup
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: AppColors.onPrimary,
                  )
                : FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                  ),
            child: Text(
              _isWarmup
                  ? (lang == AppLanguage.th
                      ? 'บันทึกเซ็ต Warm-up (W${currentWarmupsCount + 1})'
                      : 'Log Warm-up Set (W${currentWarmupsCount + 1})')
                  : (lang == AppLanguage.th
                      ? 'บันทึกเซ็ตที่ ${currentWorkingCount + 1}'
                      : 'Log Set ${currentWorkingCount + 1}'),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressionHint extends StatelessWidget {
  final List<({double weight, int reps})> lastSessionSets;
  final List<({double weight, int reps})> previousSets;
  final bool isLbs;
  final AppLanguage lang;
  final int repMin;
  final int repMax;

  const _ProgressionHint({
    required this.lastSessionSets,
    required this.previousSets,
    required this.isLbs,
    required this.lang,
    required this.repMin,
    required this.repMax,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final unit = isLbs ? 'lbs' : 'kg';

    // Celebration: Check if any set in this session achieved or exceeded repMax
    final achievedGoal =
        previousSets.isNotEmpty && previousSets.any((s) => s.reps >= repMax);

    if (achievedGoal) {
      return Row(
        children: [
          const Icon(Icons.star, size: 12, color: AppColors.warning),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              lang == AppLanguage.th
                  ? 'พิชิตเป้าหมายแล้ว! แนะนำให้ปรับเพิ่มน้ำหนักในรอบหน้า'
                  : 'Target hit! Increase weight next session',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.warning,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    final nextIdx = previousSets.length;
    if (nextIdx >= lastSessionSets.length) return const SizedBox.shrink();

    final lastSet = lastSessionSets[nextIdx];
    final s = progressionSuggestion(
      lastSet.weight,
      lastSet.reps,
      repMin: repMin,
      repMax: repMax,
    );
    final display = isLbs ? s.weightKg * kgToLbs : s.weightKg;
    final hint = s.addedWeight
        ? (lang == AppLanguage.th
            ? 'เพิ่มน้ำหนัก: ${fmtNum(display)} $unit × ${s.reps} reps'
            : 'Add weight: ${fmtNum(display)} $unit × ${s.reps} reps')
        : (lang == AppLanguage.th
            ? 'เพิ่ม reps: ${fmtNum(display)} $unit × ${s.reps} reps'
            : 'Add reps: ${fmtNum(display)} $unit × ${s.reps} reps');

    return Text(
      hint,
      style: TextStyle(
        fontSize: 10,
        color: accent,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
