import 'package:giveandtake/core/common/widgets/about_word_counter.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:giveandtake/core/theme/input_decoration_extensions.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/company_image_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/recruiter_page.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/video_upload_screen.dart';
import '../../../../core/common/widgets/app_scaffold.dart';
import '../controller/country_city_controller.dart';
import '../controller/description_controller.dart';
import '../controller/image_controller.dart';
import '../controller/recruiter_controller.dart';
import '../controller/upload_elevator_pitch.dart';
import '../widgets/cropped_image_picker_card.dart';
import '../widgets/country_city_searchable_dropdown.dart';
import '../widgets/select_company.dart';

class EditProfilePage extends StatefulWidget {
  final FetchRecruiterResponseModel recruiterResponseModel;

  const EditProfilePage({super.key, required this.recruiterResponseModel});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController _biocontroller = TextEditingController();
  late TextEditingController _firstNameTEController = TextEditingController();
  late TextEditingController _surNameTEController = TextEditingController();
  final TextEditingController _linkedINTEController = TextEditingController();
  final TextEditingController _twitterTEController = TextEditingController();
  final TextEditingController _upworkTEController = TextEditingController();
  final TextEditingController _facebookTEController = TextEditingController();
  final TextEditingController _instaTEController = TextEditingController();
  final TextEditingController _tiktokTEController = TextEditingController();
  final TextEditingController _fiverrTEController = TextEditingController();
  final TextEditingController _companyTEController = TextEditingController();

  final RecruiterController reCruiController = Get.find<RecruiterController>();

  final ImageController imagePickerController = ImageController();
  final CompanyImageController companyImageController =
      CompanyImageController();

  final FocusNode _firstNameFocusNode = FocusNode();
  final FocusNode _surNameFocusNode = FocusNode();
  final FocusNode _linkedINFocusNode = FocusNode();
  final FocusNode _twitterFocusNode = FocusNode();
  final FocusNode _upworkFocusNode = FocusNode();
  final FocusNode _facebookFocusNode = FocusNode();
  final FocusNode _instaFocusNode = FocusNode();
  final FocusNode _tiktokFocusNode = FocusNode();
  final FocusNode _fiverrFocusNode = FocusNode();
  final FocusNode _companyFocusNode = FocusNode();

  late LocationController controller = Get.put(LocationController());

  final DescriptionController descriptionController = Get.put(
    DescriptionController(),
  );
  final ElevatorPitchController elevatorPitchController = Get.put(
    ElevatorPitchController(),
  );

  String htmlToPlainText(String? htmlString) {
    if (htmlString == null || htmlString.isEmpty) return '';

    final document = html_parser.parse(htmlString);

    // Most common & clean way
    String text = document.body?.text ?? '';

    // Remove excessive newlines/spaces (optional but recommended)
    text = text
        .replaceAll(RegExp(r'\s*\n\s*'), '\n') // Keep single newlines
        .replaceAll(RegExp(r'\n{3,}'), '\n\n') // Max 2 newlines
        .trim();

    return text;
  }

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final recruiter = widget.recruiterResponseModel;
    companyImageController.loadExisting(recruiter.banner);
    imagePickerController.loadExisting(recruiter.photo);

    // Text fields
    final plainBio = htmlToPlainText(recruiter.bio);

    // Set text
    _biocontroller.text = plainBio;

    // ← IMPORTANT: Initialize word count immediately
    descriptionController.characterCount.value = descriptionController
        .countCharacters(plainBio);
    _firstNameTEController.text = recruiter.firstName;
    _surNameTEController.text = recruiter.sureName;
    _linkedINTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "linkedin",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _twitterTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "twitter",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _upworkTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "upwork",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _facebookTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "facebook",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _tiktokTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "tiktok",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _instaTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "instagram",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';
    _fiverrTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.toLowerCase() == "fiverr",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';

    _companyTEController.text =
        recruiter.sLink
            .firstWhere(
              (e) => e.label.trim().toLowerCase() == "company",
              orElse: () => SocialLink(label: '', url: ''),
            )
            .url ??
        '';

    // // Country & city
    // controller.selectedCountry.value = recruiter.country;
    // controller.selectedCity.value = recruiter.city;
    //
    // // Set previously selected company
    // if (recruiter.companyId != null) {
    //   reCruiController.selectedCompany.value = recruiter.companyId!.id;
    // }

    // WidgetsBinding.instance.addPostFrameCallback((_) async {
    //   });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        _scrollController.jumpTo(0.0);
        // Optional: extra safety
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
      // Now it's 100% safe – build phase is finished
      reCruiController.selectedCompany.value = recruiter.companyId?.id;
      controller.selectedCountry.value = recruiter.country ?? '';
      controller.selectedCity.value = recruiter.city ?? '';

      if (recruiter.companyId != null && recruiter.companyId!.id.isNotEmpty) {
        reCruiController.selectedCompany.value = recruiter.companyId!.id;
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: AppScaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          title: Text('Edit Profile', style: TextStyle(color: Colors.white)),
          backgroundColor: const Color(0xFF2B7FD0),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(), // ← important on Android
            controller: _scrollController,
            child: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner & Logo
                  SizedBox(
                    height: 230,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Obx(() {
                            final file =
                                companyImageController.selectedImage.value;
                            final url =
                                companyImageController.existingImageUrl.value;
                            return CroppedImagePickerCard(
                              onTap: companyImageController.showPickerOptions,
                              onDelete: companyImageController.removeImage,
                              deleteLabel: 'Delete banner',
                              isBusy: reCruiController.isLoading.value,
                              file: file,
                              imageUrl: url,
                              height: 150,
                              borderRadius: 10,
                              editLabel: 'Change banner',
                              placeholderTitle: 'Upload banner image',
                              placeholderSubtitle: 'Cropped to 1584 x 396',
                              backgroundColor: const Color(0xFF191919),
                              placeholderForegroundColor: Colors.white,
                            );
                          }),
                        ),
                        Positioned(
                          left: 20,
                          bottom: 30,
                          child: Obx(() {
                            final file =
                                imagePickerController.selectedImage.value;
                            final url =
                                imagePickerController.existingImageUrl.value;
                            return CroppedImagePickerCard(
                              onTap: imagePickerController.showPickerOptions,
                              onDelete: imagePickerController.removeImage,
                              deleteLabel: 'Delete profile photo',
                              isBusy: reCruiController.isLoading.value,
                              file: file,
                              imageUrl: url,
                              width: 110,
                              height: 110,
                              borderRadius: 12,
                              editLabel: 'Change',
                              placeholderTitle: 'Profile image',
                              placeholderSubtitle: 'Cropped to 250 x 250',
                            );
                          }),
                        ),
                      ],
                    ),
                  ),

                  //const SizedBox(height: 16),

                  // // Elevator Pitch
                  // Text(
                  //   'Elevator Pitch',
                  //   textAlign: TextAlign.center,
                  //   style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  // ),
                  // SizedBox(height: 3),
                  // Text(
                  //   'Upload or view a short video introducing yourself.',
                  //   style: TextStyle(fontSize: 14, color: Colors.black54),
                  // ),
                  // SizedBox(height: 10),
                  // Container(
                  //   decoration: BoxDecoration(
                  //     borderRadius: BorderRadius.circular(4),
                  //     border: Border.all(color: Color(0xFF999999), width: .5),
                  //   ),
                  //   child: Padding(
                  //     padding: const EdgeInsets.all(8.0),
                  //     child: GestureDetector(
                  //       onTap: () {
                  //         Get.to(VideoUploadScreen());
                  //       },
                  //       child: Container(
                  //         decoration: BoxDecoration(
                  //           borderRadius: BorderRadius.circular(4),
                  //           color: Color(0xFF191919),
                  //         ),
                  //         height: 160,
                  //         width: double.infinity,
                  //         child: Column(
                  //           children: [
                  //             SizedBox(height: 20),
                  //             SizedBox(
                  //               height: 18,
                  //               width: 18,
                  //               child: Image.asset('assets/icons/gallery.png'),
                  //             ),
                  //             SizedBox(height: 7),
                  //             Text(
                  //               'Drop your files here',
                  //               style: TextStyle(
                  //                 fontSize: 12,
                  //                 fontWeight: FontWeight.w400,
                  //                 color: Colors.white,
                  //               ),
                  //             ),
                  //             SizedBox(height: 9.5),
                  //             Text(
                  //               'Choose file',
                  //               style: TextStyle(
                  //                 fontSize: 12,
                  //                 fontWeight: FontWeight.w400,
                  //                 color: Colors.white,
                  //               ),
                  //             ),
                  //           ],
                  //         ),
                  //       ),
                  //     ),
                  //   ),
                  // ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'About Me *',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF000000),
                              ),
                            ),

                            SizedBox(height: 4),
                            TextFormField(
                              maxLength: 1400,
                              controller: _biocontroller,
                              minLines: 6,
                              maxLines: 10,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF1A1A1A),
                              ),
                              inputFormatters: [AboutCharacterLimitFormatter()],
                              onChanged: (value) {
                                descriptionController.characterCount.value =
                                    descriptionController.countCharacters(
                                      value,
                                    );
                              },
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: const Color(0xFFFAFAFA),
                                hintText: "About Me",
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF787878),
                                ),
                                contentPadding: const EdgeInsets.all(14),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF999999),
                                    width: 1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF999999),
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF2B7FD0),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              validator: (value) => FormValidation.about(value),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                            ),
                            const SizedBox(height: 6),
                            AboutCharacterCounter(controller: _biocontroller),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'First Name*',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 6),
                            TextFormField(
                              maxLength: 20,
                              controller: _firstNameTEController,
                              focusNode: _firstNameFocusNode,
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              decoration: context.primaryInputDecoration
                                  .copyWith(
                                    hintText: "First Name",
                                    hintStyle: TextStyle(
                                      color: Color(0xFF787878),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                              validator: (value) => FormValidation.text(
                                value,
                                'First name',
                                required: true,
                              ),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(width: 19),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Surname (Optional)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 6),
                            TextFormField(
                              maxLength: 40,
                              controller: _surNameTEController,
                              keyboardType: TextInputType.name,
                              focusNode: _surNameFocusNode,
                              textInputAction: TextInputAction.next,
                              decoration: context.primaryInputDecoration
                                  .copyWith(
                                    hintText: "Surname",
                                    hintStyle: TextStyle(
                                      color: Color(0xFF787878),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                              validator: (value) =>
                                  FormValidation.text(value, 'Surname'),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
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

                  // Row(
                  //   children: [
                  //     Expanded(
                  //       child:
                  //     ),
                  //
                  //     SizedBox(width: 19,),
                  //     Expanded(
                  //       child:
                  //     )
                  //   ],
                  // ),
                  Row(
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
                                border: Border.all(
                                  color: Color(0xFF999999),
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(15.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Social Links',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Add URLs for your social and professional profiles (optional)',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF999999),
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "LinkedIn URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Twitter URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Upwork URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Facebook URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "TikTok URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Instagram URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Fiverr URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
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
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: context.primaryInputDecoration
                                          .copyWith(
                                            hintText: "Company Website URL",
                                            hintStyle: TextStyle(
                                              color: Color(0xFF787878),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                      validator: (value) =>
                                          FormValidation.url(value),
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 15),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 150,
                        child: Obx(() {
                          final bool isSaving =
                              reCruiController.isLoading.value;
                          return ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    // Re-entry guard + instant disable: flip the
                                    // loading flag synchronously BEFORE the async
                                    // getText() round-trip so the button can't be
                                    // tapped again into duplicate PATCH submits.
                                    if (reCruiController.isLoading.value)
                                      return;
                                    reCruiController.setLoading(true);
                                    try {
                                      final String currentBioHtml =
                                          _biocontroller.text.trim();
                                      await reCruiController.updateRecruiter(
                                        companyImageController
                                            .selectedImage
                                            .value,
                                        // nullable banner
                                        imagePickerController
                                            .selectedImage
                                            .value,
                                        // nullable photo
                                        currentBioHtml, // ← current HTML content
                                        _firstNameTEController.text,
                                        _surNameTEController.text,
                                        widget.recruiterResponseModel.title,
                                        controller.selectedCountry.value ?? '',
                                        controller.selectedCity.value ?? '',
                                        _linkedINTEController.text,
                                        _twitterTEController.text,
                                        _upworkTEController.text,
                                        _facebookTEController.text,
                                        _tiktokTEController.text,
                                        _instaTEController.text,
                                        _fiverrTEController.text,
                                        _companyTEController.text,
                                        removePhoto: imagePickerController
                                            .isRemoved
                                            .value,
                                        removeBanner: companyImageController
                                            .isRemoved
                                            .value,
                                      );

                                      if (reCruiController
                                          .errorMessage
                                          .value
                                          .isEmpty) {
                                        Get.back();
                                      }
                                    } finally {
                                      // updateRecruiter already clears loading on
                                      // both branches; this only fires if
                                      // getText() threw before that.
                                      if (reCruiController.isLoading.value) {
                                        reCruiController.setLoading(false);
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF2B7FD0),
                              disabledBackgroundColor: Color(
                                0xFF2B7FD0,
                              ).withOpacity(0.6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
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
                          );
                        }),
                      ),

                      SizedBox(width: 10),

                      Container(
                        width: 150,
                        child: ElevatedButton(
                          onPressed: () => Get.to(() => RecruiterPageScreen()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF2B7FD0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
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
