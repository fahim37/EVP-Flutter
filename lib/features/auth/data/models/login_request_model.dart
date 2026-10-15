class LoginRequestModel {
  final String email;
  final String password;
  final bool rememberMe;

  LoginRequestModel({
    required this.email,
    required this.password,
    this.rememberMe = false,
  });

  // factory LoginRequestModel.fromJson(Map<String, dynamic> json) {
  //   return LoginRequestModel(
  //     email: json['email'] as String,
  //     password: json['password'] as String,
  //   );
  // }

  Map<String, dynamic> toJson() {
    return {
      'email': email.trim().toLowerCase(),
      'password': password,
      'rememberMe': rememberMe,
    };
  }
}
