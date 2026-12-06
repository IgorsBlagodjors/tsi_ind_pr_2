import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsi_ind_pr_2/data/mappers/auth_error_message.dart';

void main() {
  const messages = {
    'email-already-in-use': 'This email is already registered. Please log in.',
    'invalid-email': 'Enter a valid email address.',
    'weak-password': 'Choose a stronger password (at least 6 characters).',
    'invalid-credential': 'Incorrect email or password.',
    'wrong-password': 'Incorrect email or password.',
    'user-not-found': 'Incorrect email or password.',
    'user-disabled': 'This account has been disabled.',
    'network-request-failed': 'Check your internet connection and try again.',
    'too-many-requests': 'Too many attempts. Please try again later.',
    'operation-not-allowed':
        'Email/password sign-in is not enabled in Firebase.',
  };
  for (final entry in messages.entries) {
    test('${entry.key} produces a readable message', () {
      expect(
        authErrorMessage(
          FirebaseAuthException(
            code: entry.key,
            message: 'Internal diagnostic',
          ),
        ),
        entry.value,
      );
    });
  }

  test(
    'Unknown error includes its code without exposing the raw diagnostic',
    () {
      expect(
        authErrorMessage(
          FirebaseAuthException(
            code: 'unknown-code',
            message: 'Internal diagnostic',
          ),
        ),
        'Authentication failed (unknown-code). Please try again.',
      );
    },
  );
}
