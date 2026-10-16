import 'dart:io';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/services/media_crop_service.dart';

class CompanyImageController extends GetxController {
  Rx<File?> selectedImage = Rx<File?>(null);
  RxString existingImageUrl = ''.obs;
  final isRemoved = false.obs;
  final MediaCropService _mediaCropService = Get.find<MediaCropService>();

  Future<void> pickImage(ImageSource source) async {
    final croppedFile = await _mediaCropService.pickAndCropImage(
      source: source,
      preset: MediaCropPreset.banner,
    );

    if (croppedFile != null) {
      selectedImage.value = croppedFile;
      existingImageUrl.value = '';
      isRemoved.value = false;
    }
  }

  void clearSelection() {
    isRemoved.value = false;
    if (selectedImage.value != null) {
      selectedImage.value = null;
    }
    if (existingImageUrl.value.isNotEmpty) {
      existingImageUrl.value = '';
    }
  }

  void loadExisting(String url) {
    clearSelection();
    existingImageUrl.value = url;
  }

  void removeImage() {
    clearSelection();
    isRemoved.value = true;
  }

  void showPickerOptions() {
    Get.bottomSheet(
      Material(
        color: Colors.white,
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Get.back();
                pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                Get.back();
                pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
}
