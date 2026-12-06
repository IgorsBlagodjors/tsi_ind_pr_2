import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/data/repositories/firebase_reviews_repository.dart';
import 'package:tsi_ind_pr_2/domain/repositories/reviews_repository.dart';

void main() {
  group('R FirebaseReviewsRepository.add', () {
    late FakeFirebaseFirestore db;
    late FirebaseReviewsRepository repository;
    setUp(() async {
      db = FakeFirebaseFirestore();
      repository = FirebaseReviewsRepository(firestore: db);
      await db.collection('appointments').doc('visit').set({
        'userId': 'user',
        'doctorId': 'doctor',
        'status': 'completed',
      });
    });
    Future<void> submit({
      int rating = 4,
      String text = ' Helpful visit ',
      String user = 'user',
      String doctor = 'doctor',
    }) => repository.add(
      appointmentId: 'visit',
      userId: user,
      doctorId: doctor,
      rating: rating,
      text: text,
    );
    Future<void> reject(Future<void> action) async {
      await expectLater(action, throwsA(isA<ReviewFailure>()));
      expect((await db.collection('reviews').get()).docs, isEmpty);
    }

    for (final (id, rating, text) in [
      ('R-01', 4, ' Helpful visit '),
      ('R-02', 1, 'Helpful visit'),
      ('R-03', 5, 'Helpful visit'),
      ('R-06', 4, 'a'),
      ('R-07', 4, 'a' * 2000),
    ]) {
      test(id, () async {
        await submit(rating: rating, text: text);
        final review = await repository.getForAppointment('visit');
        expect(review, isNotNull);
        expect(review!.rating, rating);
        expect(review.text, text.trim());
        expect((await db.collection('reviews').get()).docs, hasLength(1));
      });
    }
    test('R-04', () => reject(submit(rating: 0)));
    test('R-05', () => reject(submit(rating: 6)));
    test('R-08', () => reject(submit(text: 'a' * 2001)));
    test('R-09', () => reject(submit(text: '   ')));
    test('R-10', () => reject(submit(user: '')));
    test('R-11', () => reject(submit(user: 'other')));
    test('R-12', () => reject(submit(doctor: 'other')));
    test('R-13', () async {
      await db.collection('appointments').doc('visit').delete();
      await reject(submit());
    });
    test('R-14', () async {
      await db.collection('appointments').doc('visit').update({
        'status': 'upcoming',
      });
      await reject(submit());
    });
    test('R-15', () async {
      await db.collection('appointments').doc('visit').update({
        'status': 'cancelled',
      });
      await reject(submit());
    });
    test('R-16', () async {
      await submit();
      await expectLater(submit(rating: 1), throwsA(isA<ReviewFailure>()));
      final saved = await repository.getForAppointment('visit');
      expect(saved!.rating, 4);
      expect((await db.collection('reviews').get()).docs, hasLength(1));
    });
  });
}
