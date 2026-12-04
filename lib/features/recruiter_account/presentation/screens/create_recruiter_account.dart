import 'package:giveandtake/core/utils/form_validation.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/services/get_user_profile_service.dart';
import 'package:giveandtake/core/theme/input_decoration_extensions.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/company_image_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/image_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/video_upload_screen.dart';

import '../../../../core/common/widgets/app_scaffold.dart';
import '../../../Home/presentation/screen/home_screen.dart';
import '../controller/country_city_controller.dart';
import '../controller/description_controller.dart';
import '../controller/recruiter_controller.dart';
import '../widgets/bio.dart';
import '../widgets/cropped_image_picker_card.dart';
import '../widgets/country_city_searchable_dropdown.dart';
import '../widgets/name.dart';
import '../widgets/phone_number.dart';
import '../widgets/select_company.dart';
import '../widgets/video_player_widget.dart';

class CreateRecruiterAccount extends StatefulWidget {
  const CreateRecruiterAccount({super.key});

  @override
  State<CreateRecruiterAccount> createState() => _CreateRecruiterAccountState();
}

class _CreateRecruiterAccountState extends State<CreateRecruiterAccount> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String _uploadedVideoPath = '';
  bool _isSubmitting = false;

  final TextEditingController _descriptionTController = TextEditingController();
  final TextEditingController _firstNameTEController = TextEditingController();
  final TextEditingController _surNameTEController = TextEditingController();
  final TextEditingController _emailTEController = TextEditingController();
  final TextEditingController _phoneNumberTEController =
      TextEditingController();
  final TextEditingController _currentPositionTEController =
      TextEditingController();
  final TextEditingController _postalCodeTEController = TextEditingController();
  final TextEditingController _linkedINTEController = TextEditingController();
  final TextEditingController _twitterTEController = TextEditingController();
  final TextEditingController _upworkTEController = TextEditingController();
  final TextEditingController _facebookTEController = TextEditingController();
  final TextEditingController _instaTEController = TextEditingController();
  final TextEditingController _tiktokTEController = TextEditingController();
  final TextEditingController _fiverrTEController = TextEditingController();
  final TextEditingController _companyTEController = TextEditingController();

  final recruiterController = Get.find<RecruiterController>();

  final ImageController imagePickerController = Get.put(ImageController());
  final CompanyImageController bannerPickerController = Get.put(
    CompanyImageController(),
  );

  final FocusNode _firstNameFocusNode = FocusNode();
  final FocusNode _surNameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _currentPositionFocusNode = FocusNode();
  final FocusNode _postalCodeFocusNode = FocusNode();
  final FocusNode _linkedINFocusNode = FocusNode();
  final FocusNode _twitterFocusNode = FocusNode();
  final FocusNode _upworkFocusNode = FocusNode();
  final FocusNode _facebookFocusNode = FocusNode();
  final FocusNode _instaFocusNode = FocusNode();
  final FocusNode _tiktokFocusNode = FocusNode();
  final FocusNode _fiverrFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();

  final LocationController controller = Get.put(LocationController());

  final DescriptionController descriptionController = Get.put(
    DescriptionController(),
  );
  @override
  void initState() {
    super.initState();
    _uploadedVideoPath = recruiterController.uploadedVideoPath.value;
    _setSignedInEmail();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bannerPickerController.clearSelection();
      imagePickerController.clearSelection();
    });
  }

  Future<void> _setSignedInEmail() async {
    final profileEmail = Get.isRegistered<GetUserProfileService>()
        ? Get.find<GetUserProfileService>().userInfo?.email.trim()
        : null;

    if (profileEmail != null && profileEmail.isNotEmpty) {
      _emailTEController.text = profileEmail;
      return;
    }

    final userDataJson = await Get.find<AuthStorageService>().getUserData();
    if (!mounted || userDataJson == null || userDataJson.isEmpty) return;

    final userData = jsonDecode(userDataJson);
    if (userData is! Map<String, dynamic>) return;

    final storedEmail = userData['email']?.toString().trim() ?? '';
    if (storedEmail.isNotEmpty) {
      _emailTEController.text = storedEmail;
    }
  }

  Future<void> _openVideoUpload() async {
    final videoPath = await Get.to<String>(() => const VideoUploadScreen());
    if (!mounted || videoPath == null || videoPath.isEmpty) return;

    setState(() {
      _uploadedVideoPath = videoPath;
    });
  }

  Future<void> _deleteUploadedVideo() async {
    final deleted = await recruiterController.deleteElevatorVideo();
    if (!mounted || !deleted) return;

    setState(() {
      _uploadedVideoPath = '';
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting || recruiterController.isVideoUploading.value) return;

    debugPrint(
      'Recruiter Save tapped: company=${recruiterController.selectedCompany.value}, '
      'video=${recruiterController.successVideoUploaded.value}, '
      'banner=${bannerPickerController.selectedImage.value != null}, '
      'photo=${imagePickerController.selectedImage.value != null}',
    );

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      Get.snackbar(
        'Required information missing',
        'Please review the highlighted fields before saving.',
      );
      return;
    }

    final banner = bannerPickerController.selectedImage.value;
    if (banner == null) {
      Get.snackbar('Error', 'Recruiter banner is required');
      return;
    }

    final profileImage = imagePickerController.selectedImage.value;
    if (profileImage == null) {
      Get.snackbar('Error', 'Profile image is required');
      return;
    }

    final selectedCountry = controller.selectedCountry.value?.trim() ?? '';
    final selectedCity = controller.selectedCity.value?.trim() ?? '';
    if (selectedCountry.isEmpty) {
      Get.snackbar('Error', 'Please select your country');
      return;
    }

    final zipCode = _postalCodeTEController.text.trim();

    setState(() => _isSubmitting = true);
    try {
      await recruiterController.createRecruiterScreen(
        banner,
        profileImage,
        _descriptionTController.text,
        _firstNameTEController.text,
        _surNameTEController.text,
        _emailTEController.text,
        _phoneNumberTEController.text,
        _currentPositionTEController.text,
        selectedCountry,
        selectedCity,
        zipCode,
        _linkedINTEController.text,
        _twitterTEController.text,
        _upworkTEController.text,
        _facebookTEController.text,
        _tiktokTEController.text,
        _instaTEController.text,
        _fiverrTEController.text,
        _companyTEController.text,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: AppScaffold(
        appBar: AppBar(
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
            onPressed: () {
              // This screen can be the root of the nav stack (e.g. reached via
              // Get.offAll on login), so a plain Get.back() may have nothing
              // to pop to. Navigate to HomeScreen explicitly instead.
              Get.offAll(() => const HomeScreen());
            },
          ),
          title: const Text(
            'Create Recruiter Account',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4D4D4D),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ElevatedButton(onPressed: (){Get.find<RecruiterController>().logout();} , child: Text('Logout')),
                  const Text(
                    'Elevator Video Pitch© (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4D4D4D),
                    ),
                  ),
                  const SizedBox(height: 5),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Introduce yourself now or add a video after saving your profile.',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF4D4D4D),
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16),
                  Builder(
                    builder: (context) {
                      if (_uploadedVideoPath.isNotEmpty) {
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: const Color(0xFF191919),
                          ),
                          height: 220,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: VideoPlayerWidget(
                                  key: ValueKey(_uploadedVideoPath),
                                  videoPath: _uploadedVideoPath,
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: GestureDetector(
                                  onTap: _deleteUploadedVideo,
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(8),
                                    child: const Icon(
                                      Icons.delete,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      } else {
                        return GestureDetector(
                          onTap: _openVideoUpload,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: const Color(0xFF191919),
                            ),
                            height: 150,
                            width: double.infinity,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.image_outlined,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                const SizedBox(height: 7),
                                const Text(
                                  'Drop your files here',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 9.5),
                                const Text(
                                  'Choose file',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                    },
                  ),

                  SizedBox(height: 16),

                  // Text(
                  //   'Company Banner',
                  //   style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  // ),
                  SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(width: 1, color: Color(0xFF999999)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Obx(() {
                        return CroppedImagePickerCard(
                          onTap: bannerPickerController.showPickerOptions,
                          file: bannerPickerController.selectedImage.value,
                          imageUrl:
                              bannerPickerController.existingImageUrl.value,
                          height: 150,
                          borderRadius: 8,
                          editLabel: 'Change banner',
                          placeholderTitle: 'Drop your banner image here',
                          placeholderSubtitle:
                              'Supports JPG, PNG • Max 10MB • Cropped to 1584×396 px',
                        );
                      }),
                    ),
                  ),

                  SizedBox(height: 15),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() {
                        return CroppedImagePickerCard(
                          onTap: imagePickerController.showPickerOptions,
                          file: imagePickerController.selectedImage.value,
                          imageUrl:
                              imagePickerController.existingImageUrl.value,
                          width: 150,
                          height: 150,
                          borderRadius: 8,
                          editLabel: 'Change',
                          placeholderTitle: 'Profile Photo',
                          placeholderSubtitle:
                              'JPG/PNG, up to 5MB. Square images work best.',
                        );
                      }),

                      SizedBox(height: 10),
                    ],
                  ),
                  SizedBox(height: 15),
                  Bio(
                    descriptionTController: _descriptionTController,
                    descriptionController: descriptionController,
                  ),

                  SizedBox(height: 14),

                  Name(
                    firstNameTEController: _firstNameTEController,
                    firstNameFocusNode: _firstNameFocusNode,
                    surNameTEController: _surNameTEController,
                    surNameFocusNode: _surNameFocusNode,
                  ),

                  SizedBox(height: 9),

                  PhoneNumberAndEmail(
                    emailTEController: _emailTEController,
                    emailFocusNode: _emailFocusNode,
                  ),

                  SizedBox(height: 9),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Position*',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 6),
                            TextFormField(
                              maxLength: 100,
                              controller: _currentPositionTEController,
                              focusNode: _currentPositionFocusNode,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              decoration: context.primaryInputDecoration
                                  .copyWith(
                                    hintText: "Current Position",
                                    hintStyle: TextStyle(
                                      color: Color(0xFF787878),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Current position is required';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 9),

                  CountryCitySearchableDropdown(controller: controller),

                  SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Zip/Postal Code (Optional)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 6),
                            TextFormField(
                              maxLength: 254,
                              buildCounter:
                                  (
                                    _, {
                                    required currentLength,
                                    required isFocused,
                                    maxLength,
                                  }) => null,
                              controller: _postalCodeTEController,
                              focusNode: _postalCodeFocusNode,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              decoration: context.primaryInputDecoration
                                  .copyWith(
                                    hintText: "Zip/Postal Code",
                                    hintStyle: TextStyle(
                                      color: Color(0xFF787878),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Company',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 6),
                            CompanyDropdown(),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SocialLink(
                    linkedINTEController: _linkedINTEController,
                    linkedINFocusNode: _linkedINFocusNode,
                    twitterTEController: _twitterTEController,
                    twitterFocusNode: _twitterFocusNode,
                    upworkTEController: _upworkTEController,
                    upworkFocusNode: _upworkFocusNode,
                    facebookTEController: _facebookTEController,
                    facebookFocusNode: _facebookFocusNode,
                    tiktokTEController: _tiktokTEController,
                    tiktokFocusNode: _tiktokFocusNode,
                    instaTEController: _instaTEController,
                    instaFocusNode: _instaFocusNode,
                    fiverrTEController: _fiverrTEController,
                    fiverrFocusNode: _fiverrFocusNode,
                    companyTEController: _companyTEController,
                    companyFocusNode: _companyFocusNode,
                  ),

                  SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: Obx(
                      () => ElevatedButton(
                        onPressed:
                            recruiterController.isVideoUploading.value ||
                                _isSubmitting
                            ? null
                            : () async {
                                await _submit();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF9494EC),
                          disabledBackgroundColor: const Color(
                            0xFF9494EC,
                          ).withValues(alpha: 0.6),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SocialLink extends StatelessWidget {
  const SocialLink({
    super.key,
    required TextEditingController linkedINTEController,
    required FocusNode linkedINFocusNode,
    required TextEditingController twitterTEController,
    required FocusNode twitterFocusNode,
    required TextEditingController upworkTEController,
    required FocusNode upworkFocusNode,
    required TextEditingController facebookTEController,
    required FocusNode facebookFocusNode,
    required TextEditingController tiktokTEController,
    required FocusNode tiktokFocusNode,
    required TextEditingController instaTEController,
    required FocusNode instaFocusNode,
    required TextEditingController fiverrTEController,
    required FocusNode fiverrFocusNode,
    required TextEditingController companyTEController,
    required FocusNode companyFocusNode,
  }) : _linkedINTEController = linkedINTEController,
       _linkedINFocusNode = linkedINFocusNode,
       _twitterTEController = twitterTEController,
       _twitterFocusNode = twitterFocusNode,
       _upworkTEController = upworkTEController,
       _upworkFocusNode = upworkFocusNode,
       _facebookTEController = facebookTEController,
       _facebookFocusNode = facebookFocusNode,
       _tiktokTEController = tiktokTEController,
       _tiktokFocusNode = tiktokFocusNode,
       _instaTEController = instaTEController,
       _instaFocusNode = instaFocusNode,
       _fiverrTEController = fiverrTEController,
       _fiverrFocusNode = fiverrFocusNode,
       _companyTEController = companyTEController,
       _companyFocusNode = companyFocusNode;

  final TextEditingController _linkedINTEController;
  final FocusNode _linkedINFocusNode;
  final TextEditingController _twitterTEController;
  final FocusNode _twitterFocusNode;
  final TextEditingController _upworkTEController;
  final FocusNode _upworkFocusNode;
  final TextEditingController _facebookTEController;
  final FocusNode _facebookFocusNode;
  final TextEditingController _tiktokTEController;
  final FocusNode _tiktokFocusNode;
  final TextEditingController _instaTEController;
  final FocusNode _instaFocusNode;
  final TextEditingController _fiverrTEController;
  final FocusNode _fiverrFocusNode;
  final TextEditingController _companyTEController;
  final FocusNode _companyFocusNode;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Color(0xFF999999), width: 1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Professional Social Media and Website Links',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),

                      SizedBox(height: 12),
                      Text(
                        'LinkedIn URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _linkedINTEController,
                        focusNode: _linkedINFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "LinkedIn URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Twitter URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _twitterTEController,
                        focusNode: _twitterFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Twitter URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Upwork URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _upworkTEController,
                        focusNode: _upworkFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Upwork URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Facebook URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _facebookTEController,
                        focusNode: _facebookFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Facebook URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'TikTok URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _tiktokTEController,
                        focusNode: _tiktokFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "TikTok URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Instagram URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _instaTEController,
                        focusNode: _instaFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Instagram URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Fiverr URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _fiverrTEController,
                        focusNode: _fiverrFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Fiverr URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),

                      SizedBox(height: 12),
                      Text(
                        'Company Website URL',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 6),
                      TextFormField(
                        maxLength: 2048,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        controller: _companyTEController,
                        focusNode: _companyFocusNode,
                        //keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        decoration: context.primaryInputDecoration.copyWith(
                          hintText: "Company Website URL",
                          hintStyle: TextStyle(
                            color: Color(0xFF787878),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        // validator: Validators.url,
                        validator: (value) => FormValidation.url(value),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.url,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
