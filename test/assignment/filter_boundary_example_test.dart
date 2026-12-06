import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/enums/app_enums.dart';
import 'package:tsi_ind_pr_2/domain/filters/doctor_filters.dart';
import 'package:tsi_ind_pr_2/domain/models/doctors/doctor.dart';

void main() {
  test('Experience filter includes 6 and 9 but excludes 5 and 10', () {
    final filters = DoctorFilters(
      types: {DoctorType.cardiology},
      gender: Gender.female,
      minimumRating: 4,
      experience: AgeSelector.seccont,
    );
    for (final (years, expected) in [
      (5, false),
      (6, true),
      (9, true),
      (10, false),
    ]) {
      final doctor = Doctor(
        id: 'doctor',
        name: 'Test',
        specialization: '',
        image: '',
        type: DoctorType.cardiology,
        gender: Gender.female,
        rating: 4.5,
        yearsOfExperience: years,
      );
      expect(filters.matches(doctor), expected, reason: 'years = $years');
    }
  });
}
