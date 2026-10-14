import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/constants/api_constants.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/utils/country_catalog.dart';
import 'package:giveandtake/features/auth/data/models/login_request_model.dart';
import 'package:giveandtake/features/auth/data/models/otp_request_model.dart';
import 'package:giveandtake/features/auth/data/models/security_questions_response_model.dart';
import 'package:giveandtake/features/auth/data/repo/auth_repo_impl.dart';
import 'package:giveandtake/features/content_pages/data/models/content_page.dart';
import 'package:giveandtake/features/content_pages/domain/content_page_filter.dart';
import 'package:giveandtake/features/create_job/presentation/widgets/searchable_widgets.dart';

class RecordingApiClient implements ApiClient {
  String? endpoint;
  dynamic payload;

  @override
  Future<Either<NetworkFailure, NetworkSuccess<T>>> post<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    FormData? formData,
    bool isFormData = false,
  }) async {
    this.endpoint = endpoint;
    payload = data;
    return Right(
      NetworkSuccess(
        data: fromJsonT(<String, dynamic>{}),
        message: 'Success',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'OTP verification and saving the password use different endpoints',
    () async {
      final client = RecordingApiClient();
      final repo = AuthRepositoryImpl(apiClient: client);
      await repo.otpVerify(
        OtpVerificationRequestModel(
          email: ' Person@Example.COM ',
          otp: '123456',
        ),
      );
      expect(client.endpoint, ApiConstants.auth.otpVerifyResetPassword);
      expect(client.payload, {'email': 'person@example.com', 'otp': '123456'});
      await repo.otpVerify(
        OtpVerificationRequestModel(
          email: ' Person@Example.COM ',
          otp: '123456',
          newPassword: 'MyPassword1!',
        ),
      );
      expect(client.endpoint, ApiConstants.auth.resetPassword);
      expect(client.payload['password'], 'MyPassword1!');
    },
  );

  test('email normalization preserves the exact password', () {
    final json = LoginRequestModel(
      email: ' Person@Example.COM ',
      password: ' ExactPassword1! ',
    ).toJson();
    expect(json['email'], 'person@example.com');
    expect(json['password'], ' ExactPassword1! ');
    expect(
      SecurityQuestionsResponseModel.fromJson({
        'resetToken': 'server-reset-token',
      }).token,
      'server-reset-token',
    );
  });

  test(
    'country catalog retains countries with no cities and cleans duplicates',
    () {
      final catalog = parseCountryCatalog({
        'data': [
          {
            'country': ' Example ',
            'cities': [' Beta ', 'Alpha', 'Alpha', '', null],
          },
          {'country': 'No cities', 'cities': []},
          {'country': 'Missing cities'},
        ],
      });
      expect(catalog['Example'], ['Alpha', 'Beta']);
      expect(catalog['No cities'], isEmpty);
      expect(catalog.containsKey('Missing cities'), isTrue);
      expect(() => parseCountryCatalog({'data': []}), throwsFormatException);
    },
  );

  test(
    'mobile sidebar excludes provider pages while retaining other custom pages',
    () {
      for (final title in [
        'PayPal payments',
        'STRIPE checkout',
        'Pay Pal FAQ',
      ]) {
        expect(
          isMobileSidebarPage(
            ContentPageSummary(
              id: '1',
              type: 'payments',
              title: title,
              isSystem: false,
            ),
          ),
          isFalse,
        );
      }
      expect(
        isMobileSidebarPage(
          const ContentPageSummary(
            id: '1',
            type: 'help',
            title: 'Help Centre',
            isSystem: false,
          ),
        ),
        isTrue,
      );
      expect(
        isMobileSidebarPage(
          const ContentPageSummary(
            id: '2',
            type: 'stripe-checkout',
            title: 'Checkout',
            isSystem: false,
          ),
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'signup country dropdown refreshes after asynchronous loading and reopening',
    (tester) async {
      var items = <String>[];
      String? selected;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return SearchableDropdownField(
                  label: 'Country',
                  hintText: 'Select country',
                  items: items,
                  value: selected,
                  onChanged: (value) => setState(() => selected = value),
                );
              },
            ),
          ),
        ),
      );
      rebuild(() => items = ['Bangladesh', 'United Kingdom']);
      await tester.pump();
      await tester.tap(find.text('Select country'));
      await tester.pumpAndSettle();
      expect(find.text('United Kingdom'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Kingdom');
      await tester.pumpAndSettle();
      await tester.tap(find.text('United Kingdom'));
      await tester.pumpAndSettle();
      expect(selected, 'United Kingdom');
      await tester.tap(find.text('United Kingdom'));
      await tester.pumpAndSettle();
      expect(find.text('Bangladesh'), findsOneWidget);
    },
  );
}
