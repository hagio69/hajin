import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/schedule.dart';
import '../services/notification_service.dart';
import '../services/photo_service.dart';
import '../state/schedule_store.dart';
import '../state/settings_store.dart';
import 'photo_viewer.dart';

/// 일정 추가 / 수정 화면
class EditScreen extends StatefulWidget {
  const EditScreen({super.key, this.scheduleId, this.initialDay});

  final String? scheduleId;
  final DateTime? initialDay;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _photos = PhotoService();
  final _title = TextEditingController();
  final _memo = TextEditingController();

  late Schedule _draft;
  late bool _isNew;
  bool _hasEnd = false;
  final List<String> _addedPhotos = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<ScheduleStore>();
    final existing = widget.scheduleId == null ? null : store.byId(widget.scheduleId!);
    _isNew = existing == null;
    if (existing != null) {
      _draft = existing.copy();
    } else {
      final ids = store.newIds();
      final day = widget.initialDay ?? DateTime.now();
      final now = DateTime.now();
      // 다음 정시로 기본 시작 시각 설정
      final start = DateTime(day.year, day.month, day.day, now.hour + 1);
      _draft = Schedule(
        id: ids.id,
        notificationId: ids.notificationId,
        title: '',
        start: start,
        end: start.add(const Duration(hours: 1)),
        reminderMinutes: context.read<SettingsStore>().defaultReminder,
      );
    }
    _hasEnd = _draft.end != null;
    _title.text = _draft.title;
    _memo.text = _draft.memo;
  }

  @override
  void dispose() {
    _title.dispose();
    _memo.dispose();
    super.dispose();
  }

  // ───────────── 날짜 / 시간 선택 ─────────────

  Future<void> _pickDate({required bool isEnd}) async {
    final current = isEnd ? (_draft.end ?? _draft.start) : _draft.start;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      final v = DateTime(picked.year, picked.month, picked.day, current.hour, current.minute);
      if (isEnd) {
        _draft.end = v;
      } else {
        final dur = _draft.end?.difference(_draft.start);
        _draft.start = v;
        if (dur != null) _draft.end = v.add(dur);
      }
    });
  }

  Future<void> _pickTime({required bool isEnd}) async {
    final current = isEnd ? (_draft.end ?? _draft.start) : _draft.start;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;
    setState(() {
      final v = DateTime(current.year, current.month, current.day, picked.hour, picked.minute);
      if (isEnd) {
        _draft.end = v;
      } else {
        final dur = _draft.end?.difference(_draft.start);
        _draft.start = v;
        if (dur != null) _draft.end = v.add(dur);
      }
    });
  }

  // ───────────── 사진 ─────────────

  Future<void> _addPhoto(bool camera) async {
    try {
      final path = camera ? await _photos.takePhoto() : await _photos.pickFromGallery();
      if (path == null) return;
      setState(() {
        _draft.photoPaths.add(path);
        _addedPhotos.add(path);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(camera ? '카메라를 열 수 없습니다.' : '사진을 불러올 수 없습니다.')),
      );
    }
  }

  void _removePhoto(String path) {
    setState(() => _draft.photoPaths.remove(path));
    if (_addedPhotos.remove(path)) _photos.deletePhotos([path]);
  }

  // ───────────── 저장 ─────────────

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('제목을 입력해 주세요.')),
      );
      return;
    }
    if (_hasEnd && _draft.end != null) {
      final endBefore = _draft.allDay
          ? dateOnly(_draft.end!).isBefore(dateOnly(_draft.start))
          : _draft.end!.isBefore(_draft.start);
      if (endBefore) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('종료 시각이 시작 시각보다 빠릅니다.')),
        );
        return;
      }
    }
    setState(() => _saving = true);
    _draft
      ..title = title
      ..memo = _memo.text.trim()
      ..end = _hasEnd ? _draft.end : null;
    if (_draft.allDay) {
      _draft.start = dateOnly(_draft.start);
      if (_draft.end != null) _draft.end = dateOnly(_draft.end!);
    }
    _addedPhotos.clear();
    final store = context.read<ScheduleStore>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await store.upsert(_draft);

    // 알림 권한이 꺼져 있으면 안내
    if (_draft.reminderMinutes != null) {
      final enabled = await NotificationService.instance.areNotificationsEnabled();
      if (!enabled) {
        messenger.showSnackBar(
          const SnackBar(content: Text('알림 권한이 꺼져 있어 알림이 표시되지 않습니다. 설정 탭에서 켜 주세요.')),
        );
      }
    }
    nav.pop(true);
  }

  Future<bool> _confirmDiscard() async {
    final changed = _title.text.trim().isNotEmpty || _addedPhotos.isNotEmpty;
    if (!changed) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('작성을 취소할까요?'),
        content: const Text('입력한 내용이 저장되지 않습니다.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('계속 작성')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('나가기')),
        ],
      ),
    );
    return ok ?? false;
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reminderOptions = _draft.allDay ? ReminderOption.allDay : ReminderOption.timed;
    if (!reminderOptions.any((o) => o.minutes == _draft.reminderMinutes)) {
      _draft.reminderMinutes = reminderOptions[1].minutes;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmDiscard()) {
          await _photos.deletePhotos(_addedPhotos);
          nav.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? '새 일정' : '일정 수정'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('저장'),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            TextField(
              controller: _title,
              autofocus: _isNew,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(hintText: '일정 제목'),
            ),
            const SizedBox(height: 16),
            _section('분류'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ScheduleCategory.values)
                  ChoiceChip(
                    avatar: Icon(c.icon, size: 16, color: _draft.category == c ? Colors.white : c.color),
                    label: Text(c.label),
                    selected: _draft.category == c,
                    selectedColor: c.color,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      color: _draft.category == c ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _draft.category = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _section('날짜와 시간'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('종일'),
                    secondary: const Icon(Icons.wb_sunny_rounded),
                    value: _draft.allDay,
                    onChanged: (v) => setState(() => _draft.allDay = v),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _dateTimeRow('시작', _draft.start, isEnd: false),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile(
                    title: const Text('종료 시각 설정'),
                    secondary: const Icon(Icons.flag_rounded),
                    value: _hasEnd,
                    onChanged: (v) => setState(() {
                      _hasEnd = v;
                      if (v && _draft.end == null) {
                        _draft.end = _draft.start.add(const Duration(hours: 1));
                      }
                    }),
                  ),
                  if (_hasEnd && _draft.end != null) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _dateTimeRow('종료', _draft.end!, isEnd: true),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _section('반복 · 알림'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.repeat_rounded),
                    title: const Text('반복'),
                    trailing: DropdownButton<RepeatRule>(
                      value: _draft.repeat,
                      underline: const SizedBox(),
                      items: [
                        for (final r in RepeatRule.values)
                          DropdownMenuItem(value: r, child: Text(r.label)),
                      ],
                      onChanged: (v) => setState(() => _draft.repeat = v ?? RepeatRule.none),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.notifications_rounded),
                    title: const Text('알림'),
                    trailing: DropdownButton<int?>(
                      value: _draft.reminderMinutes,
                      underline: const SizedBox(),
                      items: [
                        for (final o in reminderOptions)
                          DropdownMenuItem<int?>(value: o.minutes, child: Text(o.label)),
                      ],
                      onChanged: (v) => setState(() => _draft.reminderMinutes = v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _section('메모'),
            TextField(
              controller: _memo,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(hintText: '장소, 준비물 등 메모'),
            ),
            const SizedBox(height: 16),
            _section('사진'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addPhoto(true),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('카메라'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _addPhoto(false),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('갤러리'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  ),
                ),
              ],
            ),
            if (_draft.photoPaths.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _draft.photoPaths.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final p = _draft.photoPaths[i];
                    return Stack(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => PhotoViewer(paths: _draft.photoPaths, initialIndex: i),
                          )),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(p),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              cacheWidth: 288,
                              errorBuilder: (_, _, _) => Container(
                                width: 96,
                                height: 96,
                                color: scheme.surfaceContainerHighest,
                                child: const Icon(Icons.broken_image_rounded),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removePhoto(p),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _section(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );

  Widget _dateTimeRow(String label, DateTime value, {required bool isEnd}) {
    return ListTile(
      leading: Icon(isEnd ? Icons.event_busy_rounded : Icons.event_rounded),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => _pickDate(isEnd: isEnd),
            child: Text(DateFormat('yyyy. M. d (E)', 'ko_KR').format(value)),
          ),
          if (!_draft.allDay)
            TextButton(
              onPressed: () => _pickTime(isEnd: isEnd),
              child: Text(DateFormat('a h:mm', 'ko_KR').format(value)),
            ),
        ],
      ),
    );
  }
}
