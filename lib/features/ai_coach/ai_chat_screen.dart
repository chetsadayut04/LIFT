import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import 'ai_chat_provider.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    if (ref.read(aiChatProvider).isLoading) return;
    _inputController.clear();
    setState(() {});
    final future = ref.read(aiChatProvider.notifier).sendMessage(text);
    _scrollToBottom();
    await future;
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiChatProvider);
    final lang = ref.watch(languageProvider);

    final bg = Theme.of(context).scaffoldBackgroundColor;
    final accent = Theme.of(context).colorScheme.primary;
    final surface = Theme.of(context).cardTheme.color ?? AppColors.surface;

    final textPrimary =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textPrimary;
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;

    final chips = lang == AppLanguage.th
        ? [
            "วิเคราะห์การฝึกสัปดาห์นี้",
            "แนะนำน้ำหนักเพิ่ม (PR)",
            "จัดตาราง Upper/Lower 4 วัน",
            "เทคนิค Bench Press",
          ]
        : [
            "Analyze this week",
            "Progressive overload tips",
            "4-day Upper/Lower split",
            "Bench Press technique",
          ];

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Telemetry Coach Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              decoration: const BoxDecoration(
                color: AppColors.bg,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderHighlight),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.sports_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LIFT Coach',
                          style: GoogleFonts.barlowCondensed(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Row(
                          children: [
                            if (state.isLoading) ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              state.isLoading
                                  ? (lang == AppLanguage.th
                                        ? 'กำลังวิเคราะห์ข้อมูลและคิดคำตอบ...'
                                        : 'Analyzing your workout data...')
                                  : (lang == AppLanguage.th
                                        ? 'วิทยาศาสตร์การกีฬา · พร้อมให้คำปรึกษา'
                                        : 'Sports Science · Ready'),
                              style: GoogleFonts.sarabun(
                                fontSize: 12,
                                color: state.isLoading
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: textMuted),
                    tooltip: lang == AppLanguage.th
                        ? 'ลบประวัติแชท'
                        : 'Clear Chat History',
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(
                            lang == AppLanguage.th
                                ? 'ลบประวัติแชท?'
                                : 'Clear Chat History?',
                          ),
                          content: Text(
                            lang == AppLanguage.th
                                ? 'ต้องการลบประวัติการสนทนาทั้งหมดใน AI Coach หรือไม่?'
                                : 'Are you sure you want to clear all conversation history?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(
                                lang == AppLanguage.th ? 'ยกเลิก' : 'Cancel',
                              ),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.error,
                                foregroundColor: AppColors.onError,
                              ),
                              child: Text(
                                lang == AppLanguage.th ? 'ลบ' : 'Clear',
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm != true || !mounted) return;
                      await ref.read(aiChatProvider.notifier).clearHistory();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            lang == AppLanguage.th
                                ? 'ลบประวัติการสนทนาทั้งหมดแล้ว'
                                : 'All chat history cleared',
                          ),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Messages area
            Expanded(
              child: state.messages.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/images/ai_coach.webp',
                                width: 90,
                                height: 90,
                                fit: BoxFit.contain,
                                cacheWidth:
                                    (90 *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .round(),
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 30,
                                        color: accent,
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              lang == AppLanguage.th
                                  ? 'เริ่มต้นการสนทนากับ LIFT AI'
                                  : 'Start chatting with LIFT AI',
                              style: GoogleFonts.barlowCondensed(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              lang == AppLanguage.th
                                  ? 'สอบถามเทคนิคการฝึก ตารางซ้อม โภชนาการ หรือสถิติของคุณ'
                                  : 'Ask about workouts, routines, nutrition, or your statistics',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.sarabun(
                                fontSize: 14,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      itemCount:
                          state.messages.length + (state.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == state.messages.length) {
                          return _AiThinkingBubble(
                            accent: accent,
                            isThai: lang == AppLanguage.th,
                          );
                        }
                        final msg = state.messages[index];
                        return _buildChatBubble(
                          context,
                          msg,
                          accent,
                          surface,
                          textPrimary,
                          textMuted,
                        );
                      },
                    ),
            ),

            // Persistent Quick Diagnostic Chips
            if (!state.isLoading)
              Container(
                height: 44,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final text = chips[index];
                    return Semantics(
                      button: true,
                      label: text,
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => _sendMessage(text),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppColors.border),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              text,
                              style: GoogleFonts.sarabun(
                                fontSize: 13,
                                color: accent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Input bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bg.withValues(alpha: 0.98),
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _sendMessage,
                      style: GoogleFonts.sarabun(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                      onChanged: (val) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: lang == AppLanguage.th
                            ? 'ถามเรื่องการฝึกซ้อม...'
                            : 'Ask anything about fitness...',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        filled: true,
                        fillColor: AppColors.inputBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: accent, width: 1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Send button
                  Semantics(
                    button: true,
                    label: lang == AppLanguage.th ? 'ส่งข้อความ' : 'Send message',
                    child: Material(
                      color: state.isLoading
                          ? AppColors.surfaceElevated
                          : (_inputController.text.trim().isNotEmpty
                                ? accent
                                : AppColors.surfaceElevated),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: state.isLoading
                            ? null
                            : () => _sendMessage(_inputController.text),
                        child: SizedBox(
                          width: 46,
                          height: 46,
                          child: Center(
                            child: state.isLoading
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: accent,
                                    ),
                                  )
                                : Icon(
                                    Icons.arrow_upward,
                                    color: _inputController.text.trim().isNotEmpty
                                        ? AppColors.onPrimary
                                        : AppColors.textMuted,
                                    size: 20,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(
    BuildContext context,
    ChatMessage msg,
    Color accent,
    Color surface,
    Color textPrimary,
    Color textMuted,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: msg.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.15),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.bolt_rounded, size: 16, color: accent),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: msg.isUser ? accent : AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: msg.isUser
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                  bottomRight: msg.isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                ),
                border: msg.isUser
                    ? null
                    : Border.all(color: AppColors.border, width: 1),
              ),
              child: MarkdownBody(
                data: msg.text,
                styleSheet: MarkdownStyleSheet(
                  p: GoogleFonts.sarabun(
                    color: msg.isUser
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    fontSize: 14,
                    height: 1.6,
                  ),
                  h1: GoogleFonts.barlowCondensed(
                    color: msg.isUser ? AppColors.onPrimary : accent,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  h2: GoogleFonts.barlowCondensed(
                    color: msg.isUser ? AppColors.onPrimary : accent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  h3: GoogleFonts.barlowCondensed(
                    color: msg.isUser ? AppColors.onPrimary : accent,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  listBullet: TextStyle(
                    color: msg.isUser
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                  ),
                  strong: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: msg.isUser ? AppColors.onPrimary : accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiThinkingBubble extends StatefulWidget {
  final Color accent;
  final bool isThai;

  const _AiThinkingBubble({required this.accent, required this.isThai});

  @override
  State<_AiThinkingBubble> createState() => _AiThinkingBubbleState();
}

class _AiThinkingBubbleState extends State<_AiThinkingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final pulse =
                  0.65 +
                  0.35 *
                      (0.5 + 0.5 * math.sin(_controller.value * 2 * math.pi));
              return Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.1 + 0.12 * pulse),
                  border: Border.all(
                    color: widget.accent.withValues(alpha: 0.2 + 0.35 * pulse),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.sports_rounded,
                  size: 16,
                  color: widget.accent.withValues(alpha: pulse),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < 3; i++) ...[
                      _buildBouncingDot(i),
                      if (i < 2) const SizedBox(width: 5),
                    ],
                    const SizedBox(width: 10),
                    Text(
                      widget.isThai ? '...' : '...',
                      style: GoogleFonts.sarabun(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBouncingDot(int index) {
    final phase = (_controller.value * 2 * math.pi) - (index * 0.75);
    final wave = math.max(0.0, math.sin(phase));
    final offsetY = -4.5 * wave;
    final opacity = 0.35 + 0.65 * wave;
    final scale = 0.85 + 0.25 * wave;

    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        scale: scale,
        child: SizedBox(
          width: 7,
          height: 7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.accent.withValues(alpha: opacity),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
