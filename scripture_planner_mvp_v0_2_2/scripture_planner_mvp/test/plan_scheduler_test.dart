import 'package:flutter_test/flutter_test.dart';
import 'package:scripture_planner/src/models/scripture_reference.dart';
import 'package:scripture_planner/src/services/plan_scheduler.dart';

void main() {
  test('schedules only selected weekdays through an end date', () {
    final scheduler = PlanScheduler();
    final assignments = scheduler.generate(
      references: const <ScriptureReference>[
        ScriptureReference(book: 'Matthew', startChapter: 5),
        ScriptureReference(book: 'Matthew', startChapter: 15),
        ScriptureReference(book: 'Matthew', startChapter: 18),
      ],
      startDate: DateTime(2026, 7, 27), // Monday
      endDate: DateTime(2026, 7, 31), // Friday
      readingWeekdays: <int>{
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      },
    );

    expect(assignments.map((item) => item.date.weekday), <int>[
      DateTime.monday,
      DateTime.wednesday,
      DateTime.friday,
    ]);
    expect(assignments.expand((item) => item.references), hasLength(3));
  });

  test('expands chapter ranges before balancing', () {
    final scheduler = PlanScheduler();
    final assignments = scheduler.generate(
      references: const <ScriptureReference>[
        ScriptureReference(book: 'John', startChapter: 1, endChapter: 3),
      ],
      startDate: DateTime(2026, 7, 27),
      endDate: DateTime(2026, 7, 29),
      readingWeekdays: <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
      },
    );

    expect(assignments, hasLength(3));
    expect(assignments[0].references.single.display, 'John 1');
    expect(assignments[2].references.single.display, 'John 3');
  });

  test('spreads a short plan across the full date range', () {
    final scheduler = PlanScheduler();
    final assignments = scheduler.generate(
      references: const <ScriptureReference>[
        ScriptureReference(book: 'Matthew', startChapter: 5),
        ScriptureReference(book: 'Matthew', startChapter: 15),
        ScriptureReference(book: 'Matthew', startChapter: 18),
      ],
      startDate: DateTime(2026, 8, 1),
      endDate: DateTime(2026, 8, 31),
      readingWeekdays: <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
        DateTime.sunday,
      },
    );

    expect(assignments.first.date, DateTime(2026, 8, 1));
    expect(assignments.last.date, DateTime(2026, 8, 31));
  });
}
