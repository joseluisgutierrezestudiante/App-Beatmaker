class AuthUser {
  const AuthUser({
    required this.subject,
    required this.email,
    required this.role,
    required this.roles,
    required this.permissions,
    required this.expiresAt,
  });

  factory AuthUser.fromClaims(Map<String, dynamic> claims, DateTime expiresAt) {
    final roles = _stringList(claims['roles']);
    final role = claims['role']?.toString();
    final allRoles = <String>{...roles};
    if (role != null && role.isNotEmpty) {
      allRoles.add(role);
    }

    return AuthUser(
      subject: claims['sub']?.toString() ?? '',
      email: claims['email']?.toString() ?? '',
      role: role ?? (allRoles.isEmpty ? null : allRoles.first),
      roles: allRoles.toList(growable: false),
      permissions: _stringList(claims['permissions']),
      expiresAt: expiresAt,
    );
  }

  final String subject;
  final String email;
  final String? role;
  final List<String> roles;
  final List<String> permissions;
  final DateTime expiresAt;

  bool hasRole(String value) => roles.contains(value);

  bool hasPermission(String permission) => permissions.contains(permission);

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.map((item) => item.toString()).toList(growable: false);
    }
    if (value is String && value.isNotEmpty) {
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }
}
