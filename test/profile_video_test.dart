import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData;
import 'package:giveandtake/core/constants/contact_information.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/network/services/pitch_playback_service.dart';
import 'package:giveandtake/features/company/data/model/company_response_model.dart';
import 'package:giveandtake/features/company/data/model/single_Company_response_model.dart'
    as company;
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_account_controller.dart';
import 'package:giveandtake/features/recruiter_account/data/models/create_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/public_view_response_model.dart'
    as recruiter;
import 'package:giveandtake/features/recruiter_account/domain/repo/repo.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/recruiter_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/upload_elevator_pitch.dart';

class _AuthStorage implements AuthStorageService {
  @override
  Future<String?> getUserId() async => 'profile-owner';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CompanyRepository implements CompanyRepository {
  FormData? submitted;

  @override
  NetworkResult<CompanyResponseModel> createCompany(FormData formData) async {
    submitted = formData;
    return const Left(ServerFailure(message: 'Test response', statusCode: 400));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecruiterRepository implements Repo {
  FormData? submitted;
  final submittedRequest = StateError('Profile request captured');

  @override
  NetworkResult<CreateRecruiterResponseModel> createRecruiter(
    FormData formData,
  ) async {
    submitted = formData;
    throw submittedRequest;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecruiterController extends RecruiterController {
  _RecruiterController(super.repo, super.authStorageService);

  @override
  // Supply test data directly and avoid network requests on registration.
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a company and recruiter can submit without uploading a pitch',
    () async {
      final images = await Directory.systemTemp.createTemp('evpitch-test-');
      addTearDown(() => images.delete(recursive: true));
      addTearDown(() => Get.reset());
      final image = await File('${images.path}/profile.png').writeAsBytes([0]);
      final storage = _AuthStorage();
      final recruiterRepo = _RecruiterRepository();
      final recruiterController = Get.put<RecruiterController>(
        _RecruiterController(recruiterRepo, storage),
      );
      final companyRepo = _CompanyRepository();
      final companyController = CompanyAccountController(companyRepo, storage);

      Future<void> submitCompany() => companyController.createCompanyScreen(
        image,
        image,
        'Example Company',
        'Bangladesh',
        'Dhaka',
        '1205',
        'company@example.com',
        'A company that hires developers.',
        'Technology',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
        '',
      );
      Future<void> submitRecruiter() =>
          recruiterController.createRecruiterScreen(
            image,
            image,
            'I recruit developers.',
            'Alex',
            'Smith',
            'recruiter@example.com',
            '',
            'Recruiter',
            'Bangladesh',
            'Dhaka',
            '1205',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
          );

      recruiterController.isVideoUploading.value = true;
      await submitCompany();
      await submitRecruiter();
      expect(companyRepo.submitted, isNull);
      expect(recruiterRepo.submitted, isNull);

      recruiterController.isVideoUploading.value = false;
      expect(recruiterController.successVideoUploaded.value, isFalse);
      await submitCompany();
      await expectLater(
        submitRecruiter(),
        throwsA(same(recruiterRepo.submittedRequest)),
      );
      expect(companyRepo.submitted!.files.map((entry) => entry.key), [
        'clogo',
        'banner',
      ]);
      expect(recruiterRepo.submitted!.files.map((entry) => entry.key), [
        'photo',
        'banner',
      ]);
    },
  );

  test(
    'public playback requires an active, ready pitch with an HLS source',
    () {
      String? stream({
        String? id = 'pitch123',
        String? status = 'active',
        String? state = 'ready',
        String? hls = '/video/master.m3u8',
      }) => PitchPlaybackService.profileStreamUrl(
        id: id,
        status: status,
        processingState: state,
        hlsUrl: hls,
      );

      for (final state in [
        null,
        'pending',
        'uploaded',
        'queued',
        'processing',
        'failed',
      ]) {
        expect(stream(state: state), isNull, reason: 'state: $state');
      }
      expect(stream(id: null), isNull);
      expect(stream(id: ' '), isNull);
      expect(stream(hls: null), isNull);
      expect(stream(hls: ' '), isNull);
      expect(stream(status: 'deactivate'), isNull);
      expect(
        Uri.parse(stream()!).path,
        endsWith('/elevator-pitch/stream/pitch123'),
      );
    },
  );

  test('abandoned pitch payloads parse without video metadata', () {
    final json = <String, dynamic>{
      '_id': 'pending-pitch',
      'userId': 'profile-owner',
      'status': 'deactivate',
      'processing': {'state': 'pending'},
      'createdAt': '2026-11-25T00:00:00Z',
      'updatedAt': '2026-11-25T00:00:00Z',
    };
    final companyPitch = company.ElevatorPitch.fromJson(json);
    final recruiterPitch = recruiter.ElevatorPitch.fromJson(json);
    expect(companyPitch.processing.state, 'pending');
    expect(recruiterPitch.processing.state, 'pending');
    expect(companyPitch.video.hlsUrl, isNull);
    expect(recruiterPitch.video.hlsUrl, isNull);
  });

  test('MP4 and iPhone MOV use their own upload content types', () {
    expect(ElevatorPitchController.videoContentType('intro.mp4'), 'video/mp4');
    expect(
      ElevatorPitchController.videoContentType('IMG_1234.MOV'),
      'video/quicktime',
    );
    expect(ElevatorPitchController.videoContentType('intro.pdf'), isNull);
  });

  test('the shared home screen contact address is client support', () {
    expect(ContactInformation.email, 'clientsupport@evpitch.com');
  });
}
