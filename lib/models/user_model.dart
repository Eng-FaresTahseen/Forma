import '../core/l10n/app_locale.dart';
import '../core/utils/json_utils.dart';

/// UI-side mirror of the backend `User` entity
/// (com.ft.forma.entity.identity.User).
///
/// Java field          -> Dart field
/// id (UUID)           -> id
/// publicId (8 chars)  -> publicId  (shown to friends / used for invites)
/// name                -> name
/// email               -> email
/// createdAt (Instant) -> createdAt
///
/// `passwordHash` is deliberately NOT here: the server never sends it and the
/// client must never hold it. (It is nullable on the server, which is what
/// allows "Continue with Google" accounts that have no password.)
class UserModel {
  final String id;
  final String publicId;
  final String name;
  final String email;
  final DateTime createdAt;

  /// False until the user finished Goal -> About you -> Plan ready. The app
  /// uses it to resume onboarding after a restart. (Server-side: derive it
  /// from "has a Profile", or keep a boolean column.)
  /// null = the server did not say. The session then asks the server
  /// (GET /api/profile/me) instead of guessing.
  final bool? onboardingCompleted;

  /// False only when the server said so: such an account must verify its
  /// email before protected requests work. A missing field (older server or
  /// older cache) counts as verified; GET /api/auth/me then corrects it.
  final bool emailVerified;

  const UserModel({
    required this.id,
    required this.publicId,
    required this.name,
    required this.email,
    required this.createdAt,
    this.onboardingCompleted,
    this.emailVerified = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: asString(json['id']),
    publicId: asString(json['publicId']),
    name: asString(json['name']),
    email: asString(json['email']),
    createdAt: asDate(json['createdAt']),
    onboardingCompleted: json['onboardingCompleted'] is bool
        ? json['onboardingCompleted'] as bool
        : null,
    emailVerified: json['emailVerified'] != false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'publicId': publicId,
    'name': name,
    'email': email,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'emailVerified': emailVerified,
    if (onboardingCompleted != null) 'onboardingCompleted': onboardingCompleted,
  };

  UserModel copyWith({
    String? name,
    bool? onboardingCompleted,
    bool? emailVerified,
  }) => UserModel(
    id: id,
    publicId: publicId,
    name: name ?? this.name,
    email: email,
    createdAt: createdAt,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    emailVerified: emailVerified ?? this.emailVerified,
  );

  String get firstName {
    final parts = _parts;
    return parts.isEmpty ? name : parts.first;
  }

  /// "Fares Tarek" -> "FT", "Fares" -> "FA".
  String get initials => initialsFor(name);

  /// "Sep 2026"
  String get memberSince {
    final m = [
      'Jan'.tr,
      'Feb'.tr,
      'Mar'.tr,
      'Apr'.tr,
      'May'.tr,
      'Jun'.tr,
      'Jul'.tr,
      'Aug'.tr,
      'Sep'.tr,
      'Oct'.tr,
      'Nov'.tr,
      'Dec'.tr,
    ];
    return '${m[createdAt.month - 1]} ${createdAt.year}';
  }

  List<String> get _parts =>
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
}

/// Sign-up form values (matches the User constructor: name, email, password).
class SignUpData {
  final String name;
  final String email;
  final String password;
  const SignUpData({
    required this.name,
    required this.email,
    required this.password,
  });
}

/// Login form values.
class LoginData {
  final String email;
  final String password;
  const LoginData({required this.email, required this.password});
}

/// "Fares Tarek" -> "FT", "Fares" -> "FA", "" -> "?".
String initialsFor(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final p = parts.first;
    return (p.length >= 2 ? p.substring(0, 2) : p).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
