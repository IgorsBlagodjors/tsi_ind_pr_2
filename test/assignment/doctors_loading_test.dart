import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/enums/app_enums.dart';
import 'package:tsi_ind_pr_2/presentation/doctors/bloc/doctor_state.dart';
import 'package:tsi_ind_pr_2/presentation/doctors/bloc/doctors_cubit.dart';

import '../presentation/doctors/doctors_cubit_test.dart' show StreamingDoctors;

void main() {
  late StreamingDoctors repository;
  late DoctorsCubit cubit;
  setUp(() {
    repository = StreamingDoctors();
    cubit = DoctorsCubit(repository);
  });
  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await repository.updates.close();
  });

  test('F3-01 loads the complete list', () {
    cubit.load();
    expect(cubit.state, isA<Loading>());
    repository.updates.add(repository.doctors);
    expect((cubit.state as Loaded).doctors, repository.doctors);
    expect(repository.calls, 1);
  });

  test('F3-02 handles an empty list', () {
    cubit.load();
    repository.updates.add([]);
    expect(cubit.state, isA<EmptyState>());
  });

  test('F3-03 loads one doctor', () {
    cubit.load();
    repository.updates.add([repository.doctors.first]);
    expect((cubit.state as Loaded).doctors, [repository.doctors.first]);
  });

  test('F3-04 requests the selected specialty', () {
    cubit.load(type: DoctorType.cardiology);
    final selected = repository.doctors
        .where((doctor) => doctor.type == DoctorType.cardiology)
        .toList();
    repository.updates.add(selected);
    expect(repository.requestedType, DoctorType.cardiology);
    expect((cubit.state as Loaded).doctors, selected);
  });

  test('F3-05 reports stream failures', () {
    cubit.load();
    repository.updates.addError(StateError('offline'));
    expect(cubit.state, const ErrorState('Loading Error'));
  });

  test('F3-06 ignores duplicate load requests', () {
    cubit.load();
    cubit.load();
    expect(repository.calls, 1);
    repository.updates.add(repository.doctors);
    expect((cubit.state as Loaded).doctors, repository.doctors);
  });

  test('F3-07 receives updates after an error', () {
    cubit.load();
    repository.updates.addError(StateError('offline'));
    expect(cubit.state, isA<ErrorState>());
    repository.updates.add(repository.doctors);
    expect((cubit.state as Loaded).doctors, repository.doctors);
  });

  test('F3-08 ignores loading after close', () async {
    await cubit.close();
    cubit.load();
    expect(repository.calls, 0);
    expect(repository.updates.hasListener, isFalse);
  });
}
