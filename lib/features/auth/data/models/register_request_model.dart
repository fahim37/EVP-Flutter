class RegisterRequestModel {
  final String name;
  final String? firstName;
  final String? lastName;
  final String email;
  final String password;
  final String phoneNum;
  final String address;
  final String role;
  final String? dateOfbirth;

  RegisterRequestModel({
    required this.name,
    this.firstName,
    this.lastName,
    required this.email,
    required this.password,
    required this.phoneNum,
    required this.address,
    this.role = 'candidate',
    this.dateOfbirth,
  });

  /// Convert Dart object → JSON (for API request)
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      'email': email.trim().toLowerCase(),
      'password': password,
      'phoneNum': phoneNum,
      'address': address,
      'role': role,
      'dateOfbirth': dateOfbirth ?? '',
    };
  }
}
