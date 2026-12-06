import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/enums/app_enums.dart';
import 'package:tsi_ind_pr_2/domain/services/weekly_availability.dart';

void main() {
  const availability = WeeklyAvailability('doctor');

  test('Sunday has no appointments', () {
    expect(
      availability.slotsFor(DateTime(2026, 11, 29), now: DateTime(2026)),
      isEmpty,
    );
  });

  for (var day = 23; day <= 28; day++) {
    test('Weekday ${day - 22} has 15 half-hour slots from 09:00 to 16:00', () {
      final slots = availability.slotsFor(
        DateTime(2026, 11, day, 23),
        now: DateTime(2026),
      );
      expect(
        slots.map((slot) => slot.start),
        List.generate(15, (i) => DateTime(2026, 11, day, 9, i * 30)),
      );
      expect(
        slots.every((slot) => slot.status == SlotStatus.available),
        isTrue,
      );
    });
  }

  test('A slot is elapsed at its exact start time', () {
    final slots = availability.slotsFor(
      DateTime(2026, 11, 30),
      now: DateTime(2026, 11, 30, 9, 30),
    );
    expect(
      slots.take(2).map((slot) => slot.status),
      everyElement(SlotStatus.elapsed),
    );
    expect(
      slots.skip(2).map((slot) => slot.status),
      everyElement(SlotStatus.available),
    );
  });

  test('All slots on a past day are elapsed', () {
    final slots = availability.slotsFor(
      DateTime(2026, 11, 30),
      now: DateTime(2026, 12, 1),
    );
    expect(slots.map((slot) => slot.status), everyElement(SlotStatus.elapsed));
  });
}
