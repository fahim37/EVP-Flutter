import 'package:giveandtake/core/utils/website_link.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'dart:developer' as DPrint;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/company/presentation/screen/manage_job_req_screen.dart';
import 'package:giveandtake/features/recruiter_account/data/models/archieve_job_request_model.dart'
    hide ApplicationRequirement, CustomQuestion;
import 'package:giveandtake/features/recruiter_account/data/models/connect_company_request_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/follow_request_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_category_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_company_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_currency_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_single_job_response_model.dart'
    hide ApplicationRequirement, CustomQuestion;
import 'package:giveandtake/features/recruiter_account/data/models/job_update_request_model.dart'
    hide ApplicationRequirement, CustomQuestion;
import 'package:giveandtake/features/recruiter_account/data/models/leave_company_request_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/public_view_response_model.dart';
import 'package:giveandtake/features/recruiter_account/domain/repo/repo.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/upload_elevator_pitch.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/recruiter_page.dart';
import 'package:giveandtake/core/contracts/web/recruiter_company_contract.dart';
import '../../../../core/base/base_controller.dart';
import '../../../../core/network/services/secure_store_services.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../data/models/current_password_update_request_model.dart';
import '../../data/models/get_job_response_model.dart'
    hide ApplicationRequirement, CustomQuestion;
import '../../data/models/get_recruiter_response_model.dart';
import '../../data/models/job_create_request_model.dart';
import '../models/job_model.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../elevator/data/models/upload_video_request_model.dart';
import '../../../elevator/data/models/upload_video_response_model.dart';

import '../widgets/populate_for_single_job_edit.dart';
import 'job_controller/career_stage_controller.dart';
import 'job_controller/employment_type_controller.dart';
import 'job_controller/experience_level_controller.dart';
import 'job_controller/location_type_controller.dart';

class RecruiterController extends BaseController {
  final AuthStorageService _authStorageService;
  bool _isLoggingOut = false;

  final Repo _recruiterRepo;
  var isSkipLoading = false.obs;
  var isContinueLoading = false.obs;

  // inside RecruiterController class
  final RxString searchText = ''.obs;

  final companies = <GetCompanyResponseModel>[].obs;

  final publicView = Rx<RecruiterPublicViewResponseModel?>(null);
  final isPublicViewLoading = false.obs;
  final publicViewError = ''.obs;

  // In RecruiterController
  final JobFormController jobFormController = Get.put(JobFormController());
  RxString? companySearchQuery;

  // Add this line in RecruiterController
  final archiveLoadingMap = <String, bool>{}.obs;

  final category = <Category>[].obs;
  final currency = <GetCurrencyResponseModel>[].obs;

  // final selectedCompany = Rxn<GetCompanyResponseModel>();
  final selectedCompany = RxnString();

  final yourJobList = <YourJobResponseModel>[].obs;
  final Rxn<GetSingleJobResponseModel> singleJob =
      Rxn<GetSingleJobResponseModel>();

  var archiveJobs = <JobModel>[].obs;

  RecruiterController(this._recruiterRepo, this._authStorageService);

  /// Returns true only when a real, populated recruiter profile exists for the
  /// stored user. Used by app-launch / login / drawer routing to decide
  /// form-vs-dashboard. A 404 (no account) or an empty/partial payload -> false.
  ///
  /// This replaces the previous, structurally-broken check that inspected
  /// `res.data['message']` (always null in the success branch), which caused a
  /// profile-less user to be routed to the dashboard ("No recruiter data found")
  /// on cold relaunch.
  Future<bool> hasRecruiterProfile() async {
    final userId = await _authStorageService.getUserId();
    if (userId == null || userId.isEmpty) return false;
    final result = await ApiClient().get(
      ApiConstants.recruiter.fetchRecruiterInfo(userId),
      fromJsonT: (json) =>
          json is Map<String, dynamic> ? json : <String, dynamic>{},
    );
    return result.fold(
      (_) => false, // 404 / failure -> no profile yet
      (res) {
        final data = res.data;
        return data.isNotEmpty &&
            ((data['_id'] ?? data['id']) != null) &&
            (data['firstName'] as String? ?? '').trim().isNotEmpty;
      },
    );
  }

  final Rxn<FetchRecruiterResponseModel> userInfo =
      Rxn<FetchRecruiterResponseModel>();

  final RxString uploadedVideoPath = ''.obs;
  final RxBool successVideoUploaded = false.obs;

  final EmploymentTypeController employeeController = Get.put(
    EmploymentTypeController(),
  );
  final ExperienceLevelController experienceLevelController = Get.put(
    ExperienceLevelController(),
  );
  final LocationTypeController locationTypeController = Get.put(
    LocationTypeController(),
  );
  final CareerStageController careerStageController = Get.put(
    CareerStageController(),
  );

  final RxBool isVideoUploading = false.obs;

  /// How much of the video has been sent, from 0 to 1.
  final RxDouble videoUploadProgress = 0.0.obs;

  /// Why the last video upload was rejected (e.g. the video is too long);
  /// the upload screen shows it with a button to pick a different video.
  final RxnString videoUploadError = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchCompany(); //Fetch when controller is created
    _fetchProfileIfLoggedIn();
    fetchCategory();
    fetchCurrency();

    // getJob();
  }

  Future<void> _fetchProfileIfLoggedIn() async {
    final role = (await _authStorageService.getUserRole())
        ?.trim()
        .toLowerCase();
    if (role != 'recruiter') return;

    final userId = await _authStorageService.getUserId();
    if (userId != null && userId.isNotEmpty) {
      await fetchProfile();
    }
  }

  Future<void> fetchCompany() async {
    setLoading(true);
    setError('');

    final result = await _recruiterRepo.fetchCompany();

    result.fold(
      (fail) {
        setError(fail.message);
        setLoading(false);
      },
      (success) {
        companies.value = success.data;
        setLoading(false);
      },
    );
  }

  Future<void> fetchCategory() async {
    setLoading(true);
    setError('');

    final result = await _recruiterRepo.fetchCategory();

    result.fold(
      (fail) {
        setError(fail.message);
        setLoading(false);
        Get.snackbar(
          'Error',
          fail.message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      },
      (success) {
        category.value = success.data.category;
        setLoading(false);
      },
    );
  }

  Future<void> fetchCurrency() async {
    setLoading(true);
    setError('');

    final result = await _recruiterRepo.fetchCurrency();

    result.fold(
      (fail) {
        setError(fail.message);
        setLoading(false);
      },
      (success) {
        // success.data is already a List<GetCurrencyResponseModel>
        currency.value = success.data;

        setLoading(false);
      },
    );
  }

  Future createJobPost(
    final String title,
    final String description,
    final String location,
    final int vacancy,
    final String experience,
    final String expirationDateDays,
    final String jobCategoryId,
    final String name,
    final String role,
    final String compensation,
    final List<ApplicationRequirement> applicationRequirement,
    final List<CustomQuestion> customQuestion,
    final String employementType,
    final String websiteUrl,
    final String publishDate,
    final String careerStage,
    final String locationType,
    final String website_Url,
  ) async {
    final validationError =
        FormValidation.amount(compensation) ??
        FormValidation.job(
          title: title,
          vacancy: vacancy,
          category: jobCategoryId,
          role: role,
          compensation: compensation,
          website: website_Url.isNotEmpty ? website_Url : websiteUrl,
          questions: customQuestion.map((q) => q.question ?? '').toList(),
        );
    if (validationError != null) {
      setError(validationError);
      setLoading(false);
      Get.snackbar('Validation Error', validationError);
      return;
    }

    setLoading(true);
    setError("");

    final userId = await _authStorageService.getUserId();
    if (userId == null || userId.isEmpty) {
      setError('User ID not found. Please log in again.');
      Get.snackbar('Error', 'User ID not found. Please log in again.');
      setLoading(false);
      return;
    }
    final request = JobPostRequestModel(
      userId: userId,
      title: title,
      description: description,
      location: location,
      vacancy: vacancy,
      experience: experience,
      expirationDateDays: expirationDateDays,
      jobCategoryId: jobCategoryId,
      name: name,
      role: role,
      compensation: compensation,
      applicationRequirement: applicationRequirement,
      customQuestion: customQuestion,
      employementType: employementType,
      websiteUrl: website_Url.isNotEmpty ? website_Url : websiteUrl,
      publishDate: publishDate,
      careerStage: careerStage,
      locationType: locationType,
    );

    final result = await _recruiterRepo.createNewJobPost(request);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("create job success result : ${fail.message}");
        setLoading(false);
      },
      (success) async {
        DPrint.log("create job success result : ${success.message}");
        final userRole = await _authStorageService.getUserRole();
        if (userRole == 'recruiter') {
          Get.to(() => RecruiterPageScreen());
        } else {
          Get.to(() => ManageJobPostScreen());
        }
        setLoading(false);
      },
    );
  }

  Future<bool> updateSingleJob({
    required UpdateJobRequest request,
    required String jobId,
    bool closeOnSuccess = true,
  }) async {
    setLoading(true);
    setError("");

    // ADD THIS PRINT
    print("SENDING TO BACKEND → companyUrl = '${request.website_Url}'");
    print("FULL JSON BEING SENT → ${request.toJson()}");
    final result = await _recruiterRepo.singleJobUpdate(request, jobId);

    return result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("Update job failed: ${fail.message}");
        setLoading(false);
        Get.snackbar('Unable to save job', fail.message);
        return false;
      },
      (success) {
        DPrint.log("Update job success: ${success.message}");
        // if your repo returns updated job
        DPrint.log(success.data.website_Url);
        DPrint.log("FULL JSON BEING SENT → ${request.toJson()}");

        if (closeOnSuccess) Get.back();
        setLoading(false);
        Get.snackbar(
          'Pending approval',
          'Changes saved. Admin will review the job.',
        );
        return true;
      },
    );
  }

  Future<void> updateArchieveJob({
    required ArchieveJobRequestModel request,
    required String jobId,
  }) async {
    final result = await _recruiterRepo.archieveJobUpdate(request, jobId);

    result.fold(
      (fail) {
        DPrint.log("Archive job failed: ${fail.message}");
        // you can show snackbar here if you want
      },
      (success) {
        DPrint.log("Archive job success: ${success.message}");

        // THIS IS THE IMPORTANT PART
        final index = yourJobList.indexWhere((j) => j.id == jobId);
        if (index != -1) {
          // Update the field directly on the existing model
          yourJobList[index].arcrivedJob = request.arcrivedJob!;
          yourJobList[index] = yourJobList[index];
          // Tell GetX the list changed → UI updates immediately
          //yourJobList.refresh();
        }

        // Optional: refresh whole list from server (safe fallback)
        // getJob();
      },
    );
  }

  Future connectCompany(final String companyId) async {
    setLoading(true);
    setError("");

    final request = ConnectCompanyRequest(companyId: companyId);
    final result = await _recruiterRepo.connectCompany(request);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("connect company failed: ${fail.message}");
        Get.snackbar('Error', fail.message);
        setLoading(false);
      },
      (success) async {
        DPrint.log("connect company success result : ${success.message}");
        await fetchProfile();
        Get.back();
        setLoading(false);
      },
    );
  }

  Future leaveCompany(
    String cname,
    String aboutUs,
    String industry,
    String country,
    String city,
    String zipcode,
    String cemail,
    String clogo,
    String banner,
    String slug,
    List<String> employeesId,
    List<SocialLinkRequest> sLink,
    List<String> service,
  ) async {
    setLoading(true);
    setError("");

    final request = LeaveCompanyRequestModel(
      cname: cname,
      aboutUs: aboutUs,
      industry: industry,
      country: country,
      city: city,
      zipcode: zipcode,
      cemail: cemail,
      clogo: clogo,
      banner: banner,
      slug: slug,
      employeesId: employeesId,
      sLink: sLink,
      service: service,
    );
    final result = await _recruiterRepo.leaveCompany(request);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("leave company failed: ${fail.message}");
        Get.snackbar('Error', fail.message);
        setLoading(false);
      },
      (success) async {
        DPrint.log("leave company success result : ${success.message}");
        await fetchProfile();
        Get.back();
        setLoading(false);
      },
    );
  }

  Future getJob() async {
    //setLoading(true);
    setError("");

    final result = await _recruiterRepo.yourJob();

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("your job fetch failed result : ${fail.message}");
        //setLoading(false);
      },
      (success) {
        DPrint.log("your job fetch success result : ${success.message}");
        yourJobList.value = success.data;
        //setLoading(false);
      },
    );
  }

  Future getSingleJob(String jobId) async {
    setLoading(true);
    setError("");

    final result = await _recruiterRepo.singleJob(jobId);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("your job fetch failed result : ${fail.message}");
        setLoading(false);
      },
      (success) {
        DPrint.log("your job fetch success result : ${success.message}");

        singleJob.value = success.data;
        employeeController.selectedEmploymentType.value = employeeController
            .getDisplayName(singleJob.value?.employementType ?? '');

        // 2. Experience Level (field: experience → "Entry Level", "Senior Level", etc.)
        final rawExperience = singleJob.value?.experience?.trim() ?? '';
        experienceLevelController.selectedExperienceLevel.value =
            experienceLevelController.experienceLevels.contains(rawExperience)
            ? rawExperience
            : 'Mid Level'; // fallback

        locationTypeController.selectedLocationType.value =
            locationTypeController.getDisplayName(
              singleJob.value?.locationType ?? '',
            );

        careerStageController.selectedCareerStage.value = careerStageController
            .getDisplayName(singleJob.value?.careerStage ?? '');

        print("=== DEBUG DROPDOWNS ===");
        print("Raw experience from API: '${singleJob.value?.experience}'");
        print("Raw careerStage from API: '${singleJob.value?.careerStage}'");

        //print("Experience display name: '${experienceLevelController.getDisplayName(singleJob.value?.experience ?? '')}'");
        print(
          "CareerStage display name: '${careerStageController.getDisplayName(singleJob.value?.careerStage ?? '')}'",
        );

        print(
          "Selected Experience: ${experienceLevelController.selectedExperienceLevel.value}",
        );
        print(
          "Selected CareerStage: ${careerStageController.selectedCareerStage.value}",
        );

        setLoading(false);
      },
    );
  }

  Future<bool> follow(final String recruiterId, final String userId) async {
    setLoading(true);
    setError("");

    final request = FollowRequestModel(
      recruiterId: recruiterId,
      userId: userId,
    );
    final result = await _recruiterRepo.follow(request);

    return result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("Follow success result : ${fail.message}");
        setLoading(false);
        Get.snackbar('Follow failed', fail.message);
        return false;
      },
      (success) {
        DPrint.log("Follow success result : ${success.message}");
        setLoading(false);
        Get.snackbar('Followed', success.message);
        return true;
      },
    );
  }

  Future<String?> uploadVideo(
    ElevatorPitchController elevatorPitchController,
  ) async {
    if (isVideoUploading.value) return null;

    final videoPath = elevatorPitchController.selectedVideoPath.value;

    //Check if video is selected
    if (videoPath.isEmpty) {
      setError('Please select a video first.');
      return null;
    }

    final file = File(videoPath);
    if (!file.existsSync()) {
      Get.snackbar('Error', 'Selected video file not found.');
      return null;
    }

    final fileName = path.basename(file.path);
    final fileType = ElevatorPitchController.videoContentType(fileName);
    if (fileType == null) {
      Get.snackbar(
        'Unsupported video',
        'Choose a supported video, such as MP4 or MOV.',
      );
      return null;
    }

    isVideoUploading.value = true;
    videoUploadProgress.value = 0;
    setError('');
    videoUploadError.value = null;
    String? uploadError;
    try {
      final userId = await _authStorageService.getUserId();
      if (userId == null || userId.isEmpty) {
        Get.snackbar('Error', 'User ID not found. Please log in again.');
        return null;
      }

      final apiClient = ApiClient();
      final fileSize = await file.length();

      final requestModel = UploadVideoRequestModel(
        fileName: fileName,
        fileType: fileType,
        fileSize: fileSize,
      );

      DPrint.log('🔄 Requesting upload URL from server...');
      final urlResult = await apiClient.post(
        ApiConstants.elevatorPitchVideo.uploadVideo(userId),
        data: requestModel.toJson(),
        fromJsonT: (json) => UploadVideoResponseModel.fromJson(json),
      );

      UploadVideoResponseModel? uploadResponse;
      urlResult.fold(
        (fail) {
          uploadError = fail.message;
          DPrint.log('❌ Failed to get upload URL: ${fail.message}');
          throw Exception('Failed to get upload URL: ${fail.message}');
        },
        (success) {
          uploadResponse = success.data;
          DPrint.log('✅ Received upload URL');
        },
      );

      if (uploadResponse == null) {
        throw Exception('Upload URL not received');
      }

      DPrint.log('⬆️  Uploading video to storage...');
      final dio = Dio();
      final uploadToStorageResponse = await dio.put(
        uploadResponse!.uploadUrl,
        data: file.openRead(),
        onSendProgress: (sent, _) {
          if (fileSize > 0) {
            videoUploadProgress.value = (sent / fileSize).clamp(0.0, 1.0);
          }
        },
        options: Options(
          headers: {
            'Content-Type': fileType,
            'Content-Length': fileSize.toString(),
          },
          validateStatus: (status) => status != null && status < 400,
        ),
      );

      if (uploadToStorageResponse.statusCode == 200 ||
          uploadToStorageResponse.statusCode == 201 ||
          uploadToStorageResponse.statusCode == 204) {
        DPrint.log('✅ Video uploaded successfully to storage');

        // Confirm video upload completion
        DPrint.log('🔄 Confirming video upload with server...');

        final completeUrl = ApiConstants.elevatorPitchVideo.completeVideoUpload(
          userId,
        );
        final completeData = {
          'fileKey': uploadResponse!.key,
          'fileName': fileName,
          'fileSize': fileSize,
        };

        final completeResult = await apiClient.post(
          completeUrl,
          data: completeData,
          fromJsonT: (json) => json as Map<String, dynamic>,
        );

        bool completeSuccess = false;
        String completeError = '';
        completeResult.fold(
          (fail) {
            DPrint.log(
              '⚠️ Warning: Failed to confirm video completion: ${fail.message}',
            );
            completeError = fail.message;
          },
          (success) {
            DPrint.log('✅ Video completion confirmed successfully');
            completeSuccess = true;
          },
        );

        if (!completeSuccess) {
          uploadError = completeError;
          throw Exception(completeError);
        }

        uploadedVideoPath.value = videoPath;
        successVideoUploaded.value = true;
        videoUploadError.value = null;
        DPrint.log('Upload video success');
        Get.snackbar(
          backgroundColor: Colors.green,
          colorText: Colors.white,
          'Success',
          'Upload complete. Your video is being processed.',
        );
        // A profile does not exist yet on the create-account screen. Only
        // refresh when this upload was launched from an existing profile.
        if (userInfo.value != null) {
          await Future.delayed(const Duration(milliseconds: 500));
          try {
            await fetchProfile();
          } catch (e) {
            DPrint.log('Error refreshing profile: $e');
          }
        }

        return videoPath;
      } else {
        throw Exception(
          'Failed to upload video to storage. Status: ${uploadToStorageResponse.statusCode}',
        );
      }
    } catch (e) {
      DPrint.log('Error uploading video: $e');
      final message = uploadError?.isNotEmpty == true
          ? uploadError!
          : 'Unable to upload video. Try again or save your profile without it.';
      videoUploadError.value = message;
      Get.snackbar(
        backgroundColor: Colors.red,
        colorText: Colors.white,
        'Failed',
        message,
      );
      return null;
    } finally {
      isVideoUploading.value = false;
    }
  }

  Future<bool> deleteElevatorVideo() async {
    if (isVideoUploading.value) return false;

    isVideoUploading.value = true;
    try {
      final userId = await _authStorageService.getUserId();
      if (userId == null || userId.isEmpty) {
        Get.snackbar('Error', 'User ID not found.');
        return false;
      }

      final deleteResult = await _recruiterRepo.deleteVideo(userId);
      String? failureMessage;
      final deleted = deleteResult.fold((fail) {
        failureMessage = fail.message;
        return fail.statusCode == 404;
      }, (_) => true);

      // Older API deployments return 404 when the pitch is already absent.
      // That is still the desired result for a DELETE, so reconcile local state
      // instead of presenting a false failure.
      if (!deleted) {
        Get.snackbar(
          'Error',
          'Could not delete video: ${failureMessage ?? 'Unknown error'}',
        );
        return false;
      }

      uploadedVideoPath.value = '';
      successVideoUploaded.value = false;
      await fetchProfile();
      Get.snackbar('Success', 'Video deleted successfully');
      return true;
    } catch (e) {
      Get.snackbar('Error', 'Something went wrong: $e');
      return false;
    } finally {
      isVideoUploading.value = false;
    }
  }

  Future<void> createRecruiterScreen(
    File banner,
    File recruiterLogo,
    String description,
    String firstName,
    String surname,
    String emailAddress,
    String phoneNumber,
    String title,
    String country,
    String city,
    String zipCode,
    String linkedIn,
    String twitter,
    String upwork,
    String facebook,
    String tiktok,
    String instagram,
    String fiverr,
    String company,
  ) async {
    if (isVideoUploading.value) return;

    final validationError = FormValidation.recruiter(
      firstName: firstName,
      surname: surname,
      title: title,
      country: country,
      bio: description,
      socialUrls: [
        linkedIn,
        twitter,
        upwork,
        facebook,
        tiktok,
        instagram,
        fiverr,
        company,
      ],
      emailAddress: emailAddress,
    );
    if (validationError != null) {
      setError(validationError);
      setLoading(false);
      Get.snackbar('Validation Error', validationError);
      return;
    }

    setLoading(true);
    setError('');

    final selectedCompanyId = selectedCompany.value?.trim();

    final userId = await _authStorageService
        .getUserId(); // get logged-in userId
    DPrint.log('UserId: $userId');
    if (userId == null || userId.isEmpty) {
      setError('User ID not found. Please log in again.');
      Get.snackbar('Error', 'User ID not found. Please log in again.');
      setLoading(false);
      return;
    }

    final payload = RecruiterPayloadBuilder.buildCreate(
      RecruiterAccountInput(
        userId: userId,
        firstName: firstName,
        sureName: surname,
        title: title,
        bio: description,
        country: country,
        city: city,
        zipCode: zipCode,
        emailAddress: emailAddress,
        phoneNumber: phoneNumber,
        // Company membership requires approval. Create the recruiter first,
        // then submit the selection through the dedicated connection endpoint.
        companyId: null,
        socialLinks: _buildRecruiterLinks(
          linkedIn: linkedIn,
          twitter: twitter,
          upwork: upwork,
          facebook: facebook,
          tiktok: tiktok,
          instagram: instagram,
          fiverr: fiverr,
          company: company,
        ),
        photo: recruiterLogo,
        banner: banner,
      ),
    );
    final formRequest = await payload.toFormData();

    final result = await _recruiterRepo.createRecruiter(formRequest);

    await result.fold<Future<void>>(
      (fail) async {
        setError(fail.message);
        DPrint.log('Create Recruiter: ${fail.message}');
        setLoading(false);
        Get.snackbar('Error', fail.message);
      },
      (success) async {
        DPrint.log('Create Recruiter: ${success.message}');

        String? companyConnectionError;
        if (selectedCompanyId != null && selectedCompanyId.isNotEmpty) {
          final connectionResult = await _recruiterRepo.connectCompany(
            ConnectCompanyRequest(companyId: selectedCompanyId),
          );
          connectionResult.fold(
            (fail) {
              companyConnectionError = fail.message;
              DPrint.log(
                'Recruiter created, company request failed: ${fail.message}',
              );
            },
            (connectionSuccess) {
              DPrint.log(
                'Company connection request: ${connectionSuccess.message}',
              );
            },
          );
        }

        await fetchProfile();
        selectedCompany.value = null;
        Get.offAll(RecruiterPageScreen());
        setLoading(false);

        if (companyConnectionError != null) {
          Get.snackbar(
            'Recruiter account created',
            'The profile was created, but the company request failed: '
                '$companyConnectionError',
          );
        } else {
          Get.snackbar('Success', success.message);
        }
      },
    );
  }

  Future<void> fetchProfile() async {
    setLoading(true);
    setError("");

    final userId = await _authStorageService.getUserId();
    DPrint.log('UserId: $userId');
    if (userId == null || userId.isEmpty) {
      setError('User ID not found. Please log in again.');
      Get.snackbar('Error', 'User ID not found. Please log in again.');
      setLoading(false);
      return;
    }

    final result = await _recruiterRepo.fetchRecruiterInfo(userId);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log('data fetch failed: ${fail.message}');
        setLoading(false);
      },
      (success) {
        userInfo.value = success.data;

        setLoading(false);
      },
    );
  }

  Future<void> updateRecruiter(
    File? banner,
    File? recruiterLogo,
    String description,
    String firstName,
    String surname,
    String title,
    String country,
    String city,
    String linkedIn,
    String twitter,
    String upwork,
    String facebook,
    String tiktok,
    String instagram,
    String fiverr,
    String company, {
    bool removePhoto = false,
    bool removeBanner = false,
  }) async {
    if (isVideoUploading.value) {
      const message = 'Please wait for your video to finish uploading.';
      setError(message);
      Get.snackbar('Video uploading', message);
      return;
    }

    final validationError = FormValidation.recruiter(
      firstName: firstName,
      surname: surname,
      title: title,
      country: country,
      bio: description,
      socialUrls: [
        linkedIn,
        twitter,
        upwork,
        facebook,
        tiktok,
        instagram,
        fiverr,
        company,
      ],
    );
    if (validationError != null) {
      setError(validationError);
      setLoading(false);
      Get.snackbar('Validation Error', validationError);
      return;
    }

    setLoading(true);
    setError("");

    final userId = await _authStorageService.getUserId();
    DPrint.log('UserId: $userId');

    if (userId == null || userId.isEmpty) {
      setError('User ID not found. Please log in again.');
      Get.snackbar('Error', 'User ID not found. Please log in again.');
      setLoading(false);
      return;
    }

    final payload = RecruiterPayloadBuilder.buildUpdate(
      RecruiterAccountInput(
        userId: userId,
        firstName: firstName,
        sureName: surname,
        title: title,
        bio: description,
        country: country,
        city: city,
        companyId: selectedCompany.value,
        socialLinks: _buildRecruiterLinks(
          linkedIn: linkedIn,
          twitter: twitter,
          upwork: upwork,
          facebook: facebook,
          tiktok: tiktok,
          instagram: instagram,
          fiverr: fiverr,
          company: company,
        ),
        photo: recruiterLogo,
        banner: banner,
        removePhoto: removePhoto,
        removeBanner: removeBanner,
      ),
    );
    final formRequest = await payload.toFormData();

    final result = await _recruiterRepo.updateRecruiter(userId, formRequest);

    final failure = result.fold<String?>((fail) => fail.message, (_) => null);
    if (failure != null) {
      setError(failure);
      DPrint.log('Update Recruiter: $failure');
      setLoading(false);
      return;
    }

    // The page that opened the editor is still there and shows userInfo, so
    // refresh that instead of opening another copy of the profile.
    await fetchProfile();
    setError('');
    Get.snackbar('Success', 'Profile updated successfully.');
  }

  Future<void> fetchArchiveJobs() async {
    try {
      isLoading.value = true;
      //final jobs = await _repo.getArchivedJobs();
      //archiveJobs.assignAll(jobs);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final request = UpdatePasswordRequestModel(
      newPassword: newPassword,
      currentPassword: oldPassword,
    );
    final result = await _recruiterRepo.changePass(request);

    result.fold(
      (fail) {
        setError(fail.message);
        DPrint.log("change pass success result : ${fail.message}");
        setLoading(false);
      },
      (success) {
        DPrint.log("change pass success result : ${success.message}");
        Get.to(() => RecruiterPageScreen());
        setLoading(false);
      },
    );
  }

  Future<void> recruiterPublicView(String slug) async {
    isPublicViewLoading.value = true;
    publicViewError.value = '';
    publicView.value = null;

    final result = await _recruiterRepo.recruiterPublicView(slug);

    result.fold(
      (fail) {
        publicViewError.value = fail.message;
        DPrint.log('data fetch failed: ${fail.message}');
      },
      (success) {
        DPrint.log('data fetch successfully: ${success.message}');
        publicView.value = success.data;
      },
    );
    isPublicViewLoading.value = false;
  }

  void viewJobDetails(String id) {
    // navigate to details page
  }

  void copyJobLink(String id) {
    // implement clipboard copy
  }

  void unarchiveJob(String id) async {
    // call API to remove from archive, then refresh
    //await _recruiterRepo.unarchiveJob(id);
    fetchArchiveJobs();
  }

  Future<void> logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      await _authStorageService.clearAuthData();
      final secureStore = SecureStoreServices();
      await secureStore.deleteData('password');

      Get.offAll(() => LoginScreen());
    } finally {
      _isLoggingOut = false;
    }
  }

  List<WebSocialLinkInput> _buildRecruiterLinks({
    required String linkedIn,
    required String twitter,
    required String upwork,
    required String facebook,
    required String tiktok,
    required String instagram,
    required String fiverr,
    required String company,
  }) {
    final links = <WebSocialLinkInput>[];

    void add(String label, String url) {
      final trimmed = url.trim();
      if (trimmed.isEmpty) return;
      links.add(WebSocialLinkInput(label: label, url: trimmed));
    }

    add('LinkedIn', linkedIn);
    add('Twitter', twitter);
    add('Upwork', upwork);
    add('Facebook', facebook);
    add('TikTok', tiktok);
    add('Instagram', instagram);
    add('Fiverr', fiverr);
    add(websiteLinkLabel, company);

    return links;
  }
}
