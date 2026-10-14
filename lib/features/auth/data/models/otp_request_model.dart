class OtpVerificationRequestModel {
  final String email;
  final String otp;
  final String? newPassword; // Optional for reset password flow

  OtpVerificationRequestModel({
    required this.email,
    required this.otp,
    this.newPassword,
  });

  Map<String, dynamic> toJson() {
    final map = {'email': email.trim().toLowerCase(), 'otp': otp.trim()};
    if (newPassword != null) {
      map['password'] = newPassword!;
    }
    return map;
  }
}
