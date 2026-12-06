import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/enums/app_enums.dart';
import 'package:tsi_ind_pr_2/domain/filters/doctor_filters.dart';
import 'package:tsi_ind_pr_2/domain/models/doctors/doctor.dart';
import 'package:tsi_ind_pr_2/presentation/doctors/bloc/doctor_state.dart';
import 'package:tsi_ind_pr_2/presentation/doctors/bloc/doctors_cubit.dart';

import '../../helpers/doctor_profiles.dart';

class StreamingDoctors extends TestDoctorsRepository {
  final updates = StreamController<List<Doctor>>.broadcast(sync: true);
  int calls = 0;
  DoctorType? requestedType;

  @override
  Stream<List<Doctor>> watchDoctors() {
    calls++;
    return updates.stream;
  }

  @override
  Stream<List<Doctor>> watchDoctorsByType(DoctorType type) {
    requestedType = type;
    return watchDoctors();
  }
}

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

  test(
    'Loading follows live results, empty results and recovery after an error',
    () {
      expect(cubit.state, isA<Loading>());
      cubit.load();
      repository.updates.add(repository.doctors);
      expect((cubit.state as Loaded).doctors, repository.doctors);
      repository.updates.add([]);
      expect(cubit.state, isA<EmptyState>());
      repository.updates.addError(StateError('offline'));
      expect(cubit.state, const ErrorState('Loading Error'));
      repository.updates.add(repository.doctors);
      expect(cubit.state, isA<Loaded>());
    },
  );

  test(
    'Specialty loading uses the requested type and ignores duplicate loads',
    () {
      cubit.load(type: DoctorType.cardiology);
      cubit.load();
      expect(repository.requestedType, DoctorType.cardiology);
      expect(repository.calls, 1);
    },
  );

  test('Closing cancels the subscription and prevents new loads', () async {
    cubit.load();
    expect(repository.updates.hasListener, isTrue);
    await cubit.close();
    expect(repository.updates.hasListener, isFalse);
    cubit.load();
    expect(repository.calls, 1);
  });

  List<Doctor> filter({
    Set<DoctorType>? types,
    String search = '',
    SortOrder order = SortOrder.ascending,
    DoctorFilters? filters,
  }) => cubit.filterAndSortDoctors(
    doctors: repository.doctors,
    selectedTypes: types ?? DoctorType.values.toSet(),
    sortOrder: order,
    search: search,
    filters: filters,
  );

  test(
    'Sorting supports both directions without mutating repository results',
    () {
      final reversed = repository.doctors.reversed.toList();
      repository.doctors
        ..clear()
        ..addAll(reversed);
      final original = List<Doctor>.of(repository.doctors);
      expect(filter().map((d) => d.name), ['Alice', 'Bob', 'Clara']);
      expect(repository.doctors, original);
      expect(filter(order: SortOrder.descending).map((d) => d.name), [
        'Clara',
        'Bob',
        'Alice',
      ]);
      expect(repository.doctors, original);
    },
  );

  test('Search matches doctor names and specializations', () {
    expect(filter(search: 'ali').map((d) => d.id), ['a']);
    expect(filter(search: 'heart').map((d) => d.id), ['a']);
    expect(filter(search: 'missing'), isEmpty);
  });

  test('Type, search and advanced filters must all match', () {
    expect(
      filter(
        types: {DoctorType.cardiology},
        filters: DoctorFilters(minimumRating: 5),
      ).map((d) => d.id),
      ['c'],
    );
    expect(filter(types: {DoctorType.gynecology}, search: 'alice'), isEmpty);
    expect(filter(types: {}), isEmpty);
  });
}
