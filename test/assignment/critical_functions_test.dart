import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/enums/app_enums.dart';
import 'package:tsi_ind_pr_2/domain/filters/doctor_filters.dart';
import 'package:tsi_ind_pr_2/domain/models/doctors/doctor.dart';
import 'package:tsi_ind_pr_2/domain/repositories/appointments_repository.dart';
import 'package:tsi_ind_pr_2/presentation/schedule/controllers/appointment_calendar_controller.dart';

class TestBookings implements AppointmentsRepository {
  final updates = StreamController<Set<DateTime>>.broadcast(sync: true);

  @override
  Stream<Set<DateTime>> watchBookedTimes(String doctorId) => updates.stream;

  // Other repository operations are not used by the calendar controller.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('F1 DoctorFilters.matches', () {
    final cases = <(String, int?, double?, Gender, DoctorType, bool)>[
      ('F1-01', 7, 4.5, Gender.female, DoctorType.cardiology, true),
      ('F1-02', 6, 4.5, Gender.female, DoctorType.cardiology, true),
      ('F1-03', 9, 4.5, Gender.female, DoctorType.cardiology, true),
      ('F1-04', 5, 4.5, Gender.female, DoctorType.cardiology, false),
      ('F1-05', 10, 4.5, Gender.female, DoctorType.cardiology, false),
      ('F1-06', 7, 4.0, Gender.female, DoctorType.cardiology, true),
      ('F1-07', 7, 3.9, Gender.female, DoctorType.cardiology, false),
      ('F1-08', 7, null, Gender.female, DoctorType.cardiology, false),
      ('F1-09', null, 4.5, Gender.female, DoctorType.cardiology, false),
      ('F1-10', -1, 4.5, Gender.female, DoctorType.cardiology, false),
      ('F1-11', 7, 4.5, Gender.male, DoctorType.cardiology, false),
      ('F1-12', 7, 4.5, Gender.female, DoctorType.gynecology, false),
    ];
    for (final (id, years, rating, gender, type, expected) in cases) {
      test(id, () {
        final filters = DoctorFilters(
          types: {DoctorType.cardiology},
          gender: Gender.female,
          minimumRating: 4,
          experience: AgeSelector.seccont,
        );
        final doctor = Doctor(
          id: 'doctor',
          name: 'Test',
          specialization: '',
          image: '',
          type: type,
          gender: gender,
          yearsOfExperience: years,
          rating: rating,
        );
        expect(filters.matches(doctor), expected);
      });
    }
  });

  group('F2 AppointmentCalendarController.selectTime', () {
    late TestBookings repository;
    late AppointmentCalendarController controller;
    late DateTime now;
    setUp(() {
      repository = TestBookings();
      now = DateTime(2026, 11, 30, 8);
      controller = AppointmentCalendarController(
        repository,
        'doctor',
        now: () => now,
      );
    });
    tearDown(() async {
      controller.dispose();
      await repository.updates.close();
    });
    final times = <(String, DateTime, bool)>[
      ('F2-01', DateTime(2026, 11, 30, 10), true),
      ('F2-02', DateTime(2026, 11, 30, 9), true),
      ('F2-03', DateTime(2026, 11, 30, 16), true),
      ('F2-04', DateTime(2026, 11, 30, 8, 30), false),
      ('F2-05', DateTime(2026, 11, 30, 16, 30), false),
      ('F2-06', DateTime(2026, 11, 30, 9, 15), false),
      ('F2-08', DateTime(2026, 11, 28, 10), false),
      ('F2-09', DateTime(2026, 12, 6, 10), false),
    ];
    for (final (id, time, accepted) in times) {
      test(id, () {
        repository.updates.add({});
        controller.selectTime(time);
        expect(controller.selectedTime, accepted ? time : null);
      });
    }
    test('F2-07', () {
      repository.updates.add({});
      now = DateTime(2026, 11, 30, 9);
      controller.selectTime(now);
      expect(controller.selectedTime, isNull);
    });
    test('F2-10', () {
      final time = DateTime(2026, 11, 30, 10);
      repository.updates.add({time});
      controller.selectTime(time);
      expect(controller.selectedTime, isNull);
    });
    test('F2-11', () {
      controller.selectTime(DateTime(2026, 11, 30, 10));
      expect(controller.loading, isTrue);
      expect(controller.selectedTime, isNull);
    });
    test('F2-12', () {
      repository.updates.addError(StateError('offline'));
      controller.selectTime(DateTime(2026, 11, 30, 10));
      expect(controller.failed, isTrue);
      expect(controller.selectedTime, isNull);
    });
    test('F2-13', () {
      repository.updates.add({});
      controller.selectTime(DateTime(2026, 11, 30, 10));
      expect(controller.selectedTime, isNotNull);
      controller.selectTime(null);
      expect(controller.selectedTime, isNull);
    });
  });
}
