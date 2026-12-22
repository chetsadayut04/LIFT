import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/providers/tab_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/routine_image_helper.dart';
import '../home/home_provider.dart';
import '../stats/stats_provider.dart';
import 'history_provider.dart';
import 'session_detail_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    final lang = ref.watch(languageProvider);

    final textSec = Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textSecondary;
    final textMuted = Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    return Scaffold(
      appBar: AppBar(title: Text(lang.tr('nav_history'))),
      body: history.when(
        loading: () => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 14),
              Text(
                lang == AppLanguage.th
                    ? 'กำลังโหลดประวัติการฝึก...'
                    : 'Loading workout history...',
                style: GoogleFonts.sarabun(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        error: (e, _) => Center(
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
                      ? 'ไม่สามารถโหลดประวัติได้: $e'
                      : 'Error loading history: $e',
                  style: TextStyle(color: textSec),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.read(historyProvider.notifier).load(),
                  child: Text(lang == AppLanguage.th ? 'ลองใหม่' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (sessions) {
          if (sessions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/images/empty_history.webp',
                        width: 120,
                        height: 120,
                        fit: BoxFit.contain,
                        cacheWidth: (120 * MediaQuery.devicePixelRatioOf(context)).round(),
                        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      lang.tr('history_no_records'),
                      style: GoogleFonts.sarabun(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () {
                        ref.read(activeTabProvider.notifier).state = 0;
                        Navigator.pop(context);
                      },
                      child: Text(
                        lang == AppLanguage.th
                            ? 'ไปหน้าหลักเพื่อเริ่มฝึก'
                            : 'Go to Home to Start',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          // Build grouped list: interleave month headers
          final items = <Object>[];
          String? lastMonth;
          for (final s in sessions) {
            final month = s.session.date.substring(0, 7);
            if (month != lastMonth) {
              items.add(month);
              lastMonth = month;
            }
            items.add(s);
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final item = items[i];
              if (item is String) {
                // Month header
                final parts = item.split('-');
                final y = int.tryParse(parts[0]) ?? 0;
                final m = int.tryParse(parts[1]) ?? 1;
                const thaiMonths = ['', 'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', 'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'];
                const enMonths = ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
                
                final monthStr = lang == AppLanguage.th ? thaiMonths[m] : enMonths[m];
                final yearStr = lang == AppLanguage.th ? '${y + 543}' : '$y';
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                  child: Text(
                    '$monthStr $yearStr',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textMuted, letterSpacing: 0.5),
                  ),
                );
              }
              final s = item as SessionSummary;
              return Column(
                children: [
                  _SessionTile(
                    summary: s,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SessionDetailScreen(sessionId: s.session.id!)),
                    ).then((_) => ref.read(historyProvider.notifier).load()),
                    onDelete: () => _confirmDelete(
                      context,
                      lang,
                      s.session.date,
                      () async {
                        await ref.read(historyProvider.notifier).deleteSession(s.session.id!);
                        ref.read(homeProvider.notifier).load();
                        ref.read(statsProvider.notifier).load();
                      },
                    ),
                  ),
                  const Divider(height: 1),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, AppLanguage lang, String date, VoidCallback onConfirm) {
    final parts = date.split('-');
    final dateStr = parts.length == 3 ? '${parts[2]}/${parts[1]}/${parts[0]}' : date;
    return showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(lang.tr('dialog_delete_session')),
        content: Text('${lang.tr('dialog_delete_session_desc')}$dateStr?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.tr('btn_cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A0800),
              foregroundColor: const Color(0xFFFF5A3C),
            ),
            child: Text(lang.tr('btn_delete')),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends ConsumerWidget {
  final SessionSummary summary;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _SessionTile({required this.summary, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final s = summary.session;
    final parts = s.date.split('-');
    final day = parts.length == 3 ? parts[2] : '?';
    final month = parts.length == 3 ? _monthStr(int.tryParse(parts[1]) ?? 1, lang) : s.date;
    final exerciseLabel = lang == AppLanguage.th ? 'ท่า' : 'exercises';

    final accent = Theme.of(context).colorScheme.primary;
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final textSec = Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textSecondary;
    final textMuted = Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Muscle group thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                RoutineImageHelper.getImageUrl(s.name ?? ''),
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                cacheWidth: (44 * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Date block
            SizedBox(
              width: 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      letterSpacing: -0.5,
                      color: textPrimary,
                    ),
                  ),
                  Text(
                    month,
                    style: TextStyle(fontSize: 11, color: textSec, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.name != null)
                    Text(
                      s.name!,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: textPrimary,
                      ),
                    ),
                  Text(
                    '${summary.exerciseCount} $exerciseLabel · ${summary.setCount} sets',
                    style: TextStyle(fontSize: 13, color: textSec, height: 1.3),
                  ),
                ],
              ),
            ),
            // Finished / active indicator
            if (!s.isFinished)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(lang.tr('history_active_badge'),
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.warning)),
              )
            else
              Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
            IconButton(
              onPressed: onDelete,
              tooltip: lang.tr('btn_delete'),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(Icons.delete_outline, size: 18, color: textMuted),
            ),
            Icon(Icons.chevron_right, size: 18, color: textMuted),
          ],
        ),
      ),
    );
  }

  String _monthStr(int m, AppLanguage lang) {
    const monthsTh = [
      '', 'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
    ];
    const monthsEn = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final list = lang == AppLanguage.th ? monthsTh : monthsEn;
    return m >= 1 && m <= 12 ? list[m] : '';
  }
}