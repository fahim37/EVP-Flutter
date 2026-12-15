import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/bottomNavbar/controllers/bottom_nav_controller.dart';
import '../../data/models/chat_message_model.dart';
import '../controller/messaging_controller.dart';
import '../widgets/invite_to_apply_sheet.dart';
import '../widgets/job_invite_card.dart';

const _brand = Color(0xFF2B7FD0);

class MessagingScreen extends StatefulWidget {
  const MessagingScreen({super.key, this.candidateUserId, this.roomId});

  /// When opened from a candidate profile, this user is selected as the
  /// recipient and the conversation is created if it does not exist yet.
  final String? candidateUserId;

  /// Opens this conversation straight away (e.g. from a notification).
  final String? roomId;

  @override
  State<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends State<MessagingScreen> {
  late final MessagingController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<MessagingController>()
        ? Get.find<MessagingController>()
        : Get.put(MessagingController(Get.find(), Get.find(), Get.find()));
    controller.closeConversation();

    final candidateUserId = widget.candidateUserId?.trim() ?? '';
    final roomId = widget.roomId?.trim() ?? '';
    if (roomId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.openRoomById(roomId);
      });
    } else if (candidateUserId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.openConversationWith(candidateUserId);
      });
    }
  }

  Future<void> _invite(BuildContext context) async {
    final room = controller.selectedRoom.value;
    if (room == null) return;
    final roomId = await showInviteToApplySheet(
      context,
      candidateId: room.user.id,
      candidateName: room.user.name,
    );
    if (roomId != null && roomId.isNotEmpty) {
      await controller.refreshInvites();
    }
  }

  void _openInviteSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Obx(
            () => SwitchListTile(
              value: controller.allowJobInvites.value,
              activeTrackColor: _brand,
              onChanged: controller.setAllowJobInvites,
              title: const Text('Job invitations'),
              subtitle: const Text(
                'Let recruiters and companies invite you to apply for their jobs.',
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            titleSpacing: 0,
            title: Obx(() {
              final room = controller.selectedRoom.value;
              if (!isWide && room != null) {
                final otherUser = room.otherUser(controller.userId ?? '');
                return Row(
                  children: [
                    _UserAvatar(name: otherUser?.name, url: otherUser?.avatarUrl, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            otherUser?.name ?? 'Conversation',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_roleLabel(otherUser?.role).isNotEmpty)
                            Text(
                              _roleLabel(otherUser?.role),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              }
              return const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Text(
                  'Messages',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              );
            }),
            automaticallyImplyLeading: false,
            leading: Obx(() {
              // In a chat (narrow layout) -> back to the conversation list.
              final inChat = !isWide && controller.selectedRoom.value != null;
              return IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
                onPressed: () {
                  if (inChat) {
                    controller.closeConversation();
                  } else if (Navigator.canPop(context)) {
                    // Opened as its own route (e.g. from "Message") -> pop it.
                    Get.back();
                  } else if (Get.isRegistered<BottomNavController>()) {
                    // It's the bottom-nav tab -> fall back to the Home tab.
                    Get.find<BottomNavController>().changeIndex(0);
                  }
                },
              );
            }),
            actions: [
              Obx(() {
                final room = controller.selectedRoom.value;
                if (room != null && controller.isInviter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TextButton.icon(
                      onPressed: () => _invite(context),
                      icon: const Icon(Icons.work_outline, size: 18),
                      label: const Text('Invite'),
                      style: TextButton.styleFrom(foregroundColor: _brand),
                    ),
                  );
                }
                if (room == null && controller.isCandidate) {
                  return IconButton(
                    tooltip: 'Message settings',
                    icon: const Icon(Icons.tune),
                    onPressed: () => _openInviteSettings(context),
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: Colors.grey.shade200),
            ),
          ),
          body: Obx(() {
            if (controller.isLoadingRooms.value &&
                controller.rooms.isEmpty &&
                controller.selectedRoom.value == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (controller.isOpeningConversation.value &&
                controller.selectedRoom.value == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final isNewCandidateConversation =
                controller.hasPendingRecipient &&
                controller.selectedRoom.value == null;

            if (isWide) {
              return Row(
                children: [
                  SizedBox(
                    width: 340,
                    child: _RoomList(controller: controller),
                  ),
                  VerticalDivider(width: 1, color: Colors.grey.shade200),
                  Expanded(
                    child: controller.selectedRoom.value == null
                        ? isNewCandidateConversation
                              ? _NewConversationArea(controller: controller)
                              : const _EmptyState(
                                  icon: Icons.forum_outlined,
                                  title: 'Your messages',
                                  message: 'Choose a conversation to start chatting.',
                                )
                        : _ChatArea(
                            controller: controller,
                            showHeader: true,
                            onInvite: () => _invite(context),
                          ),
                  ),
                ],
              );
            }

            if (controller.selectedRoom.value == null) {
              if (isNewCandidateConversation) {
                return _NewConversationArea(controller: controller);
              }
              return _RoomList(controller: controller);
            }

            return _ChatArea(
              controller: controller,
              showHeader: false,
              onInvite: () => _invite(context),
            );
          }),
        );
      },
    );
  }
}

String _roleLabel(String? role) {
  switch (role) {
    case 'candidate':
      return 'Candidate';
    case 'recruiter':
      return 'Recruiter';
    case 'company':
      return 'Company';
    default:
      return '';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomList extends StatelessWidget {
  const _RoomList({required this.controller});

  final MessagingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            maxLength: 254,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            decoration: InputDecoration(
              hintText: 'Search conversations',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey.shade100,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (value) => controller.searchQuery.value = value,
          ),
        ),
        Expanded(
          child: Obx(() {
            final rooms = controller.filteredRooms;
            if (rooms.isEmpty) {
              return RefreshIndicator(
                onRefresh: controller.loadRooms,
                child: ListView(
                  children: [
                    const SizedBox(height: 80),
                    _EmptyState(
                      icon: Icons.chat_bubble_outline,
                      title: controller.searchQuery.value.trim().isEmpty
                          ? 'No messages yet'
                          : 'No matches',
                      message: controller.searchQuery.value.trim().isEmpty
                          ? 'Conversations with recruiters and candidates appear here.'
                          : 'No conversations match your search.',
                    ),
                  ],
                ),
              );
            }

            final me = controller.userId ?? '';
            return RefreshIndicator(
              onRefresh: controller.loadRooms,
              child: ListView.builder(
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  final otherUser = room.otherUser(me);
                  final selected = controller.selectedRoom.value?.id == room.id;
                  final fromMe =
                      room.lastMessageSender != null &&
                      room.lastMessageSender == me;
                  final isInvite = room.lastMessage.startsWith(
                    'Job invitation:',
                  );
                  return Material(
                    color: selected ? const Color(0xFFEAF3FC) : Colors.white,
                    child: InkWell(
                      onTap: () => controller.selectRoom(room),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            _UserAvatar(
                              name: otherUser?.name,
                              url: otherUser?.avatarUrl,
                              size: 50,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          otherUser?.name ?? 'Unknown user',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatDate(room.updatedAt),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      if (isInvite) ...[
                                        const Icon(
                                          Icons.work_outline,
                                          size: 14,
                                          color: _brand,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Expanded(
                                        child: Text(
                                          room.lastMessage.isEmpty
                                              ? 'No messages yet'
                                              : '${fromMe ? 'You: ' : ''}${room.lastMessage}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                      if (controller.isCandidate &&
                                          _roleLabel(otherUser?.role)
                                              .isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        _RoleChip(_roleLabel(otherUser?.role)),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final local = dateTime.toLocal();
    if (DateUtils.isSameDay(now, local)) {
      return DateFormat('HH:mm').format(local);
    }
    if (now.difference(local).inDays < 7) {
      return DateFormat('EEE').format(local);
    }
    return DateFormat('d MMM').format(local);
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ChatArea extends StatelessWidget {
  const _ChatArea({
    required this.controller,
    required this.showHeader,
    required this.onInvite,
  });

  final MessagingController controller;
  final bool showHeader;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final room = controller.selectedRoom.value;
    if (room == null) {
      return const SizedBox.shrink();
    }

    final otherUser = room.otherUser(controller.userId ?? '');

    return Column(
      children: [
        if (showHeader)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                _UserAvatar(name: otherUser?.name, url: otherUser?.avatarUrl, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        otherUser?.name ?? 'Conversation',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_roleLabel(otherUser?.role).isNotEmpty)
                        Text(
                          _roleLabel(otherUser?.role),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (controller.isInviter)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _brand),
                    onPressed: onInvite,
                    icon: const Icon(Icons.work_outline, size: 18),
                    label: const Text('Invite to apply'),
                  ),
              ],
            ),
          ),
        Expanded(
          child: Container(
            color: const Color(0xFFF7F8FA),
            child: Obx(() {
              if (controller.isLoadingMessages.value &&
                  controller.messages.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final messages = controller.messages;
              if (messages.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No messages yet. Say hello 👋',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      if (controller.isInviter) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: onInvite,
                          icon: const Icon(Icons.work_outline, size: 18),
                          label: const Text('Invite them to apply for a job'),
                        ),
                      ],
                    ],
                  ),
                );
              }

              final hasMore = controller.hasMoreMessages.value;
              final loadingMore = controller.isLoadingMore.value;
              final me = controller.userId;
              // Newest message at the bottom; the list is reversed so it stays
              // pinned there as messages arrive.
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                itemCount: messages.length + (hasMore ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == messages.length) {
                    return Center(
                      child: TextButton(
                        onPressed: loadingMore
                            ? null
                            : controller.loadOlderMessages,
                        child: Text(
                          loadingMore ? 'Loading…' : 'Load older messages',
                        ),
                      ),
                    );
                  }
                  final index = messages.length - 1 - i;
                  final message = messages[index];
                  final previous = index > 0 ? messages[index - 1] : null;
                  final next = index < messages.length - 1
                      ? messages[index + 1]
                      : null;
                  final sender = message.userId?.id;
                  final isOwn = sender == me;
                  final newDay = previous == null ||
                      !_sameDay(previous.createdAt, message.createdAt);
                  final lastOfRun = next == null ||
                      next.userId?.id != sender ||
                      !_sameDay(next.createdAt, message.createdAt);

                  return Column(
                    children: [
                      if (newDay) _DaySeparator(date: message.createdAt),
                      Padding(
                        padding: EdgeInsets.only(bottom: lastOfRun ? 10 : 3),
                        child: message.jobInvite == null
                            ? _MessageBubble(
                                message: message,
                                isOwn: isOwn,
                                showTime: lastOfRun,
                                isCandidate: controller.isCandidate,
                                declining: false,
                                onDecline: () {},
                              )
                            // Only invite cards follow the "saving" state.
                            : Obx(
                                () => _MessageBubble(
                                  message: message,
                                  isOwn: isOwn,
                                  showTime: lastOfRun,
                                  isCandidate: controller.isCandidate,
                                  declining: controller.decliningInviteIds
                                      .contains(message.jobInvite!.id),
                                  onDecline: () =>
                                      controller.declineInvite(message),
                                ),
                              ),
                      ),
                    ],
                  );
                },
              );
            }),
          ),
        ),
        _MessageComposer(controller: controller),
      ],
    );
  }

  static bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return true;
    return DateUtils.isSameDay(a.toLocal(), b.toLocal());
  }
}

class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.date});

  final DateTime? date;

  String get _label {
    final value = date?.toLocal();
    if (value == null) return '';
    final now = DateTime.now();
    if (DateUtils.isSameDay(value, now)) return 'Today';
    if (DateUtils.isSameDay(value, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return value.year == now.year
        ? DateFormat('EEE d MMM').format(value)
        : DateFormat('d MMM yyyy').format(value);
  }

  @override
  Widget build(BuildContext context) {
    if (_label.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            _label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.name, required this.url, required this.size});

  final String? name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = url?.trim() ?? '';
    final initial = (name?.trim().isNotEmpty ?? false)
        ? name!.trim()[0].toUpperCase()
        : 'U';

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFFDBEAFE),
      foregroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
      child: Text(
        initial,
        style: TextStyle(
          color: const Color(0xFF1D4ED8),
          fontWeight: FontWeight.w700,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}

class _NewConversationArea extends StatelessWidget {
  const _NewConversationArea({required this.controller});

  final MessagingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            color: const Color(0xFFF7F8FA),
            child: const _EmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'New conversation',
              message: 'Write your first message below.',
            ),
          ),
        ),
        _MessageComposer(controller: controller),
      ],
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({required this.controller});

  final MessagingController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (controller.attachments.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(controller.attachments.length, (
                        index,
                      ) {
                        final file = controller.attachments[index];
                        return InputChip(
                          avatar: const Icon(Icons.insert_drive_file_outlined, size: 18),
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: Text(file.name, overflow: TextOverflow.ellipsis),
                          ),
                          onDeleted: () => controller.removeAttachment(index),
                        );
                      }),
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach files',
                    onPressed: controller.pickAttachments,
                    icon: Icon(Icons.attach_file, color: Colors.grey.shade600),
                  ),
                  Expanded(
                    child: TextField(
                      maxLength: 5000,
                      buildCounter:
                          (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                      controller: controller.messageController,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Write a message…',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton.filled(
                        tooltip: 'Send',
                        style: IconButton.styleFrom(backgroundColor: _brand),
                        onPressed: controller.isSending.value
                            ? null
                            : controller.sendMessage,
                        icon: controller.isSending.value
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isOwn,
    required this.showTime,
    required this.isCandidate,
    required this.declining,
    required this.onDecline,
  });

  final ChatMessageModel message;
  final bool isOwn;
  final bool showTime;
  final bool isCandidate;
  final bool declining;
  final VoidCallback onDecline;

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      Get.snackbar(
        'Cannot open file',
        'Please try again later.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final time = showTime
        ? Padding(
            padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
            child: Text(
              _formatMessageTime(message.createdAt),
              style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
            ),
          )
        : const SizedBox.shrink();

    final invite = message.jobInvite;
    if (invite != null) {
      return Align(
        alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isOwn
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            JobInviteCard(
              invite: invite,
              isCandidate: isCandidate,
              declining: declining,
              onDecline: onDecline,
            ),
            time,
          ],
        ),
      );
    }

    final bubbleColor = isOwn ? _brand : Colors.white;
    final textColor = isOwn ? Colors.white : Colors.black87;
    const radius = Radius.circular(18);

    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isOwn
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78 > 420
                  ? 420
                  : MediaQuery.of(context).size.width * 0.78,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: radius,
                topRight: radius,
                bottomLeft: isOwn ? radius : const Radius.circular(4),
                bottomRight: isOwn ? const Radius.circular(4) : radius,
              ),
              boxShadow: isOwn
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.message.trim().isNotEmpty)
                  SelectableText(
                    message.message,
                    style: TextStyle(color: textColor, height: 1.4, fontSize: 15),
                  ),
                if (message.files.isNotEmpty) ...[
                  if (message.message.trim().isNotEmpty)
                    const SizedBox(height: 8),
                  for (final file in message.files)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        onTap: () => _open(file.url),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isOwn
                                ? Colors.white.withValues(alpha: 0.18)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.insert_drive_file_outlined,
                                size: 20,
                                color: textColor,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  file.filename.isEmpty
                                      ? 'Attachment'
                                      : file.filename,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.open_in_new,
                                size: 16,
                                color: textColor.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          time,
        ],
      ),
    );
  }

  String _formatMessageTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return DateFormat('HH:mm').format(dateTime.toLocal());
  }
}
