import 'dart:async';
import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/data/models/job_application_request.dart';
import 'package:giveandtake/features/job_listing/data/models/job_application_response.dart';
import 'package:giveandtake/features/job_listing/domain/job_availability.dart';
import 'package:giveandtake/features/job_listing/domain/repo/job_listing_repository.dart';
import 'package:giveandtake/features/job_listing/domain/repo/user_profile_repository.dart';
import 'package:giveandtake/features/job_listing/domain/repositories/job_application_repository.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_job_details_usecase.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_user_profile_usecase.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/submit_job_application_usecase.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/job_application_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/controllers/applied_job_status_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/controllers/job_details_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/screens/job_details_screen.dart';
import 'package:giveandtake/features/job_listing/presentation/screens/job_link_screen.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/job_card.dart';

Map<String, dynamic> liveJob() => {
  '_id': 'job-1',
  'title': 'OSP Supervisor',
  'description': '<p>Job information</p>',
  'status': 'active',
  'displayStatus': 'published',
  'canApply': true,
  'adminApprove': true,
  'jobApprove': 'approved',
  'arcrivedJob': false,
  'publishDate': '2026-05-19T12:00:00Z',
  'deadline': '2099-06-18T12:00:00Z',
  'createdAt': '2026-05-19T12:00:00Z',
  'updatedAt': '2026-10-09T12:00:00Z',
  'customQuestion': [],
  'applicationRequirement': [],
};

class _Jobs implements JobListingRepository {
  Map<String, dynamic> job;
  bool fail = false;
  int reads = 0;
  String? lastId;
  _Jobs(this.job);
  @override
  NetworkResult<JobModel> getJobDetails(String id) async {
    reads++;
    lastId = id;
    if (fail) return const Left(ConnectionFailure(message: 'Offline'));
    return Right(
      ServerSuccess(
        data: JobModel.fromJson(job),
        message: 'OK',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Applied extends GetxController implements AppliedJobStatusController {
  @override
  final appliedJobIds = <String>[].obs;
  @override
  final isLoading = false.obs;
  @override
  bool isApplied(String? id) => appliedJobIds.contains(id);
  @override
  Future<void> refresh() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Applications implements JobApplicationRepository {
  int submissions = 0;
  int uploads = 0;
  JobApplicationRequest? lastRequest;
  @override
  NetworkResult<JobApplicationResponse> submitApplication(
    JobApplicationRequest request,
  ) async {
    submissions++;
    lastRequest = request;
    // A controlled server response keeps the test on the form instead of navigating to history.
    return const Left(ServerFailure(message: 'Test response', statusCode: 400));
  }

  @override
  NetworkResult<String> uploadResume({
    required File file,
    required String userId,
  }) async {
    uploads++;
    return const Right(
      ServerSuccess(data: 'resume-file', message: 'OK', statusCode: 200),
    );
  }
}

class _Profiles implements UserProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() async {
    Get.closeAllSnackbars();
    Get.reset();
  });

  test(
    'public job model preserves computed availability and legacy expiry through display maps',
    () {
      final json = {
        ...liveJob(),
        'deadline': null,
        'expiryDate': '2026-06-18T12:00:00Z',
        'displayStatus': 'expired',
        'canApply': false,
        'applicationClosedReason': 'Expired',
      };
      final model = JobModel.fromJson(json);
      final raw = model.toDisplayMap()['raw'];
      expect(raw['displayStatus'], 'expired');
      expect(raw['canApply'], false);
      expect(raw['applicationClosedReason'], 'Expired');
      expect(JobAvailability.fromJob(raw).canApply, false);
      expect(raw['status'], 'active');
    },
  );

  test(
    'deadline boundary and all closed states override raw active status',
    () {
      final now = DateTime.utc(2026, 10, 10, 12);
      for (final patch in <Map<String, dynamic>>[
        {'deadline': '2026-06-18'},
        {'deadline': now.toIso8601String()},
        {'adminApprove': false},
        {'jobApprove': 'pending'},
        {'jobApprove': 'denied'},
        {'arcrivedJob': true},
        {'publishDate': '2099-01-01'},
        {'status': 'deactivate'},
        {'canApply': false},
        {'deadline': 'invalid'},
      ]) {
        expect(
          JobAvailability.fromJob({...liveJob(), ...patch}, now: now).canApply,
          false,
          reason: '$patch',
        );
      }
      expect(
        JobAvailability.fromJob({
          ...liveJob(),
          'deadline': now.toIso8601String(),
        }, now: now.subtract(const Duration(milliseconds: 1))).canApply,
        true,
      );
      expect(
        JobAvailability.fromJob({
          ...liveJob(),
          'deadline': null,
        }, now: now).canApply,
        true,
      );
      expect(JobAvailability.fromJob(null).canApply, false);
    },
  );

  test('extending expiry remains closed until admin reapproves', () {
    final pending = {
      ...liveJob(),
      'adminApprove': false,
      'jobApprove': 'pending',
      'displayStatus': 'pending',
      'canApply': false,
    };
    expect(JobAvailability.fromJob(pending).label, 'Pending approval');
    expect(JobAvailability.fromJob(pending).canApply, false);
    expect(JobAvailability.fromJob(liveJob()).canApply, true);
  });

  Future<void> mount(
    WidgetTester tester,
    Widget widget, {
    bool candidate = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final storage = Get.put(AuthStorageService(), permanent: true);
    if (candidate) {
      await storage.storeAuthData(
        accessToken: 'token',
        refreshToken: 'refresh',
        userId: 'candidate',
        userRole: 'candidate',
      );
    }
    Get.put<AppliedJobStatusController>(_Applied());
    await tester.pumpWidget(GetMaterialApp(home: widget));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a stale details screen fetches expiry, keeps sharing and disables Apply',
    (tester) async {
      final repository = Get.put<JobListingRepository>(
        _Jobs({
          ...liveJob(),
          'deadline': '2026-06-18',
          'displayStatus': 'expired',
          'canApply': false,
        }),
      );
      await mount(
        tester,
        JobDetailsScreen(jobData: JobModel.fromJson(liveJob()).toDisplayMap()),
        candidate: true,
      );
      expect((repository as _Jobs).reads, 1);
      expect(find.text('OSP Supervisor'), findsOneWidget);
      expect(find.text('Share job'), findsOneWidget);
      expect(find.textContaining('This job has expired'), findsOneWidget);
      expect(find.text('2026-06-18'), findsOneWidget);
      expect(find.text('2026-05-19'), findsOneWidget);
      expect(find.text('Active'), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Expired'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'unavailable detail refresh blocks Apply and a retry restores it',
    (tester) async {
      final repository = _Jobs(liveJob())..fail = true;
      Get.put<JobListingRepository>(repository);
      await mount(
        tester,
        JobDetailsScreen(jobData: JobModel.fromJson(liveJob()).toDisplayMap()),
      );
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(
                ElevatedButton,
                'Unable to check availability',
              ),
            )
            .onPressed,
        isNull,
      );
      repository.fail = false;
      await tester.tap(find.byTooltip('Refresh job'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Apply Now'),
            )
            .onPressed,
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('an already open card closes when its deadline passes', (
    tester,
  ) async {
    final data = {
      ...liveJob(),
      'deadline': DateTime.now()
          .add(const Duration(seconds: 1))
          .toUtc()
          .toIso8601String(),
    };
    await mount(
      tester,
      Scaffold(
        body: JobCard(
          jobId: 'job-1',
          title: 'Role',
          company: 'Company',
          location: 'London',
          duration: 'Full time',
          salary: '',
          timePosted: 'Today',
          availabilityData: data,
          onEasyApply: () {},
        ),
      ),
    );
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Apply'))
          .onPressed,
      isNotNull,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Expired'),
          )
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Apply refresh rejects a stale active job before checking the resume',
    (tester) async {
      final repository = _Jobs({
        ...liveJob(),
        'deadline': '2026-06-18',
        'displayStatus': 'expired',
        'canApply': false,
      });
      Get.put<JobListingRepository>(repository);
      await mount(tester, const Scaffold(), candidate: true);
      final controller = JobDetailsController();
      await controller.checkResumeAndApply({'_id': 'job-1', 'raw': liveJob()});
      await tester.pump();
      await tester.pumpAndSettle();
      expect(repository.reads, 1);
      expect(find.textContaining('This job has expired'), findsOneWidget);
      expect(controller.isLoading.value, false);
      Get.closeAllSnackbars();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'submission rechecks expiry and makes no upload or application writes',
    (tester) async {
      final repository = _Jobs({
        ...liveJob(),
        'deadline': '2026-06-18',
        'displayStatus': 'expired',
        'canApply': false,
      });
      final applications = _Applications();
      Get.put<JobApplicationRepository>(applications);
      await mount(tester, const Scaffold(), candidate: true);
      final controller = JobApplicationController(
        getUserProfileUseCase: GetUserProfileUseCase(_Profiles()),
        submitJobApplicationUseCase: SubmitJobApplicationUseCase(applications),
        getJobDetailsUseCase: GetJobDetailsUseCase(repository),
        loadRequirements: () async => {
          'profileComplete': true,
          'pitchReady': true,
        },
      );
      controller.jobData.value = liveJob();
      controller.agreeToShareCV.value = true;
      await controller.submitApplication('job-1');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(repository.reads, 1);
      expect(applications.uploads, 0);
      expect(applications.submissions, 0);
      expect(controller.isSubmittingApplication.value, false);
      expect(find.textContaining('This job has expired'), findsOneWidget);
      controller.onClose();
      Get.closeAllSnackbars();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'an approved open job still reaches submission after the refresh',
    (tester) async {
      final repository = _Jobs(liveJob());
      final applications = _Applications();
      Get.put<JobApplicationRepository>(applications);
      await mount(tester, const Scaffold(), candidate: true);
      final controller = JobApplicationController(
        getUserProfileUseCase: GetUserProfileUseCase(_Profiles()),
        submitJobApplicationUseCase: SubmitJobApplicationUseCase(applications),
        getJobDetailsUseCase: GetJobDetailsUseCase(repository),
        loadRequirements: () async => {
          'profileComplete': true,
          'pitchReady': true,
        },
      );
      controller.jobData.value = liveJob();
      controller.agreeToShareCV.value = true;
      await controller.submitApplication('job-1');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(repository.reads, 1);
      expect(applications.submissions, 1);
      expect(controller.isSubmittingApplication.value, false);
      controller.onClose();
      Get.closeAllSnackbars();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'rebuilds and the final availability refresh preserve typed answers',
    (tester) async {
      final data = {
        ...liveJob(),
        'customQuestion': [
          {'question': 'Your experience?', '_id': 'q1'},
        ],
      };
      final repository = _Jobs(data);
      final applications = _Applications();
      Get.put<JobApplicationRepository>(applications);
      await mount(tester, const Scaffold(), candidate: true);
      final controller = JobApplicationController(
        getUserProfileUseCase: GetUserProfileUseCase(_Profiles()),
        submitJobApplicationUseCase: SubmitJobApplicationUseCase(applications),
        getJobDetailsUseCase: GetJobDetailsUseCase(repository),
        loadRequirements: () async => {
          'profileComplete': true,
          'pitchReady': true,
        },
      );
      controller.initializeJob(data);
      await tester.pumpAndSettle();
      controller.answerControllers['q1']!.text = 'Five years';
      controller.initializeJob(data);
      expect(repository.reads, 1);
      controller.agreeToShareCV.value = true;
      await controller.submitApplication('job-1');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(repository.reads, 2);
      expect(applications.submissions, 1);
      expect(applications.lastRequest!.answer!.single['ans'], 'Five years');
      expect(controller.answerControllers['q1']!.text, 'Five years');
      controller.onClose();
      Get.closeAllSnackbars();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'job sharing supplies valid coordinates and public text',
    (tester) async {
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return 'com.apple.UIKit.activity.CopyToPasteboard';
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      Get.put<JobListingRepository>(_Jobs(liveJob()));
      await mount(
        tester,
        JobDetailsScreen(jobData: JobModel.fromJson(liveJob()).toDisplayMap()),
      );
      final share = find.widgetWithText(OutlinedButton, 'Share job');
      await tester.ensureVisible(share);
      await tester.pumpAndSettle();
      await tester.tap(share);
      await tester.pumpAndSettle();
      expect(calls, hasLength(1));
      expect(calls.single.method, 'share');
      final args = calls.single.arguments as Map;
      expect(args['text'], contains('OSP Supervisor'));
      expect(args['text'], contains('https://evpitch.com/alljobs/job-1'));
      expect(args['subject'], 'EVPitch job');
      expect(args.containsKey('paths'), isFalse);
      expect(args['originX'], greaterThanOrEqualTo(0));
      expect(args['originY'], greaterThanOrEqualTo(0));
      expect(args['originWidth'], greaterThan(0));
      expect(args['originHeight'], greaterThan(0));
      expect(args['originX'] + args['originWidth'], lessThanOrEqualTo(390));
      expect(args['originY'] + args['originHeight'], lessThanOrEqualTo(844));
      expect(tester.widget<OutlinedButton>(share).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'native share errors offer Copy link without an unhandled exception',
    (tester) async {
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        throw PlatformException(
          code: 'error',
          message: 'Native iOS presentation failed',
        );
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = call.arguments['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      Get.put<JobListingRepository>(_Jobs(liveJob()));
      await mount(
        tester,
        JobDetailsScreen(jobData: JobModel.fromJson(liveJob()).toDisplayMap()),
      );
      final share = find.widgetWithText(OutlinedButton, 'Share job');
      await tester.ensureVisible(share);
      await tester.pumpAndSettle();
      await tester.tap(share);
      await tester.pumpAndSettle();
      expect(find.text('Share unavailable'), findsOneWidget);
      expect(find.text('Copy link'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, 'https://evpitch.com/alljobs/job-1');
      expect(find.text('Share unavailable'), findsNothing);
      expect(find.text('Job link copied.'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(share).onPressed, isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('a shared job link loads details without opening a jobs list', (
    tester,
  ) async {
    final repository = _Jobs(liveJob());
    Get.put<JobListingRepository>(repository);
    await mount(tester, const JobLinkScreen(jobId: 'job-1'));
    expect(repository.lastId, 'job-1');
    expect(find.byType(JobDetailsScreen), findsOneWidget);
    expect(find.text('OSP Supervisor'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed shared job link can retry and open the job', (
    tester,
  ) async {
    final repository = _Jobs(liveJob())..fail = true;
    Get.put<JobListingRepository>(repository);
    await mount(tester, const JobLinkScreen(jobId: 'job-1'));
    expect(
      find.text('Could not load this job. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(JobDetailsScreen), findsNothing);
    repository.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(JobDetailsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'a pending share prevents duplicate requests and survives closing details',
    (tester) async {
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      final pending = Completer<String>();
      var calls = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) {
        calls++;
        return pending.future;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      Get.put<JobListingRepository>(_Jobs(liveJob()));
      await mount(
        tester,
        JobDetailsScreen(jobData: JobModel.fromJson(liveJob()).toDisplayMap()),
      );
      final share = find.widgetWithText(OutlinedButton, 'Share job');
      await tester.ensureVisible(share);
      await tester.pumpAndSettle();
      final callback = tester.widget<OutlinedButton>(share).onPressed!;
      callback();
      callback();
      await tester.pump();
      expect(calls, 1);
      expect(tester.widget<OutlinedButton>(share).onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      pending.complete('');
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
