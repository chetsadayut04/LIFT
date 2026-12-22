import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import 'rest_timer_provider.dart';

class RestTimerBottomSheet extends ConsumerWidget {
  const RestTimerBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(restTimerProvider);
    final lang = ref.watch(languageProvider);
    final notifier = ref.read(restTimerProvider.notifier);
    final mins = timer.secondsLeft ~/ 60;
    final secs = timer.secondsLeft % 60;
    final timeStr =
        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    final isDone = timer.secondsLeft == 0 && timer.isRunning == false && timer.totalSeconds > 0;
    final isReady = !timer.isRunning && !isDone && timer.secondsLeft > 0;
    final isCountdownWarning = timer.isRunning && timer.secondsLeft <= 3 && timer.secondsLeft > 0;

    final theme = Theme.of(context);
    final textMuted = theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final textPrimary = theme.textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final accent = theme.colorScheme.primary;
    final border = theme.colorScheme.outline;

    void closeTimer() {
      HapticFeedback.lightImpact();
      notifier.reset();
      Navigator.of(context).pop();
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'REST',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 28),
          // Timer circle (tappable when countdown is done to dismiss)
          Semantics(
            button: isDone,
            label: isDone
                ? (lang == AppLanguage.th ? 'เสร็จสิ้นการพัก แตะเพื่อปิด' : 'Rest complete, tap to dismiss')
                : (lang == AppLanguage.th ? 'เวลาพักคงเหลือ $timeStr' : 'Rest timer $timeStr remaining'),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: isDone ? closeTimer : null,
              child: SizedBox(
                width: 160,
                height: 160,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: isReady ? 1.0 : timer.progress,
                        strokeWidth: 6,
                        backgroundColor: border,
                        color: isDone
                            ? accent
                            : isCountdownWarning
                                ? AppColors.warning
                                : isReady
                                    ? border
                                    : accent,
                      ),
                    ),
                    Text(
                      isDone ? 'GO!' : timeStr,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                        color: isDone
                            ? accent
                            : isCountdownWarning
                                ? AppColors.warning
                                : isReady
                                    ? textMuted
                                    : textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Adjust buttons (always visible)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _AdjustButton(label: '−30s', onTap: () => notifier.adjust(-30)),
              const SizedBox(width: 8),
              _AdjustButton(label: '−15s', onTap: () => notifier.adjust(-15)),
              const SizedBox(width: 8),
              _AdjustButton(label: '+15s', onTap: () => notifier.adjust(15)),
              const SizedBox(width: 8),
              _AdjustButton(label: '+30s', onTap: () => notifier.adjust(30)),
            ],
          ),
          const SizedBox(height: 16),

          // Action button: Done -> GO (dismiss), Ready -> Start, Running -> Skip
          SizedBox(
            width: double.infinity,
            height: 48,
            child: isDone
                ? FilledButton.icon(
                    onPressed: closeTimer,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text(
                      'GO !',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  )
                : isReady
                    ? FilledButton.icon(
                        onPressed: () => notifier.start(seconds: timer.secondsLeft),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(lang.tr('btn_start')),
                      )
                    : OutlinedButton(
                        onPressed: () {
                          notifier.skip();
                          Navigator.of(context).pop();
                        },
                        child: Text(lang.tr('btn_skip')),
                      ),
          ),
        ],
      ),
    );
  }
}

class _AdjustButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AdjustButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(72, 44),
      ),
      child: Text(label),
    );
  }
}
