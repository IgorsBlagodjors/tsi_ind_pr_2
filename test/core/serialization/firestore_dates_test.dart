import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/core/serialization/firestore_dates.dart';

void main() {
  test('Firestore timestamps round-trip without losing microseconds', () {
    final date = DateTime.utc(2026, 11, 30, 10, 20, 30, 456, 789);
    final restored = readTimestamp(writeTimestamp(date));
    expect(restored, date);
    expect(restored.isUtc, isTrue);
  });

  test('Local DateTime is normalized to the same instant in UTC', () {
    final local = DateTime(2026, 11, 30, 23, 45);
    expect(readTimestamp(local), local.toUtc());
    expect(readTimestamp(local).isUtc, isTrue);
  });

  for (final invalid in <Object?>[
    null,
    '2026-11-30',
    123,
    true,
    <String, Object>{},
  ]) {
    test('Rejects unsupported timestamp value $invalid', () {
      expect(() => readTimestamp(invalid), throwsFormatException);
    });
  }

  test('Nullable conversions preserve null and convert non-null dates', () {
    expect(readNullableTimestamp(null), isNull);
    expect(writeNullableTimestamp(null), isNull);
    final date = DateTime.utc(2024, 2, 29);
    expect(readNullableTimestamp(Timestamp.fromDate(date)), date);
    expect(writeNullableTimestamp(date)!.toDate().toUtc(), date);
  });

  test(
    'Date-only format pads components and preserves the local calendar day',
    () {
      expect(dateOnly(DateTime(2024, 2, 9, 0, 15)), '2024-02-09');
      expect(dateOnly(DateTime(2024, 2, 29, 23, 59)), '2024-02-29');
      expect(dateOnly(DateTime(7, 1, 2)), '0007-01-02');
    },
  );
}
