/// The signed-in customer, as returned by every /auth call.
class UserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String name;

  /// YYYY-MM-DD, or null until the customer sets it.
  final String? dateOfBirth;
  final String phone;
  final bool phoneVerified;
  final String email;
  final bool emailVerified;
  final String role;
  final String status;
  final String locale;
  final String? avatarUrl;

  /// Always false for a customer — they have no password.
  final bool hasPassword;
  final bool profileComplete;

  /// The JSON this was read from — cached as-is between launches.
  final Map<String, dynamic> raw;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.name,
    this.dateOfBirth,
    required this.phone,
    required this.phoneVerified,
    required this.email,
    required this.emailVerified,
    required this.role,
    required this.status,
    required this.locale,
    this.avatarUrl,
    required this.hasPassword,
    required this.profileComplete,
    required this.raw,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k]?.toString() ?? '';
    final first = s('first_name');
    final last = s('last_name');
    return UserModel(
      id: s('id'),
      firstName: first,
      lastName: last,
      name: s('name').isNotEmpty ? s('name') : '$first $last'.trim(),
      dateOfBirth: s('date_of_birth').isEmpty ? null : s('date_of_birth'),
      phone: s('phone'),
      phoneVerified: j['phone_verified'] == true,
      email: s('email'),
      emailVerified: j['email_verified'] == true,
      role: s('role'),
      status: s('status'),
      locale: s('locale').isEmpty ? 'en' : s('locale'),
      avatarUrl: j['avatar_url']?.toString(),
      hasPassword: j['has_password'] == true,
      profileComplete: j['profile_complete'] == true,
      raw: j,
    );
  }

  /// [dateOfBirth] as a date, or null.
  DateTime? get birthDate =>
      dateOfBirth == null ? null : DateTime.tryParse(dateOfBirth!);

  /// Name to greet with — falls back to the phone or email.
  String get displayName =>
      name.isNotEmpty ? name : (phone.isNotEmpty ? phone : email);
}
