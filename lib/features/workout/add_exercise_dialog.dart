import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/preset_exercises.dart';
import '../../core/database/custom_exercise_dao.dart';
import '../../core/database/exercise_dao.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/exercise_search_helper.dart';

/// Shows the redesigned categorized, search-capped sheet for adding an exercise.
Future<String?> showAddExerciseSheet(
  BuildContext context, {
  Set<String> existingNames = const {},
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddExerciseSheet(existingNames: existingNames),
  );
}

/// Reusable searchable & categorized exercise selector sheet (e.g., for Stats PR Trend).
Future<String?> showExerciseSelectorSheet(
  BuildContext context, {
  required List<String> exercises,
  String? selectedName,
  bool isThai = true,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ExerciseSelectorSheet(
      exercises: exercises,
      selectedName: selectedName,
      isThai: isThai,
    ),
  );
}

const _kTabRecent = 'recent';
const _kTabMine = 'mine';
const _kInitialSearchLimit = 8;

class _AddExerciseSheet extends ConsumerStatefulWidget {
  final Set<String> existingNames;

  const _AddExerciseSheet({this.existingNames = const {}});

  @override
  ConsumerState<_AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _AddExerciseSheetState extends ConsumerState<_AddExerciseSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _customDao = CustomExerciseDao();

  List<String> _all = [];
  List<String> _recent = [];
  List<String> _customNames = [];
  String _query = '';
  String _selectedTab = _kTabRecent;
  bool _showAllSearchResults = false;
  bool _hasSelected = false;

  late final Set<String> _existingLower = widget.existingNames
      .map((e) => e.trim().toLowerCase())
      .toSet();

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
        // If user has no recent exercises yet, start cleanly on Chest category
        if (_selectedTab == _kTabRecent && _recent.isEmpty) {
          _selectedTab = _all.isNotEmpty || _customNames.isNotEmpty
              ? _kTabMine
              : ExerciseCategory.chest.name;
        }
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
    if (_existingLower.contains(trimmed.toLowerCase())) return;
    _hasSelected = true;
    _customDao.insert(trimmed);
    Navigator.of(context).pop(trimmed);
  }

  Future<void> _deleteExercise(String name) async {
    final isTh = ref.read(languageProvider) == AppLanguage.th;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isTh ? 'ลบท่า?' : 'Delete Exercise?'),
        content: Text(
          isTh
              ? 'ลบ "$name" ออกจากรายการ?\nประวัติ set ทั้งหมดของท่านี้จะถูกลบด้วย'
              : 'Remove "$name" from your history?\nAll recorded sets for this exercise will also be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isTh ? 'ยกเลิก' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A0800),
              foregroundColor: const Color(0xFFFF5A3C),
            ),
            child: Text(isTh ? 'ลบ' : 'Delete'),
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

  List<String> get _myExercises {
    final seen = <String>{};
    final result = <String>[];
    for (final list in [_customNames, _all]) {
      for (final item in list) {
        final t = item.trim();
        if (t.isNotEmpty && seen.add(t.toLowerCase())) {
          result.add(t);
        }
      }
    }
    return result;
  }

  List<String> get _combinedCandidates {
    final seenLower = <String>{};
    final result = <String>[];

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

  List<String> get _searchResults {
    return ExerciseSearchHelper.searchAndRank(
      query: _query,
      candidates: _combinedCandidates,
    );
  }

  List<String> get _browseItems {
    if (_selectedTab == _kTabRecent) {
      return _recent.take(8).toList();
    }
    if (_selectedTab == _kTabMine) {
      return _myExercises;
    }
    final cat = ExerciseCategory.values.firstWhere(
      (c) => c.name == _selectedTab,
      orElse: () => ExerciseCategory.chest,
    );
    final seen = <String>{};
    final result = <String>[];
    // Include user's own exercises matching this category first, then presets
    for (final name in _myExercises) {
      if (classifyExerciseCategory(name) == cat &&
          seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    for (final name in kCategorizedPresetExercises[cat] ?? const <String>[]) {
      if (seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    return result;
  }

  bool get _hasExactMatch => _combinedCandidates
      .any((s) => s.toLowerCase() == _query.toLowerCase().trim());

  @override
  Widget build(BuildContext context) {
    final isTh = ref.watch(languageProvider) == AppLanguage.th;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final theme = Theme.of(context);
    final textMuted = theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final accent = theme.colorScheme.primary;
    final surfaceColor = theme.cardTheme.color ?? theme.colorScheme.surface;
    final outlineColor = theme.colorScheme.outline;

    final isSearching = _query.trim().isNotEmpty;
    final allSearchMatches = isSearching ? _searchResults : const <String>[];
    final visibleSearchMatches = _showAllSearchResults
        ? allSearchMatches
        : allSearchMatches.take(_kInitialSearchLimit).toList();
    final hiddenSearchCount =
        allSearchMatches.length - visibleSearchMatches.length;

    final browseItems = isSearching ? const <String>[] : _browseItems;

    final tabs = <({String id, String label})>[
      if (_recent.isNotEmpty)
        (id: _kTabRecent, label: isTh ? 'ล่าสุด' : 'Recent'),
      if (_myExercises.isNotEmpty)
        (id: _kTabMine, label: isTh ? 'ของฉัน' : 'Mine'),
      for (final cat in ExerciseCategory.values.where(
        (c) => c != ExerciseCategory.other,
      ))
        (id: cat.name, label: cat.label(isTh)),
    ];

    return SizedBox(
      height: screenHeight * 0.82,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Drag Handle
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: outlineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: isTh
                      ? 'ค้นหาหรือพิมพ์ชื่อท่าใหม่...'
                      : 'Search or type a new exercise...',
                  prefixIcon: Icon(Icons.search, size: 20, color: textMuted),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() {
                              _query = '';
                              _showAllSearchResults = false;
                            });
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
                onChanged: (v) => setState(() {
                  _query = v;
                  _showAllSearchResults = false;
                }),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) _select(v);
                },
              ),
            ),

            // Category Filter Chips (when not searching)
            if (!isSearching) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: tabs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final tab = tabs[idx];
                    final selected = _selectedTab == tab.id;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedTab = tab.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? accent
                              : theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected ? Colors.transparent : outlineColor,
                          ),
                        ),
                        child: Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.onPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 8),
            Divider(height: 1, color: outlineColor.withValues(alpha: 0.6)),

            // Scrollable Results
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(16, 10, 16, bottom + 16),
                children: [
                  // Pinned Create New Option at TOP when searching & no exact match
                  if (isSearching && !_hasExactMatch) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: _ExerciseItem(
                        name: isTh
                            ? 'เพิ่มท่าใหม่ "${_query.trim()}"'
                            : 'Create "${_query.trim()}"',
                        icon: Icons.add_circle_outline_rounded,
                        iconColor: accent,
                        nameColor: accent,
                        onTap: () => _select(_query.trim()),
                      ),
                    ),
                  ],

                  if (isSearching) ...[
                    if (visibleSearchMatches.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          isTh
                              ? 'ไม่พบท่าที่ตรงกับ "${_query.trim()}" กดปุ่มด้านบนเพื่อสร้างใหม่ได้ทันที'
                              : 'No matches for "${_query.trim()}". Tap above to create it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: textMuted),
                        ),
                      )
                    else ...[
                      _SectionLabel(
                        isTh
                            ? 'ผลการค้นหา (${allSearchMatches.length})'
                            : 'MATCHES (${allSearchMatches.length})',
                      ),
                      ...visibleSearchMatches.map((n) {
                        final isAdded = _existingLower.contains(n.toLowerCase());
                        final cat = classifyExerciseCategory(n);
                        return _ExerciseItem(
                          name: n,
                          badgeText: isAdded
                              ? (isTh ? 'เพิ่มแล้ว ✓' : 'Added ✓')
                              : (cat != ExerciseCategory.other
                                  ? cat.label(isTh)
                                  : null),
                          isAdded: isAdded,
                          onTap: isAdded ? null : () => _select(n),
                          onLongPress: _all.contains(n)
                              ? () => _deleteExercise(n)
                              : null,
                        );
                      }),
                      if (hiddenSearchCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: TextButton(
                            onPressed: () =>
                                setState(() => _showAllSearchResults = true),
                            child: Text(
                              isTh
                                  ? 'ดูผลลัพธ์เพิ่มเติมอีก $hiddenSearchCount ท่า'
                                  : 'Show $hiddenSearchCount more results',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ] else ...[
                    if (browseItems.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          children: [
                            Icon(
                              Icons.fitness_center,
                              size: 32,
                              color: outlineColor,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isTh
                                  ? 'ยังไม่มีท่าในหมวดนี้'
                                  : 'No exercises in this category',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isTh
                                  ? 'พิมพ์ชื่อท่าด้านบนเพื่อค้นหาหรือเพิ่มใหม่'
                                  : 'Type above to search or create a new exercise',
                              style: TextStyle(fontSize: 12, color: textMuted),
                            ),
                          ],
                        ),
                      )
                    else
                      ...browseItems.map((n) {
                        final isAdded = _existingLower.contains(n.toLowerCase());
                        final cat = classifyExerciseCategory(n);
                        final showCatBadge = (_selectedTab == _kTabRecent ||
                                _selectedTab == _kTabMine) &&
                            cat != ExerciseCategory.other;
                        return _ExerciseItem(
                          name: n,
                          badgeText: isAdded
                              ? (isTh ? 'เพิ่มแล้ว ✓' : 'Added ✓')
                              : (showCatBadge ? cat.label(isTh) : null),
                          isAdded: isAdded,
                          onTap: isAdded ? null : () => _select(n),
                          onLongPress: _all.contains(n)
                              ? () => _deleteExercise(n)
                              : null,
                        );
                      }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseSelectorSheet extends StatefulWidget {
  final List<String> exercises;
  final String? selectedName;
  final bool isThai;

  const _ExerciseSelectorSheet({
    required this.exercises,
    required this.selectedName,
    required this.isThai,
  });

  @override
  State<_ExerciseSelectorSheet> createState() => _ExerciseSelectorSheetState();
}

class _ExerciseSelectorSheetState extends State<_ExerciseSelectorSheet> {
  final _controller = TextEditingController();
  String _query = '';
  ExerciseCategory? _selectedCategory;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<ExerciseCategory> get _availableCategories {
    final cats = widget.exercises.map(classifyExerciseCategory).toSet();
    return ExerciseCategory.values.where(cats.contains).toList();
  }

  List<String> get _filtered {
    final base = _selectedCategory == null
        ? widget.exercises
        : widget.exercises
            .where((e) => classifyExerciseCategory(e) == _selectedCategory)
            .toList();
    if (_query.trim().isEmpty) return base;
    return ExerciseSearchHelper.searchAndRank(query: _query, candidates: base);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final textMuted = theme.textTheme.bodySmall?.color ?? AppColors.textMuted;
    final outlineColor = theme.colorScheme.outline;
    final items = _filtered;
    final categories = _availableCategories;

    return SizedBox(
      height: screenHeight * 0.72,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: outlineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: widget.isThai
                      ? 'ค้นหาท่าออกกำลังกาย (${widget.exercises.length} ท่า)...'
                      : 'Search exercise (${widget.exercises.length})...',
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
                  fillColor: AppColors.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (categories.length > 1) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _CategoryChip(
                      label: widget.isThai ? 'ทั้งหมด' : 'All',
                      selected: _selectedCategory == null,
                      accent: accent,
                      onTap: () => setState(() => _selectedCategory = null),
                    ),
                    ...categories.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _CategoryChip(
                          label: c.label(widget.isThai),
                          selected: _selectedCategory == c,
                          accent: accent,
                          onTap: () => setState(() => _selectedCategory = c),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Divider(height: 1, color: outlineColor.withValues(alpha: 0.6)),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        widget.isThai ? 'ไม่พบท่าที่ค้นหา' : 'No exercises found',
                        style: TextStyle(fontSize: 13, color: textMuted),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, bottom + 16),
                      itemCount: items.length,
                      itemBuilder: (_, idx) {
                        final name = items[idx];
                        final isCurrent = name == widget.selectedName;
                        final cat = classifyExerciseCategory(name);
                        return _ExerciseItem(
                          name: name,
                          icon: isCurrent
                              ? Icons.check_circle_rounded
                              : Icons.fitness_center,
                          iconColor: isCurrent ? accent : null,
                          nameColor: isCurrent ? accent : null,
                          badgeText: cat != ExerciseCategory.other
                              ? cat.label(widget.isThai)
                              : null,
                          onTap: () => Navigator.of(context).pop(name),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent : AppColors.bg,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
          ),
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
    final textMuted =
        Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 6),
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
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final IconData icon;
  final Color? iconColor;
  final Color? nameColor;
  final String? badgeText;
  final bool isAdded;

  const _ExerciseItem({
    required this.name,
    required this.onTap,
    this.onLongPress,
    this.icon = Icons.fitness_center,
    this.iconColor,
    this.nameColor,
    this.badgeText,
    this.isAdded = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedIconColor = isAdded
        ? AppColors.textMuted.withValues(alpha: 0.45)
        : (iconColor ?? theme.textTheme.bodySmall?.color ?? AppColors.textMuted);
    final resolvedNameColor = isAdded
        ? AppColors.textMuted.withValues(alpha: 0.55)
        : (nameColor ?? theme.textTheme.bodyLarge?.color ?? AppColors.textPrimary);

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Row(
          children: [
            Icon(icon, size: 17, color: resolvedIconColor),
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
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isAdded
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isAdded
                        ? AppColors.primary.withValues(alpha: 0.3)
                        : AppColors.border,
                    width: 0.7,
                  ),
                ),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isAdded ? AppColors.primary : AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
