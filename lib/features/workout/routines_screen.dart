import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import 'active_workout_provider.dart';
import 'active_workout_screen.dart';
import 'add_exercise_dialog.dart';
import 'routine_provider.dart';
import '../../core/utils/routine_image_helper.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(routineProvider);
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.textPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Custom Header matching Figma 1:1
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang == AppLanguage.th ? 'ตารางของฉัน' : 'My Routines',
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Row(
                    children: [
                      // Camera Scanner / Import QR button
                      Tooltip(
                        message: lang == AppLanguage.th
                            ? 'นำเข้าตารางจาก QR'
                            : 'Import routine from QR',
                        child: Semantics(
                          button: true,
                          label: lang == AppLanguage.th
                              ? 'นำเข้าตารางจาก QR'
                              : 'Import routine from QR',
                          child: Material(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _importRoutineFromQr(context, ref),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.qr_code_scanner_outlined,
                                  size: 20,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Create new routine button
                      Tooltip(
                        message: lang == AppLanguage.th
                            ? 'สร้างตารางฝึกใหม่'
                            : 'Create new routine',
                        child: Semantics(
                          button: true,
                          label: lang == AppLanguage.th
                              ? 'สร้างตารางฝึกใหม่'
                              : 'Create new routine',
                          child: Material(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _createNewRoutine(context, ref),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.add,
                                  size: 22,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Header separator line
            Container(height: 1, color: AppColors.border),
            // Routines content
            Expanded(
              child: state.isLoading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            lang == AppLanguage.th
                                ? 'กำลังโหลดตารางฝึก...'
                                : 'Loading routines...',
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
                                  ? 'ไม่สามารถโหลดตารางฝึกได้'
                                  : 'Failed to load routines',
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
                                  ref.read(routineProvider.notifier).load(),
                              child: Text(
                                lang == AppLanguage.th ? 'ลองใหม่' : 'Retry',
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : state.routines.isEmpty
                  ? _buildEmptyState(context, ref, lang)
                  : _buildRoutinesList(
                      context,
                      ref,
                      state.routines,
                      lang,
                      Theme.of(context).colorScheme.primary,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    AppLanguage lang,
  ) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.fitness_center_outlined,
              size: 64,
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              lang == AppLanguage.th
                  ? 'ยังไม่มีตารางฝึกส่วนตัว'
                  : 'No routines created yet',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              lang == AppLanguage.th
                  ? 'สร้างแม่แบบตารางฝึกเพื่อใช้อ้างอิงการฝึกซ้อม หรือสแกน QR Code จากเพื่อนเพื่อนำมาใช้งานได้ทันที'
                  : 'Create custom routine templates to start workouts quickly, or scan a friend\'s QR Code to import.',
              style: TextStyle(
                color: theme.textTheme.bodySmall?.color,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _createNewRoutine(context, ref),
              icon: const Icon(Icons.add),
              label: Text(
                lang == AppLanguage.th
                    ? 'สร้างตารางฝึกแรก'
                    : 'Create First Routine',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutinesList(
    BuildContext context,
    WidgetRef ref,
    List<RoutineWithDetails> routines,
    AppLanguage lang,
    Color accent,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: routines.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final item = routines[index];
        final routine = item.routine;
        final exercises = item.exercises;

        final gradients = [
          AppColors.cardGradient,
          const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryVariant],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          AppColors.cyanGradient,
        ];
        final gradient = gradients[index % gradients.length];

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Routine Header Image Banner (Modern Hero Banner - Option A)
              SizedBox(
                height: 120,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        RoutineImageHelper.getImageUrl(
                          routine.name,
                          exercises.map((e) => e.exercise.name).toList(),
                        ),
                        fit: BoxFit.cover,
                        cacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round(),
                        errorBuilder: (context, error, stackTrace) => Container(
                          decoration: BoxDecoration(gradient: gradient),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AppColors.surface.withValues(alpha: 0.6),
                              AppColors.surface,
                            ],
                            stops: const [0.0, 0.6, 1.0],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.bg.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'SPLIT #${(index + 1).toString().padLeft(2, '0')} · ${exercises.length} EX',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                routine.name,
                                style: GoogleFonts.barlowCondensed(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                lang == AppLanguage.th
                                    ? '${exercises.length} ท่าออกกำลังกาย'
                                    : '${exercises.length} exercises',
                                style: GoogleFonts.sarabun(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Action buttons Row
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Edit button
                            Tooltip(
                              message: lang == AppLanguage.th
                                  ? 'แก้ไขตาราง ${routine.name}'
                                  : 'Edit ${routine.name}',
                              child: Semantics(
                                button: true,
                                label: lang == AppLanguage.th
                                    ? 'แก้ไขตาราง ${routine.name}'
                                    : 'Edit ${routine.name}',
                                child: Material(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _editRoutine(context, item),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // QR share button
                            Tooltip(
                              message: lang == AppLanguage.th
                                  ? 'แชร์ QR ${routine.name}'
                                  : 'Share QR ${routine.name}',
                              child: Semantics(
                                button: true,
                                label: lang == AppLanguage.th
                                    ? 'แชร์ QR ${routine.name}'
                                    : 'Share QR ${routine.name}',
                                child: Material(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () =>
                                        _shareRoutineAsQr(context, item, lang),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.qr_code_2_outlined,
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Delete button
                            Tooltip(
                              message: lang == AppLanguage.th
                                  ? 'ลบตาราง ${routine.name}'
                                  : 'Delete ${routine.name}',
                              child: Semantics(
                                button: true,
                                label: lang == AppLanguage.th
                                    ? 'ลบตาราง ${routine.name}'
                                    : 'Delete ${routine.name}',
                                child: Material(
                                  color: AppColors.error.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _confirmDeleteRoutine(
                                      context,
                                      ref,
                                      routine.id!,
                                      routine.name,
                                      lang,
                                    ),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.error.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Exercise tag chips list with subtle borders & clean background
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...exercises
                            .take(4)
                            .map(
                              (ex) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Text(
                                  ex.exercise.name,
                                  style: GoogleFonts.sarabun(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ),
                        if (exercises.length > 4)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              '+${exercises.length - 4} ${lang == AppLanguage.th ? 'อื่นๆ' : 'more'}',
                              style: GoogleFonts.sarabun(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Bottom actions: Modern Capsule Start Workout button
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(23),
                          ),
                        ),
                        onPressed: () async {
                          if (ref.read(activeWorkoutProvider).isLoading) return;
                          final exNames = exercises
                              .map((e) => e.exercise.name)
                              .toList();
                          await ref
                              .read(activeWorkoutProvider.notifier)
                              .startSessionFromTemplate(routine.name, exNames);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  lang == AppLanguage.th
                                      ? 'เริ่มเซสชันการฝึก ${routine.name} แล้ว!'
                                      : 'Started session ${routine.name}!',
                                ),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                              ),
                            );
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ActiveWorkoutScreen(),
                              ),
                            );
                          }
                        },
                        child: Text(
                          lang == AppLanguage.th
                              ? 'เริ่มการฝึก'
                              : 'Start Workout',
                          style: GoogleFonts.barlowCondensed(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteRoutine(
    BuildContext context,
    WidgetRef ref,
    int id,
    String name,
    AppLanguage lang,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang == AppLanguage.th ? 'ลบตารางฝึก?' : 'Delete Routine?'),
        content: Text(
          lang == AppLanguage.th
              ? 'คุณแน่ใจว่าต้องการลบตารางฝึก "$name" หรือไม่?'
              : 'Are you sure you want to delete the routine "$name"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang == AppLanguage.th ? 'ยกเลิก' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            child: Text(lang == AppLanguage.th ? 'ลบ' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(routineProvider.notifier).deleteRoutine(id);
    }
  }

  void _shareRoutineAsQr(
    BuildContext context,
    RoutineWithDetails details,
    AppLanguage lang,
  ) {
    final Map<String, dynamic> data = {
      'name': details.routine.name,
      'exercises': details.exercises
          .map(
            (ex) => {
              'name': ex.exercise.name,
              'sets': ex.sets
                  .map(
                    (s) => {
                      'weight_kg': s.weightKg,
                      'reps': s.reps,
                      'is_warmup': s.isWarmup,
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
    };
    final jsonStr = jsonEncode(data);
    final totalSets = details.exercises.fold<int>(
      0,
      (sum, ex) => sum + ex.sets.length,
    );

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang == AppLanguage.th
                                ? 'แชร์ตารางฝึก'
                                : 'Share Routine',
                            style: GoogleFonts.barlowCondensed(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${details.routine.name} · ${details.exercises.length} ${lang == AppLanguage.th ? 'ท่า' : 'exercises'} ($totalSets ${lang == AppLanguage.th ? 'เซ็ต' : 'sets'})',
                            style: GoogleFonts.sarabun(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: lang == AppLanguage.th ? 'ปิด' : 'Close',
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // QR View Container - Centered nicely
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: QrImageView(
                      data: jsonStr,
                      version: QrVersions.auto,
                      size: 200.0,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.bg,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppColors.bg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Exercise List Preview Chips
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.fitness_center_rounded,
                            size: 14,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            lang == AppLanguage.th
                                ? 'รายการท่าในตาราง'
                                : 'Included Exercises',
                            style: GoogleFonts.sarabun(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 112),
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ...details.exercises.take(8).map((ex) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.border,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '${ex.exercise.name} (${ex.sets.length}${lang == AppLanguage.th ? 'เซ็ต' : 's'})',
                                    style: GoogleFonts.sarabun(
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }),
                              if (details.exercises.length > 8)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '+${details.exercises.length - 8} ${lang == AppLanguage.th ? 'ท่าเพิ่มเติม' : 'more'}',
                                    style: GoogleFonts.sarabun(
                                      fontSize: 12,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Close button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      lang == AppLanguage.th ? 'ปิด' : 'Close',
                      style: GoogleFonts.barlowCondensed(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _importRoutineFromQr(BuildContext context, WidgetRef ref) {
    final lang = ref.read(languageProvider);
    bool hasScanned = false;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(
              lang == AppLanguage.th ? 'สแกนคิวอาร์โค้ด' : 'Scan QR Code',
            ),
          ),
          body: MobileScanner(
            onDetect: (capture) async {
              if (hasScanned) return;

              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                hasScanned = true;
                final raw = barcodes.first.rawValue!;
                try {
                  if (raw.length > 32768) {
                    throw const FormatException('QR payload too large');
                  }
                  final decoded = jsonDecode(raw) as Map<String, dynamic>;
                  final rawName = decoded['name'];
                  if (rawName is! String) {
                    throw const FormatException('Invalid routine name');
                  }
                  final name = rawName.trim();
                  if (name.isEmpty || name.length > 100) {
                    throw const FormatException('Invalid routine name length');
                  }

                  final exJson = decoded['exercises'];
                  if (exJson is! List || exJson.isEmpty || exJson.length > 30) {
                    throw const FormatException('Invalid exercises list');
                  }

                  final List<Map<String, dynamic>> exercises = [];
                  for (final item in exJson) {
                    if (item is! Map<String, dynamic>) {
                      throw const FormatException('Invalid exercise item');
                    }
                    final rawExName = item['name'];
                    if (rawExName is! String) {
                      throw const FormatException('Invalid exercise name');
                    }
                    final exName = rawExName.trim();
                    if (exName.isEmpty || exName.length > 100) {
                      throw const FormatException('Invalid exercise name length');
                    }

                    final setsJson = item['sets'];
                    if (setsJson is! List || setsJson.length > 20) {
                      throw const FormatException('Invalid sets list');
                    }

                    final List<Map<String, dynamic>> sets = [];
                    for (final s in setsJson) {
                      if (s is! Map<String, dynamic>) {
                        throw const FormatException('Invalid set item');
                      }
                      final rawWeight = s['weight_kg'];
                      final weight = rawWeight is num
                          ? rawWeight.toDouble()
                          : 0.0;
                      if (!weight.isFinite || weight < 0.0 || weight > 1000.0) {
                        throw const FormatException('Invalid weight value');
                      }

                      final rawReps = s['reps'];
                      final reps = rawReps is int
                          ? rawReps
                          : (rawReps is num ? rawReps.toInt() : 10);
                      if (reps < 1 || reps > 500) {
                        throw const FormatException('Invalid reps value');
                      }

                      final isWarmup = s['is_warmup'] is bool
                          ? s['is_warmup'] as bool
                          : false;

                      sets.add({
                        'weight_kg': weight,
                        'reps': reps,
                        'is_warmup': isWarmup,
                      });
                    }

                    exercises.add({
                      'name': exName,
                      'sets': sets,
                    });
                  }

                  if (!context.mounted) return;
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(
                        lang == AppLanguage.th
                            ? 'ยืนยันการนำเข้าตารางฝึก'
                            : 'Confirm Routine Import',
                      ),
                      content: Text(
                        lang == AppLanguage.th
                            ? 'ต้องการนำเข้า "$name" (${exercises.length} ท่า) หรือไม่?'
                            : 'Import "$name" (${exercises.length} exercises)?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(lang.tr('btn_cancel')),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(
                            lang == AppLanguage.th ? 'นำเข้า' : 'Import',
                          ),
                        ),
                      ],
                    ),
                  );

                  if (confirmed != true) {
                    if (context.mounted) Navigator.pop(context);
                    return;
                  }

                  await ref
                      .read(routineProvider.notifier)
                      .addRoutine(name, exercises);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          lang == AppLanguage.th
                              ? 'นำเข้าตารางฝึก "$name" สำเร็จ!'
                              : 'Imported routine "$name" successfully!',
                        ),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    );
                    Navigator.pop(context); // Pop scanner
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          lang == AppLanguage.th
                              ? 'สแกนล้มเหลว: รูปแบบ QR Code ไม่ถูกต้อง'
                              : 'Scan failed: Invalid QR Code format',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                    Navigator.pop(context); // Pop scanner
                  }
                }
              }
            },
          ),
        ),
      ),
    );
  }

  void _editRoutine(
    BuildContext context,
    RoutineWithDetails routineWithDetails,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _CreateRoutineScreen(routineToEdit: routineWithDetails),
      ),
    );
  }

  void _createNewRoutine(BuildContext context, WidgetRef ref) {
    final lang = ref.read(languageProvider);
    final textController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AnimatedPadding(
              padding: MediaQuery.of(ctx).viewInsets,
              duration: const Duration(milliseconds: 100),
              curve: Curves.decelerate,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      lang == AppLanguage.th
                          ? 'สร้างตารางใหม่'
                          : 'Create New Routine',
                      style: GoogleFonts.barlowCondensed(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: textController,
                      autofocus: true,
                      style: GoogleFonts.sarabun(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: lang == AppLanguage.th
                            ? 'ชื่อตารางฝึก เช่น Push Day'
                            : 'Routine Name e.g. Push Day',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.inputBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        // Cancel button
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surfaceElevated,
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                lang == AppLanguage.th ? 'ยกเลิก' : 'Cancel',
                                style: GoogleFonts.sarabun(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Create button
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: () {
                                final name = textController.text.trim();
                                if (name.isEmpty) return;
                                Navigator.pop(ctx);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _CreateRoutineScreen(initialName: name),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                foregroundColor: AppColors.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                lang == AppLanguage.th
                                    ? 'สร้างตาราง'
                                    : 'Create Routine',
                                style: GoogleFonts.barlowCondensed(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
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
          },
        );
      },
    );
  }
}

class _CreateRoutineScreen extends ConsumerStatefulWidget {
  final String? initialName;
  final RoutineWithDetails? routineToEdit;

  const _CreateRoutineScreen({this.initialName, this.routineToEdit});

  @override
  ConsumerState<_CreateRoutineScreen> createState() =>
      _CreateRoutineScreenState();
}

class _CreateRoutineScreenState extends ConsumerState<_CreateRoutineScreen> {
  late final TextEditingController _nameCtrl;
  final List<Map<String, dynamic>> _exercises = [];
  int _nextKey = 0;
  bool _isSaving = false;

  String _genKey() => 'routine_ex_${_nextKey++}';

  @override
  void initState() {
    super.initState();
    final editItem = widget.routineToEdit;
    if (editItem != null) {
      _nameCtrl = TextEditingController(text: editItem.routine.name);
      for (final ex in editItem.exercises) {
        _exercises.add({
          '_key': _genKey(),
          'name': ex.exercise.name,
          'sets': ex.sets
              .map(
                (s) => {
                  'weight_kg': s.weightKg,
                  'reps': s.reps,
                  'is_warmup': s.isWarmup,
                },
              )
              .toList(),
        });
      }
    } else {
      _nameCtrl = TextEditingController(text: widget.initialName ?? '');
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  int get _duplicateCount {
    final seen = <String>{};
    int dupes = 0;
    for (final ex in _exercises) {
      final norm = (ex['name'] as String).trim().toLowerCase();
      if (!seen.add(norm)) dupes++;
    }
    return dupes;
  }

  void _removeDuplicateExercises() {
    final seen = <String>{};
    setState(() {
      _exercises.retainWhere((ex) {
        final norm = (ex['name'] as String).trim().toLowerCase();
        return seen.add(norm);
      });
    });
  }

  Future<void> _addExercise() async {
    if (_isSaving) return;
    final existingNames = _exercises.map((e) => e['name'] as String).toSet();
    final name = await showAddExerciseSheet(
      context,
      existingNames: existingNames,
    );
    if (name != null && name.trim().isNotEmpty) {
      final cleanName = name.trim();
      final isDuplicate = _exercises.any(
        (e) => (e['name'] as String).trim().toLowerCase() == cleanName.toLowerCase(),
      );
      if (isDuplicate) {
        if (mounted) {
          final lang = ref.read(languageProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                lang == AppLanguage.th
                    ? 'ท่า "$cleanName" มีอยู่ในตารางนี้แล้ว'
                    : '"$cleanName" is already in this routine',
              ),
              backgroundColor: Colors.orangeAccent.shade700,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
        return;
      }
      setState(() {
        _exercises.add({
          '_key': _genKey(),
          'name': cleanName,
          'sets': <Map<String, dynamic>>[],
        });
      });
    }
  }

  void _removeExercise(int index) {
    if (_isSaving) return;
    setState(() {
      _exercises.removeAt(index);
    });
  }

  void _reorderExercises(int oldIndex, int newIndex) {
    if (_isSaving) return;
    setState(() {
      if (newIndex > oldIndex) newIndex--;
      final item = _exercises.removeAt(oldIndex);
      _exercises.insert(newIndex, item);
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameCtrl.text.trim();
    final lang = ref.read(languageProvider);
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == AppLanguage.th
                ? 'กรุณากรอกชื่อตารางฝึก'
                : 'Please enter routine name',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == AppLanguage.th
                ? 'กรุณาเพิ่มท่าออกกำลังกายอย่างน้อย 1 ท่า'
                : 'Please add at least 1 exercise',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final payload = _exercises
          .map(
            (e) => {
              'name': (e['name'] as String).trim(),
              'sets': List<Map<String, dynamic>>.from(
                e['sets'] as List<dynamic>,
              ),
            },
          )
          .toList();

      if (widget.routineToEdit != null) {
        await ref
            .read(routineProvider.notifier)
            .updateRoutine(widget.routineToEdit!.routine.id!, name, payload);
      } else {
        await ref.read(routineProvider.notifier).addRoutine(name, payload);
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang == AppLanguage.th
                  ? 'บันทึกตารางฝึกไม่สำเร็จ: $e'
                  : 'Failed to save routine: $e',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final textMuted = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final dupes = _duplicateCount;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.routineToEdit != null
              ? (lang == AppLanguage.th ? 'แก้ไขตารางฝึก' : 'Edit Routine')
              : (lang == AppLanguage.th
                    ? 'สร้างตารางฝึกใหม่'
                    : 'Create Routine'),
          style: GoogleFonts.barlowCondensed(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  )
                : Text(
                    lang == AppLanguage.th ? 'บันทึก' : 'Save',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  autofocus: widget.routineToEdit == null,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: lang == AppLanguage.th
                        ? 'ชื่อตารางฝึก (เช่น Push Day)'
                        : 'Routine Name (e.g. Push Day)',
                    prefixIcon: const Icon(Icons.edit_note_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang == AppLanguage.th
                              ? 'ท่าออกกำลังกายในตาราง'
                              : 'Exercises',
                          style: GoogleFonts.sarabun(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: textMuted,
                          ),
                        ),
                        if (_exercises.length > 1)
                          Text(
                            lang == AppLanguage.th
                                ? 'ลากไอคอน ≡ เพื่อจัดลำดับ'
                                : 'Drag ≡ to reorder',
                            style: GoogleFonts.sarabun(
                              fontSize: 11,
                              color: textMuted.withValues(alpha: 0.8),
                            ),
                          ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _isSaving ? null : _addExercise,
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        lang == AppLanguage.th ? 'เพิ่มท่า' : 'Add Exercise',
                      ),
                    ),
                  ],
                ),
                if (dupes > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orangeAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.orangeAccent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: Colors.orangeAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            lang == AppLanguage.th
                                ? 'พบท่าซ้ำในตาราง $dupes รายการ'
                                : 'Found $dupes duplicate exercises',
                            style: GoogleFonts.sarabun(
                              fontSize: 13,
                              color: Colors.orangeAccent.shade100,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _isSaving ? null : _removeDuplicateExercises,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.orangeAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            lang == AppLanguage.th ? 'ลบท่าซ้ำ' : 'Remove',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _exercises.isEmpty
                ? Center(
                    child: Text(
                      lang == AppLanguage.th
                          ? 'ยังไม่ได้เพิ่มท่าบริหารใดๆ'
                          : 'No exercises added yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    buildDefaultDragHandles: false,
                    onReorder: _reorderExercises,
                    proxyDecorator: (child, index, animation) {
                      return Material(
                        color: Colors.transparent,
                        elevation: 6,
                        shadowColor: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                        child: child,
                      );
                    },
                    itemCount: _exercises.length,
                    itemBuilder: (context, exIdx) {
                      final ex = _exercises[exIdx];
                      final itemKey = ex['_key'] as String;

                      return Padding(
                        key: ValueKey(itemKey),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          color: AppColors.surfaceElevated,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                ReorderableDragStartListener(
                                  index: exIdx,
                                  enabled: !_isSaving,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                    child: Icon(
                                      Icons.drag_handle_rounded,
                                      size: 20,
                                      color: textMuted,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${exIdx + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    ex['name'] as String,
                                    style: GoogleFonts.sarabun(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: lang == AppLanguage.th
                                      ? 'ลบท่า'
                                      : 'Remove exercise',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: AppColors.error,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  onPressed: _isSaving
                                      ? null
                                      : () => _removeExercise(exIdx),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}