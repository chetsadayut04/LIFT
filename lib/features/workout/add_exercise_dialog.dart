import 'package:flutter/material.dart';
import '../../core/constants/preset_exercises.dart';
import '../../core/database/custom_exercise_dao.dart';
import '../../core/database/exercise_dao.dart';
import '../../core/utils/exercise_search_helper.dart';

// ลบค่าสีคงที่เพื่อให้ดึงจาก Theme.of(context) ไดนามิก

Future<String?> showAddExerciseSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddExerciseSheet(),
  );
}

class _AddExerciseSheet extends StatefulWidget {
  const _AddExerciseSheet();

  @override
  State<_AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _AddExerciseSheetState extends State<_AddExerciseSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _customDao = CustomExerciseDao();
  List<String> _all = [];
  List<String> _recent = [];
  List<String> _customNames = [];
  String _query = '';
  bool _hasSelected = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final dao = ExerciseDao();
    final results = await Future.wait([
      dao.getAllNames(),
      dao.getRecentNames(),
      _customDao.getAllNames(),
    ]);
    if (mounted) {
      setState(() {
        _all = results[0];
        _recent = results[1];
        _customNames = results[2];
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _select(String name) {
    if (_hasSelected) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _hasSelected = true;
    _customDao.insert(trimmed);
    Navigator.of(context).pop(trimmed);
  }

  Future<void> _deleteExercise(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ลบท่า?'),
        content: Text('ลบ "$name" ออกจากรายการ?\nประวัติ set ทั้งหมดของท่านี้จะถูกลบด้วย'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A0800),
              foregroundColor: const Color(0xFFFF5A3C),
            ),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final dao = ExerciseDao();
    await dao.deleteByName(name);
    await _customDao.deleteByName(name);
    await _loadData();
  }

  List<String> get _combinedCandidates {
    final Set<String> seenLower = {};
    final List<String> result = [];

    void addList(List<String> list) {
      for (final item in list) {
        final trimmed = item.trim();
        if (trimmed.isEmpty) continue;
        if (seenLower.add(trimmed.toLowerCase())) {
          result.add(trimmed);
        }
      }
    }

    addList(_recent);
    addList(_customNames);
    addList(_all);
    addList(kPresetExercises);
    return result;
  }

  List<String> get _filtered {
    final candidates = _combinedCandidates;
    if (_query.isEmpty) {
      final recentLower = _recent.map((r) => r.trim().toLowerCase()).toSet();
      return candidates
          .where((c) => !recentLower.contains(c.toLowerCase()))
          .toList();
    }
    return ExerciseSearchHelper.searchAndRank(
      query: _query,
      candidates: candidates,
    );
  }

  bool get _hasExactMatch =>
      _combinedCandidates.any((s) => s.toLowerCase() == _query.toLowerCase().trim());

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final filtered = _filtered;
    final theme = Theme.of(context);
    final textMuted = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final accent = theme.colorScheme.primary;
    final surfaceColor = theme.cardTheme.color ?? theme.colorScheme.surface;
    final outlineColor = theme.colorScheme.outline;

    return SizedBox(
      height: screenHeight * 0.85,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: outlineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Search bar (Pinned at top - never pushed off screen)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'ค้นหาหรือพิมพ์ชื่อท่า...',
                  prefixIcon: Icon(Icons.search, size: 20, color: textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: theme.scaffoldBackgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) _select(v);
                },
              ),
            ),

            const SizedBox(height: 8),

            // Adaptive Scrollable List
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 16),
                children: [
                // Recent section (only when not searching)
                if (_query.isEmpty && _recent.isNotEmpty) ...[
                  const _SectionLabel('ล่าสุด'),
                  ..._recent.map((n) => _ExerciseItem(
                        name: n,
                        onTap: () => _select(n),
                        onLongPress: () => _deleteExercise(n),
                      )),
                  const SizedBox(height: 8),
                  const _SectionLabel('ทั้งหมด / แนะนำ'),
                ] else if (_query.isNotEmpty) ...[
                  const _SectionLabel('ผลการค้นหาใกล้เคียง'),
                ],

                // Filtered / all list
                if (filtered.isEmpty && _query.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Icon(Icons.fitness_center, size: 32, color: outlineColor),
                        const SizedBox(height: 10),
                        Text('ยังไม่มีท่าในระบบ',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textMuted)),
                        const SizedBox(height: 4),
                        Text('พิมพ์ชื่อท่าด้านบนเพื่อเพิ่มใหม่',
                            style: TextStyle(fontSize: 12, color: textMuted)),
                      ],
                    ),
                  )
                else if (filtered.isEmpty && _query.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'ไม่พบท่าที่ชื่อว่า "$_query"',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: textMuted),
                    ),
                  )
                else
                  ...filtered.map((n) => _ExerciseItem(
                        name: n,
                        isPreset: kPresetExercises.contains(n) && !_all.contains(n) && !_recent.contains(n),
                        onTap: () => _select(n),
                        onLongPress: _all.contains(n) ? () => _deleteExercise(n) : null,
                      )),

                // Create new option
                if (_query.trim().isNotEmpty && !_hasExactMatch) ...[
                  const Divider(height: 16),
                  _ExerciseItem(
                    name: 'เพิ่ม "${_query.trim()}"',
                    icon: Icons.add_circle_outline,
                    iconColor: accent,
                    nameColor: accent,
                    onTap: () => _select(_query.trim()),
                  ),
                ],

                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    final textMuted = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          color: textMuted,
        ),
      ),
    );
  }
}

class _ExerciseItem extends StatelessWidget {
  final String name;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final IconData icon;
  final Color? iconColor;
  final Color? nameColor;
  final bool isPreset;

  const _ExerciseItem({
    required this.name,
    required this.onTap,
    this.onLongPress,
    this.icon = Icons.fitness_center,
    this.iconColor,
    this.nameColor,
    this.isPreset = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedIconColor = iconColor ?? theme.textTheme.bodySmall?.color ?? Colors.grey;
    final resolvedNameColor = nameColor ?? theme.textTheme.bodyLarge?.color ?? Colors.white;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: resolvedIconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: resolvedNameColor,
                ),
              ),
            ),
            if (isPreset)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'แนะนำ',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

