import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/presentation/schedule/controllers/appointment_calendar_controller.dart';

import 'critical_functions_test.dart' show TestBookings;

void main() {
  test('Time is selectable only before its start', () async {
    final repository = TestBookings();
    final start = DateTime(2026, 11, 30, 9);
    var now = start.subtract(const Duration(seconds: 1));
    final controller = AppointmentCalendarController(
      repository,
      'doctor',
      now: () => now,
    );
    addTearDown(() async {
      controller.dispose();
      await repository.updates.close();
    });
    repository.updates.add({});

    controller.selectTime(start);
    expect(controller.selectedTime, start);

    now = start;
    controller.refreshTime();
    controller.selectTime(start);
    expect(controller.selectedTime, isNull);

    now = start.add(const Duration(seconds: 1));
    controller.selectTime(start);
    expect(controller.selectedTime, isNull);
  });
}
