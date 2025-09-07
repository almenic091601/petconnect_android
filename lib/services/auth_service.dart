import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Service for handling secure authentication operations
/// Provides password hashing and verification without breaking existing functionality
class AuthService {
  /// Generates a random salt for password hashing
  static String _generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64Encode(saltBytes);
  }

  /// Hashes a password with salt using SHA-256
  /// Returns a string in format: salt:hashedPassword
  static String hashPassword(String password) {
    final salt = _generateSalt();
    final passwordBytes = utf8.encode(password);
    final saltBytes = base64Decode(salt);
    final combined = saltBytes + passwordBytes;
    final digest = sha256.convert(combined);
    return '$salt:${digest.toString()}';
  }

  /// Verifies a password against a stored hash
  /// Supports both new hashed passwords and legacy plain text passwords
  /// This ensures backward compatibility with existing Tanod accounts
  static bool verifyPassword(String password, String? storedPassword) {
    if (storedPassword == null) return false;

    // Check if it's a new hashed password (contains ':')
    if (storedPassword.contains(':')) {
      final parts = storedPassword.split(':');
      if (parts.length != 2) return false;

      final salt = parts[0];
      final storedHash = parts[1];

      try {
        final passwordBytes = utf8.encode(password);
        final saltBytes = base64Decode(salt);
        final combined = saltBytes + passwordBytes;
        final digest = sha256.convert(combined);
        return digest.toString() == storedHash;
      } catch (e) {
        return false;
      }
    } else {
      // Legacy plain text password - still supported for existing accounts
      return password == storedPassword;
    }
  }

  /// Checks if a password is already hashed
  static bool isPasswordHashed(String? password) {
    return password != null &&
        password.contains(':') &&
        password.split(':').length == 2;
  }
}
