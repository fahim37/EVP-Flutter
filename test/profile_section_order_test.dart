import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/profile_credentials.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/Home/presentation/controllers/candidate_dashboard_controller.dart';
import 'package:giveandtake/features/Home/presentation/screen/candidate_dashboard_screen.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart'
    as personal;
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_details_controller.dart';
import 'package:giveandtake/features/public_view/models/get_resume_public_view_response_model.dart'
    as public;
import 'package:giveandtake/features/public_view/screens/public_view_candidate_screens.dart';

class _Repository implements CompanyRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Dashboard extends CandidateDashboardController {
  @override
  Future<void> fetchDashboardData() async {}
}

class _Public extends CompanyDetailsController {
  _Public(AuthStorageService storage) : super(_Repository(), storage);
  @override
  Future<void> getCandidatePublicView(String slug) async {}
}

Map<String, dynamic> fixture() => {
  'resume': {
    '_id': 'resume',
    'firstName': 'Anne',
    'lastName': 'Candidate',
    'aboutUs': 'Saved about information',
    'country': 'UK',
    'city': 'London',
    'skills': ['Dart'],
    'certifications': ['AWS'],
    'languages': ['English'],
  },
  'experiences': [
    {
      '_id': 'experience',
      'position': 'Engineer',
      'company': 'Company',
      'startDate': '2024-01-01',
    },
  ],
  'education': [
    {
      '_id': 'school',
      'instituteName': 'Independent School',
      'degree': 'Diploma',
      'startDate': '2020-01-01',
    },
  ],
  'awardsAndHonors': [
    {'title': 'Merit', 'programeName': 'Council'},
  ],
};

const order = [
  'About',
  'Experience',
  'Education',
  'Certifications',
  'Skills',
  'Languages',
  'Awards & Honours',
];

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
    Get.put(AuthStorageService());
  });
  tearDown(Get.reset);

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final width in [320.0, 390.0, 768.0]) {
      for (final isPublic in [false, true]) {
        testWidgets(
          '${isPublic ? 'public' : 'personal EVP'} profile follows client order on $platform at $width',
          (tester) async {
            tester.view.physicalSize = Size(width, 1000);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            if (isPublic) {
              Get.put<CompanyDetailsController>(
                _Public(Get.find<AuthStorageService>())
                  ..candidateView.value = public
                      .GetResumePublicViewResponseModel.fromJson(fixture()),
              );
            } else {
              Get.put<CandidateDashboardController>(
                _Dashboard()
                  ..resumeData.value =
                      personal.CandidateResumeResponseModel.fromJson(fixture()),
              );
            }
            await tester.pumpWidget(
              GetMaterialApp(
                theme: ThemeData(platform: platform),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: child!,
                ),
                home: isPublic
                    ? const PublicViewCandidateScreen(slug: 'fixture')
                    : const CandidateDashboardScreen(),
              ),
            );
            await tester.pump();
            double previous = -1;
            for (final heading in order) {
              final finder = find.text(heading);
              expect(finder, findsOneWidget);
              final y = tester.getTopLeft(finder).dy;
              expect(y, greaterThan(previous), reason: heading);
              previous = y;
            }
            for (final saved in [
              'AWS',
              'Dart',
              'English',
              'Merit',
              'Independent School',
            ]) {
              expect(find.text(saved), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
        );
      }
    }
  }

  testWidgets('skills remain visible when optional credentials are empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileCredentials(skills: Text('Skills'))),
      ),
    );
    expect(find.text('Skills'), findsOneWidget);
    for (final heading in ['Certifications', 'Languages', 'Awards & Honours']) {
      expect(find.text(heading), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  for (final isPublic in [false, true]) {
    testWidgets(
      '${isPublic ? 'public' : 'personal EVP'} handles loading, missing optional entries and reopening',
      (tester) async {
        final data = fixture();
        (data['resume'] as Map<String, dynamic>)
          ..['certifications'] = []
          ..['languages'] = [];
        data['awardsAndHonors'] = [];
        final dashboard = isPublic
            ? null
            : Get.put<CandidateDashboardController>(_Dashboard());
        final publicController = isPublic
            ? Get.put<CompanyDetailsController>(
                _Public(Get.find<AuthStorageService>()),
              )
            : null;
        for (var visit = 0; visit < 2; visit++) {
          if (isPublic) {
            publicController!.isLoading.value = true;
          } else {
            dashboard!.isLoadingResume.value = true;
          }
          await tester.pumpWidget(
            GetMaterialApp(
              home: isPublic
                  ? const PublicViewCandidateScreen(slug: 'fixture')
                  : const CandidateDashboardScreen(),
            ),
          );
          await tester.pump();
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          if (isPublic) {
            publicController!.candidateView.value =
                public.GetResumePublicViewResponseModel.fromJson(data);
            publicController.isLoading.value = false;
          } else {
            dashboard!.resumeData.value =
                personal.CandidateResumeResponseModel.fromJson(data);
            dashboard.isLoadingResume.value = false;
          }
          await tester.pump();
          expect(find.text('Skills'), findsOneWidget);
          for (final optional in [
            'Certifications',
            'Languages',
            'Awards & Honours',
          ]) {
            expect(find.text(optional), findsNothing);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }
}
