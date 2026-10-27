import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/bottomNavbar/controllers/bottom_nav_controller.dart';
import '../../data/models/chat_message_model.dart';
import '../controller/messaging_controller.dart';

class MessagingScreen extends StatefulWidget {
  const MessagingScreen({super.key, this.candidateUserId});

  /// When opened from a candidate profile, this user is selected as the
  /// recipient and the conversation is created if it does not exist yet.
  final String? candidateUserId;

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
    if (candidateUserId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.openConversationWith(candidateUserId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        return Scaffold(
          appBar: AppBar(
            title: Obx(() {
              final room = controller.selectedRoom.value;
              if (!isWide && room != null) {
                final otherUser = room.otherUser(controller.userId ?? '');
                return Row(
                  children: [
                    _UserAvatar(user: otherUser, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        otherUser?.name ?? 'Conversation',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              }
              return const Text('Messaging');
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
                    width: 320,
                    child: _RoomList(controller: controller),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: controller.selectedRoom.value == null
                        ? isNewCandidateConversation
                              ? _NewConversationArea(controller: controller)
                              : const Center(
                                  child: Text('Select a conversation'),
                                )
                        : _ChatArea(controller: controller, showHeader: true),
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

            return _ChatArea(controller: controller, showHeader: false);
          }),
        );
      },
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
          padding: const EdgeInsets.all(16),
          child: TextField(
            maxLength: 254,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            decoration: const InputDecoration(
              hintText: 'Search...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => controller.searchQuery.value = value,
          ),
        ),
        Expanded(
          child: Obx(() {
            final rooms = controller.filteredRooms;
            if (rooms.isEmpty) {
              return const Center(child: Text('No messages found.'));
            }

            return RefreshIndicator(
              onRefresh: controller.loadRooms,
              child: ListView.separated(
                itemCount: rooms.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  final otherUser = room.otherUser(controller.userId ?? '');
                  return ListTile(
                    selected: controller.selectedRoom.value?.id == room.id,
                    leading: _UserAvatar(user: otherUser, size: 48),
                    title: Text(otherUser?.name ?? 'Unknown User'),
                    subtitle: Text(
                      room.lastMessage.isEmpty
                          ? 'No messages yet'
                          : room.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _formatDate(room.updatedAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if ((otherUser?.role ?? '').isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _roleLabel(otherUser!.role!),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    onTap: () => controller.selectRoom(room),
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
    if (now.difference(local).inHours < 24) {
      return DateFormat('HH:mm').format(local);
    }
    if (now.difference(local).inDays < 7) {
      return '${now.difference(local).inDays}d';
    }
    return DateFormat('dd MMM').format(local);
  }

  String _roleLabel(String role) {
    if (role.isEmpty) return '';
    return '${role[0].toUpperCase()}${role.substring(1)}';
  }
}

class _ChatArea extends StatelessWidget {
  const _ChatArea({required this.controller, required this.showHeader});

  final MessagingController controller;
  final bool showHeader;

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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                _UserAvatar(user: otherUser, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    otherUser?.name ?? 'Conversation',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Obx(() {
            if (controller.isLoadingMessages.value &&
                controller.messages.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            return Column(
              children: [
                if (controller.hasMoreMessages.value)
                  TextButton(
                    onPressed: controller.isLoadingMore.value
                        ? null
                        : controller.loadOlderMessages,
                    child: Text(
                      controller.isLoadingMore.value
                          ? 'Loading...'
                          : 'Load older messages',
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: controller.messages.length,
                    itemBuilder: (context, index) {
                      final message = controller.messages[index];
                      final isOwn = message.userId?.id == controller.userId;
                      return _MessageBubble(message: message, isOwn: isOwn);
                    },
                  ),
                ),
              ],
            );
          }),
        ),
        _MessageComposer(controller: controller),
      ],
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.user, required this.size});

  final MessageUserModel? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user?.avatarUrl?.trim() ?? '';
    final initial = (user?.name?.isNotEmpty ?? false)
        ? user!.name![0].toUpperCase()
        : 'U';

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: size / 2,
            backgroundImage: avatarUrl.isNotEmpty
                ? NetworkImage(avatarUrl)
                : null,
            child: avatarUrl.isEmpty ? Text(initial) : null,
          ),
          Positioned(
            right: 0,
            bottom: 1,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFF2ECC71),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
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
        const Expanded(child: SizedBox.expand()),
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
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.attachments.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(controller.attachments.length, (
                    index,
                  ) {
                    final file = controller.attachments[index];
                    return Chip(
                      label: Text(file.name, overflow: TextOverflow.ellipsis),
                      onDeleted: () => controller.removeAttachment(index),
                    );
                  }),
                ),
              ),
            Row(
              children: [
                IconButton(
                  onPressed: controller.pickAttachments,
                  icon: const Icon(Icons.attach_file),
                ),
                Expanded(
                  child: TextField(
                    maxLength: 5000,
                    controller: controller.messageController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Type your message',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: controller.isSending.value
                      ? null
                      : controller.sendMessage,
                  icon: controller.isSending.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, size: 18),
                  label: const Text('Send'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      );
    });
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isOwn});

  final ChatMessageModel message;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isOwn ? Colors.blue.shade600 : Colors.grey.shade200;
    final textColor = isOwn ? Colors.white : Colors.black87;

    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: isOwn
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.message.trim().isNotEmpty)
              Text(
                message.message,
                style: TextStyle(color: textColor, height: 1.4),
              ),
            if (message.files.isNotEmpty) ...[
              if (message.message.trim().isNotEmpty) const SizedBox(height: 8),
              for (final file in message.files)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    file.filename,
                    style: TextStyle(
                      color: textColor,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 6),
            Text(
              _formatMessageTime(message.createdAt),
              style: TextStyle(
                color: isOwn ? Colors.white70 : Colors.black54,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMessageTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return DateFormat('dd MMM, hh:mm a').format(dateTime.toLocal());
  }
}
