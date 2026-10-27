import 'package:get/get.dart';

class DescriptionController extends GetxController {
  var characterCount = 0.obs;
  final int maxCharacters = 1400;

  int countCharacters(String text) {
    if (text.trim().isEmpty) return 0;
    return text.length;
  }
}
