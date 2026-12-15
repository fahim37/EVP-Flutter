import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/common/widgets/dashboard_actions.dart';
import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/features/company/data/model/single_Company_response_model.dart' as dashboard;
import 'package:giveandtake/features/company/data/repo/company_invites_repository.dart';
import 'package:giveandtake/features/company/presentation/widget/company_invites_section.dart';
import 'package:giveandtake/features/recruiter_account/data/models/leave_company_response_model.dart';

class _Api implements ApiClient {
  _Api(this.invites);

  List<Map<String, dynamic>> invites;
  String? patchError;
  final calls = <String>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();

  Future<Either<NetworkFailure, NetworkSuccess<T>>> _reply<T>(
    T Function(dynamic) parse,
    dynamic json,
  ) async => Right(
    NetworkSuccess<T>(data: parse(json), message: 'OK', statusCode: 200),
  );

  @override
  Future<Either<NetworkFailure, NetworkSuccess<T>>> get<T>(
    String endpoint, {
    required T Function(dynamic) fromJsonT,
    queryParameters,
    options,
    cancelToken,
    onReceiveProgress,
    isFormData = false,
  }) {
    calls.add('GET ${endpoint.split('/').last}');
    return _reply(fromJsonT, invites);
  }

  @override
  Future<Either<NetworkFailure, NetworkSuccess<T>>> patch<T>(
    String endpoint, {
    required T Function(dynamic) fromJsonT,
    data,
    formData,
    queryParameters,
    options,
    cancelToken,
    onSendProgress,
    onReceiveProgress,
    isFormData = false,
  }) async {
    calls.add('PATCH ${endpoint.split('/').last} ${data['status']}');
    if (patchError != null) {
      return Left(ServerFailure(message: patchError!, statusCode: 409));
    }
    invites = [];
    return _reply(fromJsonT, null);
  }
}

// No logo: the case that broke the old company models.
final _received = {
  '_id': 'invite1',
  'createdAt': '2026-12-15T00:00:00.000Z',
  'company': {'cname': 'Test Company', 'industry': 'Healthcare', 'city': 'London'},
};

void main() {
  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('recruiter accepts an invitation', (tester) async {
    final api = _Api([_received]);
    var refreshed = 0;
    await show(
      tester,
      CompanyInvitesSection(
        isCompany: false,
        repository: CompanyInvitesRepository(api),
        onAnswered: () async => refreshed++,
      ),
    );
    expect(find.text('Test Company'), findsOneWidget);
    expect(find.text('Healthcare · London'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('PATCH invite1 accepted'));
    expect(find.text('You are now connected to Test Company'), findsOneWidget);
    expect(find.text('Company Invitations'), findsNothing);
    expect(refreshed, 1);
  });

  testWidgets('a connected recruiter can decline but not accept', (tester) async {
    final api = _Api([_received]);
    await show(
      tester,
      CompanyInvitesSection(
        isCompany: false,
        currentCompanyName: 'Other Ltd',
        repository: CompanyInvitesRepository(api),
      ),
    );
    final accept = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(accept.onPressed, isNull);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('PATCH invite1 rejected'));
  });

  testWidgets('company cancels, and sees why when that fails', (tester) async {
    final api = _Api([
      {
        '_id': 'invite2',
        'userId': {'name': 'Test Recruiter'},
      },
    ])..patchError = 'This request has already been answered';
    await show(
      tester,
      CompanyInvitesSection(
        isCompany: true,
        repository: CompanyInvitesRepository(api),
      ),
    );
    expect(find.text('Invitations Sent'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    await tester.tap(find.text('Cancel invitation'));
    await tester.pumpAndSettle();
    expect(find.text('This request has already been answered'), findsOneWidget);
    expect(find.text('Test Recruiter'), findsOneWidget);
  });

  testWidgets('all five dashboard buttons fit a small phone', (tester) async {
    final tapped = <String>[];
    const labels = [
      'Invite Internal Recruiter to Connect',
      'Public View',
      'Post a Job',
      'Manage Jobs',
      'Edit Profile',
    ];
    await show(
      tester,
      DashboardActions(
        actions: [
          for (final label in labels)
            DashboardAction(label, Icons.edit, () => tapped.add(label)),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    for (final label in labels) {
      await tester.tap(find.text(label));
    }
    expect(tapped, labels);
  });

  test('leaving a company that has no logo or banner is read as a success', () {
    final parsed = LeaveCompanyResponseModel.fromJson({
      '_id': 'company1',
      'userId': 'owner',
      'cname': 'Clinical Quality Partners',
      'country': 'United Kingdom',
      'city': 'London',
      'cemail': 'a@example.test',
      'sLink': [],
      'service': [],
      'employeesId': [],
      'createdAt': '2026-12-15T00:00:00.000Z',
      'updatedAt': '2026-12-15T00:00:00.000Z',
      '__v': 0,
    });
    expect(parsed.cname, 'Clinical Quality Partners');
    expect(parsed.clogo, '');
  });

  test('a company without a logo can load its own dashboard', () {
    final parsed = dashboard.Company.fromJson({
      '_id': 'company1',
      'userId': 'owner',
      'cname': 'Clinical Quality Partners',
      'slug': 'clinical-quality-partners',
      'createdAt': '2026-12-15T00:00:00.000Z',
      'updatedAt': '2026-12-15T00:00:00.000Z',
    });
    expect(parsed.slug, 'clinical-quality-partners');
    expect(parsed.clogo, '');
    expect(parsed.employeesId, isEmpty);
  });
}
