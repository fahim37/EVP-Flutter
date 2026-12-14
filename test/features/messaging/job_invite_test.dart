import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/messaging/data/models/chat_message_model.dart';
import 'package:giveandtake/features/messaging/data/models/job_invite_model.dart';
import 'package:giveandtake/features/messaging/presentation/widgets/job_invite_card.dart';

Map<String, dynamic> _inviteMessage({String status = 'sent', bool canApply = true}) => {
  '_id': 'm1',
  'roomId': 'r1',
  'message': 'Job invitation: Backend Engineer at Acme Ltd.',
  'userId': {'_id': 'rec', 'name': 'Rita Recruiter'},
  'createdAt': '2026-12-14T10:00:00.000Z',
  'jobInvite': {
    '_id': 'inv1',
    'status': status,
    'note': '  Great fit!  ',
    'jobId': {
      '_id': 'job1',
      'title': 'Backend Engineer',
      'companyName': 'Acme Ltd',
      'location': 'London',
      'location_Type': 'remote',
      'employement_Type': 'full-time',
      'salaryRange': '£50k',
      'canApply': canApply,
      'closedReason': canApply ? null : 'This job has expired.',
    },
  },
};

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('ChatMessageModel job invites', () {
    test('plain messages from the API still parse with no invite', () {
      final message = ChatMessageModel.fromJson({
        '_id': 'm0',
        'roomId': 'r1',
        'message': 'Hello',
        'userId': 'rec',
        'file': [],
      });
      expect(message.message, 'Hello');
      expect(message.jobInvite, isNull);
    });

    test('a populated invite is parsed with its job', () {
      final message = ChatMessageModel.fromJson(_inviteMessage());
      final invite = message.jobInvite!;
      expect(invite.id, 'inv1');
      expect(invite.status, 'sent');
      expect(invite.isOpen, isTrue);
      expect(invite.note, 'Great fit!');
      expect(invite.jobId, 'job1');
      expect(invite.job!.title, 'Backend Engineer');
      expect(invite.job!.salary, '£50k');
      expect(invite.job!.canApply, isTrue);
    });

    test('an unpopulated invite id is ignored safely', () {
      final json = _inviteMessage()..['jobInvite'] = 'inv1';
      expect(ChatMessageModel.fromJson(json).jobInvite, isNull);
    });

    test('withJobInvite updates only the invite', () {
      final message = ChatMessageModel.fromJson(_inviteMessage());
      final updated = message.withJobInvite(
        message.jobInvite!.copyWith(status: 'declined'),
      );
      expect(updated.id, message.id);
      expect(updated.message, message.message);
      expect(updated.jobInvite!.isDeclined, isTrue);
      expect(updated.jobInvite!.job!.title, 'Backend Engineer');
    });

    test('invitable jobs response marks used jobs as unavailable', () {
      final result = InvitableJobsResult.fromJson({
        'candidateAcceptsInvites': true,
        'remainingToday': 24,
        'dailyLimit': 25,
        'jobs': [
          {'_id': 'a', 'title': 'A', 'invited': true},
          {'_id': 'b', 'title': 'B', 'applied': true},
          {'_id': 'c', 'title': 'C'},
        ],
      });
      expect(result.remainingToday, 24);
      expect(result.jobs.map((j) => j.available), [false, false, true]);
    });
  });

  group('JobInviteCard', () {
    testWidgets('candidate sees the job and can apply or decline', (tester) async {
      var declined = 0;
      final invite = ChatMessageModel.fromJson(_inviteMessage()).jobInvite!;
      await tester.pumpWidget(_wrap(JobInviteCard(
        invite: invite,
        isCandidate: true,
        onDecline: () => declined++,
      )));

      expect(find.text('Backend Engineer'), findsOneWidget);
      expect(find.text('Acme Ltd'), findsOneWidget);
      expect(find.text('Remote · Full Time'), findsOneWidget);
      expect(find.text('Great fit!'), findsOneWidget);
      expect(find.text('View & apply'), findsOneWidget);

      await tester.tap(find.text('Not interested'));
      expect(declined, 1);
    });

    testWidgets('the sender sees the status, not the candidate actions', (tester) async {
      final invite = ChatMessageModel.fromJson(_inviteMessage(status: 'viewed')).jobInvite!;
      await tester.pumpWidget(_wrap(JobInviteCard(invite: invite, isCandidate: false)));
      expect(find.text('Seen'), findsOneWidget);
      expect(find.text('View & apply'), findsNothing);
      expect(find.text('View job'), findsOneWidget);
    });

    testWidgets('a declined invite no longer offers actions', (tester) async {
      final invite = ChatMessageModel.fromJson(_inviteMessage(status: 'declined')).jobInvite!;
      await tester.pumpWidget(_wrap(JobInviteCard(invite: invite, isCandidate: true)));
      expect(find.text('Not interested'), findsOneWidget); // the status badge
      expect(find.text('View & apply'), findsNothing);
      expect(find.text('View job'), findsOneWidget);
    });

    testWidgets('a closed job explains why and hides apply', (tester) async {
      final invite = ChatMessageModel.fromJson(_inviteMessage(canApply: false)).jobInvite!;
      await tester.pumpWidget(_wrap(JobInviteCard(invite: invite, isCandidate: true)));
      expect(find.text('This job has expired.'), findsOneWidget);
      expect(find.text('View & apply'), findsNothing);
    });

    testWidgets('a saving decline disables the button', (tester) async {
      final invite = ChatMessageModel.fromJson(_inviteMessage()).jobInvite!;
      await tester.pumpWidget(_wrap(JobInviteCard(
        invite: invite,
        isCandidate: true,
        declining: true,
        onDecline: () {},
      )));
      expect(find.text('Saving…'), findsOneWidget);
    });
  });
}
