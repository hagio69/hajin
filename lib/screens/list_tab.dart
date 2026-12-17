import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../widgets/schedule_tile.dart';

class ListTab extends StatefulWidget {
  const ListTab({super.key});

  @override
  State<ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<ListTab> {
  final _search = TextEditingController();
  final Set<ScheduleCategory> _filters = {};
  bool _hideDone = false;
  int _range = 30;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _dayLabel(DateTime d) {
    final today = dateOnly(DateTime.now());
    final diff = d.difference(today).inDays;
    final base = DateFormat('M월 d일 (E)', 'ko_KR').format(d);
    if (diff == 0) return '오늘 · $base';
    if (diff == 1) return '내일 · $base';
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ScheduleStore>();
    final theme = Theme.of(context);
    final query = _search.text.trim();

    final slivers = <Widget>[];
    if (query.isNotEmpty) {
      final results = store
          .search(query)
          .where((s) => _filters.isEmpty || _filters.contains(s.category))
          .toList();
      slivers.add(_header('검색 결과 ${results.length}건'));
      if (results.isEmpty) {
        slivers.add(const SliverToBoxAdapter(
          child: EmptyState(icon: Icons.search_off_rounded, message: '검색 결과가 없어요.'),
        ));
      } else {
        slivers.add(_list(results.map((s) => Occurrence(s, dateOnly(s.start))).toList()));
      }
    } else {
      final groups = store.upcoming(
        from: DateTime.now(),
        days: _range,
        categories: _filters,
        includeDone: !_hideDone,
      );
      if (groups.isEmpty) {
        slivers.add(SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.inbox_rounded,
            message: '앞으로 $_range일 동안 예정된 일정이 없어요.',
          ),
        ));
      }
      for (final entry in groups.entries) {
        slivers.add(_header(_dayLabel(entry.key)));
        slivers.add(_list(entry.value));
      }
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 100)));
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
            child: Row(
              children: [
                Text('다가오는 일정', style: theme.appBarTheme.titleTextStyle),
                const Spacer(),
                PopupMenuButton<int>(
                  tooltip: '기간',
                  initialValue: _range,
                  onSelected: (v) => setState(() => _range = v),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 7, child: Text('1주')),
                    PopupMenuItem(value: 30, child: Text('30일')),
                    PopupMenuItem(value: 90, child: Text('90일')),
                    PopupMenuItem(value: 365, child: Text('1년')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        Text(_range == 365 ? '1년' : (_range == 7 ? '1주' : '$_range일'),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const Icon(Icons.expand_more_rounded),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _hideDone ? '완료 일정 보기' : '완료 일정 숨기기',
                  onPressed: () => setState(() => _hideDone = !_hideDone),
                  icon: Icon(_hideDone ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '제목·메모 검색',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in ScheduleCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(c.icon, size: 16, color: c.color),
                      label: Text(c.label),
                      selected: _filters.contains(c),
                      selectedColor: c.color.withValues(alpha: 0.18),
                      showCheckmark: false,
                      onSelected: (v) => setState(() => v ? _filters.add(c) : _filters.remove(c)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        ...slivers,
      ],
    );
  }

  Widget _header(String text) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ),
      );

  Widget _list(List<Occurrence> items) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => ScheduleTile(occurrence: items[i]),
        ),
      );
}
