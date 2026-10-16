// These test controllers suppress production onInit network requests.
// ignore_for_file: must_call_super

import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData;
import 'package:image_picker/image_picker.dart';
import 'package:giveandtake/core/contracts/web/recruiter_company_contract.dart';
import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/features/Home/presentation/controllers/edit_basic_profile_controller.dart';
import 'package:giveandtake/features/Home/presentation/controllers/edit_candidate_profile_controller.dart';
import 'package:giveandtake/features/Home/presentation/screen/edit_basic_profile_screen.dart';
import 'package:giveandtake/features/company/data/model/single_Company_response_model.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart';
import 'package:giveandtake/features/company/data/model/update_company_response_model.dart';
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_account_controller.dart';
import 'package:giveandtake/features/company/presentation/screen/company_edit_profile.dart';
import 'package:giveandtake/features/create_job/domain/category_repo.dart';
import 'package:giveandtake/features/create_job/presentation/controller/create_job_controller.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/update_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/domain/repo/repo.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/company_image_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/country_city_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/image_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/recruiter_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/edit_profile_page.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/cropped_image_picker_card.dart';

class _Media extends MediaCropService {
  File? nextImage;
  MediaCropPreset? preset;
  @override
  Future<File?> pickAndCropImage({
    required ImageSource source,
    required MediaCropPreset preset,
  }) async {
    this.preset = preset;
    return nextImage;
  }
}

class _RecruiterRepo implements Repo {
  FormData? lastForm;
  @override
  NetworkResult<UpdateRecruiterResponseModel> updateRecruiter(
    String userId,
    FormData formData,
  ) async {
    lastForm = formData;
    return const Left(ServerFailure(message: 'Save failed', statusCode: 500));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CompanyRepo implements CompanyRepository {
  FormData? lastForm;
  @override
  NetworkResult<UpdateCompanyResponseModel> updateCompanyInfo(
    String userId,
    FormData formData,
  ) async {
    lastForm = formData;
    return const Left(ServerFailure(message: 'Save failed', statusCode: 500));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recruiter extends RecruiterController {
  _Recruiter([_RecruiterRepo? repo])
    : super(repo ?? _RecruiterRepo(), AuthStorageService());
  @override
  void onInit() {}
}

class _Location extends LocationController {
  @override
  void onInit() {}
}

class _Company extends CompanyAccountController {
  _Company([_CompanyRepo? repo])
    : super(repo ?? _CompanyRepo(), AuthStorageService());
  @override
  void onInit() {
    serviceControllers.add(TextEditingController());
    employeeControllers.add(TextEditingController());
  }
}

class _Job extends CreateJobPostingController {
  _Job(super.repo);
  @override
  void onInit() {}
}

class _Api implements ApiClient {
  final deleted = <String>[];
  bool fail = false;
  @override
  NetworkResult<T> delete<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) async {
    deleted.add(endpoint);
    if (fail) {
      return const Left(
        ServerFailure(message: 'Delete failed', statusCode: 500),
      );
    }
    return Right(
      ServerSuccess(data: fromJsonT({}), message: 'Deleted', statusCode: 200),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Basic extends EditBasicProfileController {
  _Basic(_Api api) : super(apiClient: api);
  @override
  void onInit() {}
}

FetchRecruiterResponseModel _recruiter(String owner) =>
    FetchRecruiterResponseModel.fromJson({
      '_id': owner,
      'userId': owner,
      'firstName': 'Jane',
      'sureName': 'Doe',
      'bio': 'About me',
      'country': 'Bangladesh',
      'city': 'Dhaka',
      'title': 'Recruiter',
      'photo': 'https://images.example.com/$owner-photo.jpg',
      'banner': 'https://images.example.com/$owner-banner.jpg',
    });

SingleCompanyResponseModel _company(String owner) =>
    SingleCompanyResponseModel.fromJson({
      'meta': {
        'currentPage': 1,
        'totalPages': 1,
        'totalItems': 1,
        'itemsPerPage': 10,
      },
      'companies': [
        {
          '_id': owner,
          'userId': 'user',
          'cname': 'Example',
          'aboutUs': 'About us',
          'clogo': 'https://images.example.com/$owner-logo.jpg',
          'banner': 'https://images.example.com/$owner-banner.jpg',
          'slug': owner,
          'country': 'Bangladesh',
          'city': 'Dhaka',
          'zipcode': '1207',
          'cemail': 'company@example.com',
          'sLink': [],
          'industry': 'Technology',
          'service': [],
          'employeesId': [],
          'createdAt': '2026-01-01',
          'updatedAt': '2026-01-01',
        },
      ],
      'honors': [],
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Media media;
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
    media = Get.put<MediaCropService>(_Media()) as _Media;
  });
  tearDown(() => Get.reset());

  Future<void> mount(
    WidgetTester tester,
    Widget screen,
    TargetPlatform platform,
  ) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData(platform: platform),
        home: screen,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  CroppedImagePickerCard card(WidgetTester tester, String label) => tester
      .widgetList<CroppedImagePickerCard>(find.byType(CroppedImagePickerCard))
      .singleWhere((widget) => widget.deleteLabel == label);

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      '$platform recruiter images survive the first frame and stay specific to the profile',
      (tester) async {
        Get.put<RecruiterController>(_Recruiter());
        Get.put<LocationController>(_Location());
        // Simulate image selections left by a different form.
        Get.put(ImageController()).existingImageUrl.value =
            'https://images.example.com/other.jpg';
        await mount(
          tester,
          EditProfilePage(
            key: const ValueKey('one'),
            recruiterResponseModel: _recruiter('one'),
          ),
          platform,
        );
        expect(
          card(tester, 'Delete profile photo').imageUrl,
          contains('one-photo'),
        );
        expect(card(tester, 'Delete banner').imageUrl, contains('one-banner'));
        await tester.tap(find.byTooltip('Delete profile photo'));
        await tester.pump();
        expect(card(tester, 'Delete profile photo').imageUrl, isEmpty);
        expect(card(tester, 'Delete banner').imageUrl, contains('one-banner'));
        await mount(
          tester,
          EditProfilePage(
            key: const ValueKey('two'),
            recruiterResponseModel: _recruiter('two'),
          ),
          platform,
        );
        expect(
          card(tester, 'Delete profile photo').imageUrl,
          contains('two-photo'),
        );
        expect(card(tester, 'Delete banner').imageUrl, contains('two-banner'));
        expect(card(tester, 'Delete profile photo').file, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('$platform company images preload and delete independently', (
      tester,
    ) async {
      Get.put<RecruiterController>(_Recruiter());
      Get.put<CompanyAccountController>(_Company());
      final categories = Get.put<CategoryRepository>(_Categories());
      Get.put<CreateJobPostingController>(_Job(categories));
      await mount(
        tester,
        CompanyEditAccountPage(
          key: const ValueKey('one'),
          companyData: _company('one'),
        ),
        platform,
      );
      expect(
        card(tester, 'Delete company logo').imageUrl,
        contains('one-logo'),
      );
      expect(
        card(tester, 'Delete company banner').imageUrl,
        contains('one-banner'),
      );
      await tester.tap(find.byTooltip('Delete company banner'));
      await tester.pump();
      expect(card(tester, 'Delete company banner').imageUrl, isEmpty);
      expect(
        card(tester, 'Delete company logo').imageUrl,
        contains('one-logo'),
      );
      await mount(
        tester,
        CompanyEditAccountPage(
          key: const ValueKey('two'),
          companyData: _company('two'),
        ),
        platform,
      );
      expect(
        card(tester, 'Delete company logo').imageUrl,
        contains('two-logo'),
      );
      expect(
        card(tester, 'Delete company banner').imageUrl,
        contains('two-banner'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '$platform recruiter save submits explicit removals and keeps them pending on failure',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({'user_id': 'user'});
        final repo = _RecruiterRepo();
        Get.put<RecruiterController>(_Recruiter(repo));
        Get.put<LocationController>(_Location());
        await mount(
          tester,
          EditProfilePage(recruiterResponseModel: _recruiter('user')),
          platform,
        );
        await tester.tap(find.byTooltip('Delete profile photo'));
        await tester.tap(find.byTooltip('Delete banner'));
        await tester.pump();
        expect(repo.lastForm, isNull);
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(repo.lastForm, isNotNull);
        final fields = Map.fromEntries(repo.lastForm!.fields);
        expect(fields, containsPair('photo', ''));
        expect(fields, containsPair('banner', ''));
        expect(fields, containsPair('firstName', 'Jane'));
        expect(find.byType(EditProfilePage), findsOneWidget);
        expect(card(tester, 'Delete profile photo').imageUrl, isEmpty);
        expect(card(tester, 'Delete banner').imageUrl, isEmpty);
      },
    );

    testWidgets(
      '$platform company can save image removals without requiring replacement uploads',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({'user_id': 'user'});
        Get.put<RecruiterController>(_Recruiter());
        final repo = _CompanyRepo();
        Get.put<CompanyAccountController>(_Company(repo));
        final categories = Get.put<CategoryRepository>(_Categories());
        Get.put<CreateJobPostingController>(_Job(categories));
        await mount(
          tester,
          CompanyEditAccountPage(companyData: _company('company')),
          platform,
        );
        await tester.tap(find.byTooltip('Delete company logo'));
        await tester.tap(find.byTooltip('Delete company banner'));
        await tester.pump();
        expect(repo.lastForm, isNull);
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(repo.lastForm, isNotNull);
        final fields = Map.fromEntries(repo.lastForm!.fields);
        expect(fields, containsPair('clogo', ''));
        expect(fields, containsPair('banner', ''));
        expect(fields, containsPair('cname', 'Example'));
        expect(find.byType(CompanyEditAccountPage), findsOneWidget);
      },
    );

    testWidgets(
      '$platform basic candidate editor shows both images and keeps failed deletions',
      (tester) async {
        final api = _Api();
        final basic = Get.put<EditBasicProfileController>(_Basic(api));
        basic.populateData({
          '_id': 'resume',
          'photo': 'https://images.example.com/photo.jpg',
          'banner': 'https://images.example.com/banner.jpg',
        });
        await mount(tester, const EditBasicProfileScreen(), platform);
        expect(find.byTooltip('Delete profile photo'), findsOneWidget);
        expect(card(tester, 'Delete banner').imageUrl, contains('banner.jpg'));
        api.fail = true;
        await tester.tap(find.byTooltip('Delete banner'));
        await tester.pumpAndSettle();
        expect(basic.networkBannerUrl.value, contains('banner.jpg'));
        api.fail = false;
        await tester.tap(find.byTooltip('Delete banner'));
        await tester.pumpAndSettle();
        expect(basic.networkBannerUrl.value, isNull);
        expect(basic.networkPhotoUrl.value, contains('photo.jpg'));
        expect(api.deleted, everyElement(endsWith('/resume/image/banner')));
        await tester.tap(find.byTooltip('Delete profile photo'));
        await tester.pumpAndSettle();
        expect(basic.networkPhotoUrl.value, isNull);
        expect(api.deleted.last, endsWith('/resume/image/photo'));
        expect(basic.isDeletingImage.value, false);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      },
    );
  }

  test(
    'candidate editors replace stale local selections with the current profile images',
    () async {
      final full = EditCandidateProfileController();
      full.aboutMeQuillController = QuillController.basic();
      final basic = EditBasicProfileController(apiClient: _Api());
      final resume = CandidateResumeResponseModel.fromJson({
        'resume': {
          '_id': 'resume',
          'photo': 'saved-photo',
          'banner': 'saved-banner',
        },
      });
      media.nextImage = File('old-local.jpg');
      await full.pickPhoto();
      await full.pickBanner();
      await basic.pickPhoto();
      await basic.pickBanner();
      full.populateData(resume);
      basic.populateData(resume.resume);
      expect(full.photoPath.value, isNull);
      expect(full.bannerPath.value, isNull);
      expect(full.networkPhotoUrl.value, 'saved-photo');
      expect(full.networkBannerUrl.value, 'saved-banner');
      expect(basic.photoPath.value, isNull);
      expect(basic.bannerPath.value, isNull);
      expect(basic.networkPhotoUrl.value, 'saved-photo');
      expect(basic.networkBannerUrl.value, 'saved-banner');
      final empty = CandidateResumeResponseModel.fromJson({
        'resume': {'_id': 'other-resume'},
      });
      full.populateData(empty);
      basic.populateData(empty.resume);
      expect(full.networkPhotoUrl.value, isNull);
      expect(full.networkBannerUrl.value, isNull);
      expect(basic.networkPhotoUrl.value, isNull);
      expect(basic.networkBannerUrl.value, isNull);
      full.onClose();
      basic.onClose();
    },
  );

  test(
    'image controllers reset removals when loading another profile or choosing replacements',
    () async {
      final photo = ImageController();
      final banner = CompanyImageController();
      photo.loadExisting('old-photo');
      banner.loadExisting('old-banner');
      photo.removeImage();
      banner.removeImage();
      expect(photo.isRemoved.value, true);
      expect(banner.isRemoved.value, true);
      // Cancelling the picker keeps the deletion pending.
      await photo.pickImage(ImageSource.gallery);
      expect(photo.isRemoved.value, true);
      media.nextImage = File('replacement.jpg');
      await photo.pickImage(ImageSource.gallery);
      expect(photo.isRemoved.value, false);
      expect(photo.selectedImage.value, media.nextImage);
      expect(media.preset, MediaCropPreset.avatar);
      await banner.pickImage(ImageSource.gallery);
      expect(banner.isRemoved.value, false);
      expect(media.preset, MediaCropPreset.banner);
      photo.loadExisting('next-photo');
      banner.loadExisting('next-banner');
      expect(photo.selectedImage.value, isNull);
      expect(photo.existingImageUrl.value, 'next-photo');
      expect(banner.selectedImage.value, isNull);
      expect(banner.existingImageUrl.value, 'next-banner');
    },
  );

  test(
    'update payloads distinguish unchanged, removed, and replaced images',
    () async {
      RecruiterAccountInput recruiter({bool remove = false, File? file}) =>
          RecruiterAccountInput(
            userId: 'user',
            firstName: 'Jane',
            sureName: 'Doe',
            title: 'Recruiter',
            bio: 'About',
            country: 'Bangladesh',
            city: 'Dhaka',
            socialLinks: [],
            photo: file,
            removePhoto: remove,
            removeBanner: remove,
          );
      CompanyAccountInput company({bool remove = false, File? file}) =>
          CompanyAccountInput(
            userId: 'user',
            cname: 'Company',
            cemail: 'company@example.com',
            aboutUs: 'About',
            industry: 'Technology',
            country: 'Bangladesh',
            city: 'Dhaka',
            zipcode: '1207',
            service: [],
            employeesId: [],
            awardsAndHonors: [],
            socialLinks: [],
            clogo: file,
            removeLogo: remove,
            removeBanner: remove,
          );
      final unchangedRecruiter = RecruiterPayloadBuilder.buildUpdate(
        recruiter(),
      );
      final unchangedCompany = CompanyPayloadBuilder.build(company());
      expect(unchangedRecruiter.fields.containsKey('photo'), false);
      expect(unchangedRecruiter.fields.containsKey('banner'), false);
      expect(unchangedCompany.fields.containsKey('clogo'), false);
      expect(unchangedCompany.fields.containsKey('banner'), false);
      final removedRecruiter = await RecruiterPayloadBuilder.buildUpdate(
        recruiter(remove: true),
      ).toFormData();
      final removedCompany = await CompanyPayloadBuilder.build(
        company(remove: true),
      ).toFormData();
      expect(
        Map.fromEntries(removedRecruiter.fields),
        containsPair('photo', ''),
      );
      expect(
        Map.fromEntries(removedRecruiter.fields),
        containsPair('banner', ''),
      );
      expect(Map.fromEntries(removedCompany.fields), containsPair('clogo', ''));
      expect(
        Map.fromEntries(removedCompany.fields),
        containsPair('banner', ''),
      );
      final replacement = File('replacement.jpg');
      final replacedRecruiter = RecruiterPayloadBuilder.buildUpdate(
        recruiter(remove: true, file: replacement),
      );
      final replacedCompany = CompanyPayloadBuilder.build(
        company(remove: true, file: replacement),
      );
      expect(replacedRecruiter.fields.containsKey('photo'), false);
      expect(replacedRecruiter.files['photo'], [replacement]);
      expect(replacedCompany.fields.containsKey('clogo'), false);
      expect(replacedCompany.files['clogo'], [replacement]);
      expect(
        RecruiterPayloadBuilder.buildCreate(
          recruiter(remove: true),
        ).fields.containsKey('photo'),
        false,
      );
    },
  );
}
