import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/domain/models/users/app_user.dart';
import 'package:tsi_ind_pr_2/domain/repositories/profile_repository.dart';
import 'package:tsi_ind_pr_2/presentation/profile/bloc/profile_cubit.dart';
import 'package:tsi_ind_pr_2/presentation/profile/bloc/profile_state.dart';

import '../../helpers/profile_auth.dart';

class MemoryProfiles implements ProfileRepository {
  @override
  AppUser? pendingRegistration;
  final streams = <String, StreamController<AppUser?>>{};
  final ensured = <String>[];
  final favorites = <(String, String, bool)>[];
  Completer<void>? pending;
  Object? ensureError;

  StreamController<AppUser?> updates(String uid) => streams.putIfAbsent(
    uid,
    () => StreamController<AppUser?>.broadcast(sync: true),
  );

  @override
  Future<void> ensureProfile(AppUser fallback) async {
    ensured.add(fallback.id);
    if (ensureError != null) throw ensureError!;
    if (pending != null) await pending!.future;
  }

  @override
  Stream<AppUser?> watch(String uid) => updates(uid).stream;

  @override
  Future<void> toggleFavoriteDoctor(
    String userId,
    String doctorId,
    bool isFavorite,
  ) async {
    favorites.add((userId, doctorId, isFavorite));
  }

  @override
  Future<void> saveDetails({
    required String uid,
    required String fullName,
    required String phoneNumber,
    required DateTime dateOfBirth,
  }) async => throw UnimplementedError();

  @override
  Future<void> setFavoriteDoctor({
    required String uid,
    required String doctorId,
    required bool removeIfIsFav,
  }) async => throw UnimplementedError();

  Future<void> close() async {
    for (final controller in streams.values) {
      await controller.close();
    }
  }
}

void main() {
  const alice = AppUser(
    id: 'alice',
    fullName: 'Alice',
    email: 'a@example.com',
    favoriteDoctorIds: {'doctor-a'},
  );
  const bob = AppUser(id: 'bob', fullName: 'Bob', email: 'b@example.com');
  late ProfileAuth auth;
  late MemoryProfiles profiles;
  late ProfileCubit cubit;

  // Flush async repository work without wall-clock delays.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() {
    auth = ProfileAuth(null);
    profiles = MemoryProfiles();
    cubit = ProfileCubit(auth, profiles);
  });
  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await auth.changes.close();
    await profiles.close();
  });

  Future<void> loadAlice() async {
    auth.currentUser = alice;
    cubit.start();
    await flush();
    profiles.updates(alice.id).add(alice);
  }

  test('Signed-out start does not request a profile', () async {
    expect(cubit.state, isA<ProfileLoading>());
    cubit.start();
    await flush();
    expect(cubit.state, isA<ProfileSignedOut>());
    expect(profiles.ensured, isEmpty);
  });

  test('Start is idempotent and profile updates remain live', () async {
    await loadAlice();
    cubit.start();
    auth.setUser(alice);
    await flush();
    expect(profiles.ensured, ['alice']);
    expect((cubit.state as ProfileLoaded).user, same(alice));
    const updated = AppUser(
      id: 'alice',
      fullName: 'Updated',
      email: 'a@example.com',
    );
    profiles.updates('alice').add(updated);
    expect((cubit.state as ProfileLoaded).user.fullName, 'Updated');
  });

  test(
    'Missing profiles and stream errors can recover on the next update',
    () async {
      await loadAlice();
      profiles.updates('alice').add(null);
      expect(cubit.state, isA<ProfileError>());
      profiles
          .updates('alice')
          .addError(
            FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            ),
          );
      expect((cubit.state as ProfileError).message, contains('access denied'));
      profiles.updates('alice').add(alice);
      expect(cubit.state, isA<ProfileLoaded>());
    },
  );

  test('Retry recovers after profile creation fails', () async {
    auth.currentUser = alice;
    profiles.ensureError = StateError('offline');
    cubit.start();
    await flush();
    expect(cubit.state, isA<ProfileError>());
    profiles.ensureError = null;
    await cubit.retry();
    profiles.updates('alice').add(alice);
    expect(cubit.state, isA<ProfileLoaded>());
    expect(profiles.ensured, ['alice', 'alice']);
  });

  test('Switching accounts detaches the previous profile', () async {
    await loadAlice();
    auth.setUser(bob);
    await flush();
    expect(profiles.updates('alice').hasListener, isFalse);
    profiles.updates('bob').add(bob);
    profiles.updates('alice').add(alice);
    expect((cubit.state as ProfileLoaded).user.id, 'bob');
  });

  test(
    'Late profile initialization cannot restore a signed-out account',
    () async {
      auth.currentUser = alice;
      profiles.pending = Completer<void>();
      cubit.start();
      await flush();
      auth.setUser(null);
      profiles.pending!.complete();
      await flush();
      expect(cubit.state, isA<ProfileSignedOut>());
      expect(profiles.updates('alice').hasListener, isFalse);
    },
  );

  test('Favorites use the loaded user and existing membership', () async {
    await cubit.toggleFavoriteDoctor('doctor-a');
    expect(profiles.favorites, isEmpty);
    await loadAlice();
    await cubit.toggleFavoriteDoctor('doctor-a');
    await cubit.toggleFavoriteDoctor('doctor-b');
    expect(profiles.favorites, [
      ('alice', 'doctor-a', true),
      ('alice', 'doctor-b', false),
    ]);
  });

  test(
    'Sign-out clears pending registration and profile subscription',
    () async {
      await loadAlice();
      profiles.pendingRegistration = alice;
      await cubit.signOut();
      expect(auth.currentUser, isNull);
      expect(profiles.pendingRegistration, isNull);
      expect(cubit.state, isA<ProfileSignedOut>());
      expect(profiles.updates('alice').hasListener, isFalse);
    },
  );

  test('Authentication stream failure detaches the profile', () async {
    await loadAlice();
    auth.changes.addError(StateError('session failed'));
    await flush();
    expect(cubit.state, isA<ProfileError>());
    expect(profiles.updates('alice').hasListener, isFalse);
  });

  test(
    'Close cancels subscriptions and ignores pending initialization',
    () async {
      auth.currentUser = alice;
      profiles.pending = Completer<void>();
      cubit.start();
      await flush();
      await cubit.close();
      profiles.pending!.complete();
      await flush();
      expect(auth.changes.hasListener, isFalse);
      expect(profiles.updates('alice').hasListener, isFalse);
      cubit.start();
      expect(profiles.ensured, ['alice']);
    },
  );
}
