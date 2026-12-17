import 'package:flutter_test/flutter_test.dart';
import 'package:schedule_hj/models/schedule.dart';

void main() {
  Schedule make(RepeatRule r) => Schedule(
        id: 'a',
        notificationId: 1,
        title: '테스트',
        start: DateTime(2026, 12, 17, 9),
        repeat: r,
      );

  test('반복 규칙별 발생일', () {
    expect(make(RepeatRule.none).occursOn(DateTime(2026, 12, 17)), isTrue);
    expect(make(RepeatRule.none).occursOn(DateTime(2026, 12, 18)), isFalse);
    expect(make(RepeatRule.daily).occursOn(DateTime(2026, 12, 30)), isTrue);
    expect(make(RepeatRule.weekly).occursOn(DateTime(2026, 12, 24)), isTrue);
    expect(make(RepeatRule.weekly).occursOn(DateTime(2026, 12, 25)), isFalse);
    expect(make(RepeatRule.monthly).occursOn(DateTime(2027, 1, 17)), isTrue);
    expect(make(RepeatRule.daily).occursOn(DateTime(2026, 12, 16)), isFalse);
  });

  test('JSON 저장/복원', () {
    final s = make(RepeatRule.weekly)
      ..reminderMinutes = 10
      ..photoPaths.add('/x.jpg');
    s.toggleDoneOn(DateTime(2026, 12, 24));
    final r = Schedule.fromJson(s.toJson());
    expect(r.repeat, RepeatRule.weekly);
    expect(r.reminderMinutes, 10);
    expect(r.photoPaths, ['/x.jpg']);
    expect(r.isDoneOn(DateTime(2026, 12, 24)), isTrue);
    expect(r.isDoneOn(DateTime(2026, 12, 31)), isFalse);
  });
}
