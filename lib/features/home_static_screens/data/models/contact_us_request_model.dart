class ContactUsRequestModel {
  final String firstName;
  final String lastName;
  final String address;
  final String subject;
  final String message;

  ContactUsRequestModel({
    required this.firstName,
    required this.lastName,
    required this.address,
    required this.subject,
    required this.message,
  });

  // Convert Dart object → JSON
  Map<String, dynamic> toJson() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'address': address,
      'subject': subject,
      'message': message,
    };
  }
}
