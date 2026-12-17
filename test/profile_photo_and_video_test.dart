// Test controllers skip the production onInit network requests.
// ignore_for_file: must_call_super

import 'dart:convert';
import 'dart:io';

import 'package:dartz/dartz.dart' show Left, Right;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData;
import 'package:giveandtake/core/common/widgets/form_action_bar.dart';
import 'package:giveandtake/core/common/widgets/profile_photo_viewer.dart';
import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/network/services/profile_image_service.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/core/utils/website_link.dart';
import 'package:giveandtake/features/recruiter_account/data/models/get_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/data/models/update_recruiter_response_model.dart';
import 'package:giveandtake/features/recruiter_account/domain/repo/repo.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/country_city_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/recruiter_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/upload_elevator_pitch.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/edit_profile_page.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/video_upload_screen.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/elevator_pitch.dart';
import 'package:image_picker/image_picker.dart';

class _Media extends MediaCropService {
  _Media(this.file);
  final File file;
  MediaCropPreset? preset;
  @override
  Future<File?> pickAndCropImage({
    required ImageSource source,
    required MediaCropPreset preset,
  }) async {
    this.preset = preset;
    return file;
  }
}

typedef _Call = ({String method, String url, FormData? form});

class _Api implements ApiClient {
  final calls = <_Call>[];

  NetworkResult<T> _ok<T>(T Function(dynamic) parse, dynamic json) async =>
      Right(ServerSuccess(data: parse(json), message: 'ok', statusCode: 200));

  @override
  NetworkResult<T> get<T>(
    String endpoint, {
    required T Function(dynamic) fromJsonT,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    bool isFormData = false,
  }) {
    calls.add((method: 'GET', url: endpoint, form: null));
    return _ok(fromJsonT, {
      'companies': [
        {
          '_id': 'company-id',
          'sLink': [
            {'label': 'Others', 'url': 'https://acme.test'},
          ],
          'service': ['Hiring'],
        },
      ],
    });
  }

  @override
  NetworkResult<T> patch<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) {
    calls.add((method: 'PATCH', url: endpoint, form: formData));
    return _ok(fromJsonT, {});
  }

  @override
  NetworkResult<T> put<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) {
    calls.add((method: 'PUT', url: endpoint, form: formData));
    return _ok(fromJsonT, {});
  }

  @override
  NetworkResult<T> delete<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) {
    calls.add((method: 'DELETE', url: endpoint, form: null));
    return _ok(fromJsonT, {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Service implements ProfileImageService {
  final log = <String>[];
  String? error;
  @override
  Future<void> save(role, kind, file) async {
    if (error != null) throw ProfileImageException(error!);
    log.add('save ${role.name} ${kind.name}');
  }

  @override
  Future<void> remove(role, kind) async =>
      log.add('remove ${role.name} ${kind.name}');
}

class _Repo implements Repo {
  FormData? form;
  bool succeed = true;
  @override
  NetworkResult<UpdateRecruiterResponseModel> updateRecruiter(
    String userId,
    FormData formData,
  ) async {
    form = formData;
    return const Left(ServerFailure(message: 'Server said no', statusCode: 500));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recruiter extends RecruiterController {
  _Recruiter([_Repo? repo]) : super(repo ?? _Repo(), AuthStorageService());
  int deletes = 0;
  @override
  void onInit() {}
  @override
  Future<bool> deleteElevatorVideo() async {
    deletes++;
    return true;
  }
}

class _Location extends LocationController {
  @override
  void onInit() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late File photo;

  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({'user_id': 'me'});
    folder = Directory.systemTemp.createTempSync('evp-photo');
    photo = File('${folder.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
  });
  tearDown(() {
    Get.reset();
    folder.deleteSync(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester,
    Widget home, {
    double width = 390,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    tester.view.physicalSize = Size(width, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: ThemeData(platform: platform), home: home),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  // pumpAndSettle never ends while a loading spinner is on screen.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('image service', () {
    test('a photo uses the account endpoint for every role', () async {
      for (final role in ProfileImageRole.values) {
        final api = _Api();
        await ProfileImageService(
          apiClient: api,
        ).save(role, ProfileImageKind.photo, photo);
        expect(api.calls.single.method, 'PATCH');
        expect(api.calls.single.url, endsWith('/user/update'));
        expect(api.calls.single.form!.files.single.key, 'photo');
        expect(api.calls.single.form!.fields, isEmpty);
      }
    });

    test('company image changes keep its links and services', () async {
      for (final remove in [false, true]) {
        final api = _Api();
        final service = ProfileImageService(apiClient: api);
        remove
            ? await service.remove(
                ProfileImageRole.company,
                ProfileImageKind.photo,
              )
            : await service.save(
                ProfileImageRole.company,
                ProfileImageKind.cover,
                photo,
              );
        expect(api.calls.map((c) => c.method), ['GET', 'PUT']);
        expect(api.calls.last.url, endsWith('/company/company-id'));
        final fields = Map.fromEntries(api.calls.last.form!.fields);
        expect(jsonDecode(fields['sLink']!).single['url'], 'https://acme.test');
        expect(jsonDecode(fields['service']!), ['Hiring']);
        expect(fields['clogo'], remove ? '' : null);
      }
    });

    test('removals touch only the chosen picture', () async {
      final api = _Api();
      final service = ProfileImageService(apiClient: api);
      await service.remove(ProfileImageRole.candidate, ProfileImageKind.cover);
      await service.remove(ProfileImageRole.recruiter, ProfileImageKind.photo);
      expect(api.calls.first.method, 'DELETE');
      expect(api.calls.first.url, endsWith('/resume/image/banner'));
      expect(api.calls.last.url, endsWith('/recruiter-account/me'));
      expect(Map.fromEntries(api.calls.last.form!.fields), {'photo': ''});
    });
  });

  test('a website link is recognised under every stored name', () {
    for (final label in ['Others', 'Other', 'Website', 'Company', 'portfolio']) {
      expect(isWebsiteLink(label), isTrue, reason: label);
    }
    expect(isWebsiteLink('LinkedIn'), isFalse);
    expect(isWebsiteLink(null), isFalse);
  });

  group('own photo', () {
    late _Service service;
    late _Media media;
    var reloads = 0;
    Widget page(String? url) => Scaffold(
      body: Center(
        child: SizedBox(
          width: 120,
          height: 120,
          child: OwnProfilePhoto(
            role: ProfileImageRole.recruiter,
            kind: ProfileImageKind.photo,
            url: url,
            service: service,
            onChanged: () async => reloads++,
            child: const ColoredBox(color: Colors.blue),
          ),
        ),
      ),
    );
    setUp(() {
      service = _Service();
      reloads = 0;
      media = Get.put<MediaCropService>(_Media(photo)) as _Media;
    });

    testWidgets('tap views it, Change saves it and reloads', (tester) async {
      await mount(tester, page('https://images.test/a.jpg'));
      await tester.tap(find.byType(OwnProfilePhoto));
      await frames(tester);
      expect(find.byType(ProfilePhotoViewer), findsOneWidget);
      await tester.tap(find.text('Change'));
      await frames(tester);
      await tester.tap(find.text('Choose from gallery'));
      await frames(tester);
      expect(media.preset, MediaCropPreset.profilePhoto);
      expect(service.log, ['save recruiter photo']);
      expect(reloads, 1);
      expect(find.text('Profile photo updated.'), findsOneWidget);
    });

    testWidgets('Remove asks first', (tester) async {
      await mount(tester, page('https://images.test/a.jpg'));
      for (final answer in ['Cancel', 'Remove']) {
        await tester.tap(find.byType(OwnProfilePhoto));
        await frames(tester);
        await tester.tap(find.text('Remove'));
        await frames(tester);
        expect(service.log, isEmpty);
        await tester.tap(find.text(answer));
        await frames(tester);
      }
      expect(service.log, ['remove recruiter photo']);
    });

    testWidgets('without a photo it goes straight to choosing one, and a '
        'failure is shown', (tester) async {
      service.error = 'Too big';
      await mount(tester, page(''));
      await tester.tap(find.byType(OwnProfilePhoto));
      await frames(tester);
      expect(find.byType(ProfilePhotoViewer), findsNothing);
      await tester.tap(find.text('Take a photo'));
      await frames(tester);
      expect(find.text('Too big'), findsOneWidget);
      expect(reloads, 0);
    });

    testWidgets('other people only view', (tester) async {
      await mount(
        tester,
        const Scaffold(
          body: ProfilePhotoTap(
            url: 'https://images.test/a.jpg',
            title: 'Profile photo',
            child: SizedBox(width: 100, height: 100),
          ),
        ),
      );
      await tester.tap(find.byType(ProfilePhotoTap));
      await frames(tester);
      expect(find.byType(ProfilePhotoViewer), findsOneWidget);
      expect(find.text('Change'), findsNothing);
      expect(find.text('Remove'), findsNothing);
    });
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final width in [320.0, 390.0]) {
      testWidgets('$platform $width: the video menu updates or deletes', (
        tester,
      ) async {
        final recruiter = _Recruiter();
        Get.put<RecruiterController>(recruiter);
        var reloads = 0;
        await mount(
          tester,
          Scaffold(
            body: ElevatorPitchSection(
              isOwnProfile: true,
              hasPitch: true,
              videoUrl: 'https://video.test/stream/1',
              onVideoChanged: () async => reloads++,
            ),
          ),
          width: width,
          platform: platform,
        );
        expect(tester.getSize(find.byType(ClipRRect).first).width, width);
        await tester.tap(find.byTooltip('Video options'));
        await frames(tester);
        expect(find.text('Update'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await frames(tester);
        expect(recruiter.deletes, 0, reason: 'asks first');
        await tester.tap(find.text('Delete').last);
        await frames(tester);
        expect(recruiter.deletes, 1);
        expect(reloads, 1);

        await tester.tap(find.byTooltip('Video options'));
        await frames(tester);
        await tester.tap(find.text('Update'));
        await frames(tester);
        expect(find.byType(VideoUploadScreen), findsOneWidget);
        expect(find.textContaining('current video stays'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 10));
      });

      testWidgets('$platform $width: upload screen states', (tester) async {
        final recruiter = _Recruiter();
        Get.put<RecruiterController>(recruiter);
        await mount(
          tester,
          const VideoUploadScreen(),
          width: width,
          platform: platform,
        );
        expect(find.text('Choose from gallery'), findsOneWidget);
        expect(find.text('Record a video'), findsOneWidget);
        expect(find.text('Upload video'), findsNothing);

        final picker = Get.find<ElevatorPitchController>();
        picker.previewFailed.value = true;
        picker.selectedVideoPath.value = '${folder.path}/pitch.mp4';
        await tester.pump();
        expect(find.text('Upload video'), findsOneWidget);

        picker.totalDuration.value = const Duration(seconds: 75);
        await tester.pump();
        expect(find.textContaining('01:15 long'), findsOneWidget);
        expect(find.text('Upload video'), findsNothing);

        picker.totalDuration.value = const Duration(seconds: 20);
        recruiter.videoUploadError.value = 'Your plan allows 30 seconds';
        await tester.pump();
        expect(find.text('Your plan allows 30 seconds'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        recruiter.isVideoUploading.value = true;
        recruiter.videoUploadProgress.value = 0.42;
        await tester.pump();
        expect(find.text('42%'), findsOneWidget);
        expect(find.text('Try again'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$platform $width: recruiter form keeps Save in reach, keeps '
          'the website link and shows problems', (tester) async {
        Get.put<MediaCropService>(_Media(photo));
        final repo = _Repo();
        Get.put<RecruiterController>(_Recruiter(repo));
        Get.put<LocationController>(_Location());
        await mount(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EditProfilePage(
                      recruiterResponseModel:
                          FetchRecruiterResponseModel.fromJson({
                            '_id': 'me',
                            'userId': 'me',
                            'firstName': 'Jane',
                            'sureName': 'Doe',
                            'bio': 'About me',
                            'country': 'Bangladesh',
                            'city': 'Dhaka',
                            'title': 'Recruiter',
                            'sLink': [
                              {'label': 'Others', 'url': 'https://acme.test'},
                            ],
                          }),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
          width: width,
          platform: platform,
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.text('Save')).bottom, lessThan(720));
        expect(
          tester.getTopLeft(find.text('First Name*')).dy,
          lessThan(tester.getTopLeft(find.text('About Me *')).dy),
        );

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        final links = repo.form!.fields.map((f) => f.value).join(' ');
        expect(links, contains('https://acme.test'));
        expect(links, contains(websiteLinkLabel));
        expect(find.text('Server said no'), findsOneWidget);
        expect(find.byType(EditProfilePage), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('open'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a hidden error is scrolled into view', (tester) async {
    final key = GlobalKey<FormState>();
    await mount(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              children: [
                const SizedBox(height: 300),
                TextFormField(validator: (_) => 'Needed'),
                const SizedBox(height: 3000),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(revealFirstInvalidField(key), isTrue);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Needed')).dy, inInclusiveRange(0, 720));
  });
}
