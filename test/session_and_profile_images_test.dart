import 'dart:convert';
import 'dart:io';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/features/Home/presentation/controllers/edit_candidate_profile_controller.dart';
import 'package:giveandtake/features/auth/data/models/login_request_model.dart';

class _Media extends MediaCropService {
  File? nextImage;
  @override
  Future<File?> pickAndCropImage({required ImageSource source, required MediaCropPreset preset}) async => nextImage;
}

String _token(int deadline) => 'header.${base64Url.encode(utf8.encode(jsonEncode({'exp': deadline, 'sessionExpiresAt': deadline})))}.signature';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() => Get.reset());

  test('Remember me is sent as a boolean while the password is preserved', () {
    expect(LoginRequestModel(email: ' Test@Mail.com ', password: ' Secret123! ', rememberMe: true).toJson(), {
      'email': 'test@mail.com', 'password': ' Secret123! ', 'rememberMe': true,
    });
    expect(LoginRequestModel(email: 'test@mail.com', password: 'Secret123!').toJson()['rememberMe'], false);
  });

  test('expired sessions are not restored at startup but retain the draft owner for reauthentication', () async {
    final storage = AuthStorageService();
    await storage.storeAuthData(accessToken: 'access',
      refreshToken: _token(DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1),
      userId: 'candidate', userRole: 'candidate');
    expect(await storage.getAccessToken(), isNull);
    expect(storage.isAuthenticated, false);
    expect(await storage.getUserId(), 'candidate');
  });

  test('a remembered session remains available until its server deadline', () async {
    final storage = AuthStorageService();
    await storage.storeAuthData(accessToken: 'access',
      refreshToken: _token(DateTime.now().millisecondsSinceEpoch ~/ 1000 + 30 * 24 * 3600),
      userId: 'candidate', userRole: 'candidate');
    expect(await storage.getAccessToken(), 'access');
    expect(storage.isAuthenticated, true);
  });

  test('deleting a newly selected image frees its slot and allows another upload without changing the other image', () async {
    final media = Get.put<MediaCropService>(_Media()) as _Media;
    final controller = EditCandidateProfileController();
    controller.aboutMeQuillController = QuillController.basic();
    controller.photoPath.value = 'old-photo.jpg';
    controller.bannerPath.value = 'old-banner.jpg';
    await controller.deletePhoto();
    expect(controller.photoPath.value, isNull);
    expect(controller.networkPhotoUrl.value, isNull);
    expect(controller.bannerPath.value, 'old-banner.jpg');
    media.nextImage = File('replacement-photo.jpg');
    await controller.pickPhoto();
    expect(controller.photoPath.value, 'replacement-photo.jpg');
    await controller.deleteBanner();
    expect(controller.bannerPath.value, isNull);
    media.nextImage = File('replacement-banner.jpg');
    await controller.pickBanner();
    expect(controller.bannerPath.value, 'replacement-banner.jpg');
    expect(controller.photoPath.value, 'replacement-photo.jpg');
    expect(controller.isDeletingImage.value, false);
    controller.onClose();
  });
}
