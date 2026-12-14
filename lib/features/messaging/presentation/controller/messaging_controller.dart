import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/services/socket_service.dart';

import '../../data/models/chat_message_model.dart';
import '../../data/models/message_room_model.dart';
import '../../data/repositories/messaging_repository.dart';

class MessagingController extends GetxController {
  MessagingController(
    this._repository,
    this._authStorageService,
    this._socketService,
  );

  final MessagingRepository _repository;
  final AuthStorageService _authStorageService;
  final SocketService _socketService;

  final rooms = <MessageRoomModel>[].obs;
  final messages = <ChatMessageModel>[].obs;
  final selectedRoom = Rxn<MessageRoomModel>();
  final attachments = <PlatformFile>[].obs;
  final searchQuery = ''.obs;
  final messageController = TextEditingController();

  final isLoadingRooms = false.obs;
  final isLoadingMessages = false.obs;
  final isLoadingMore = false.obs;
  final isSending = false.obs;
  final hasMoreMessages = true.obs;
  final error = RxnString();
  final unreadCount = 0.obs;

  int _currentPage = 0;
  int _totalPages = 1;
  String? _userId;
  String? _userRole;
  String? _joinedRoomId;
  Function(dynamic)? _newMessageHandler;
  Function(dynamic)? _unreadCountHandler;
  Function(dynamic)? _inviteUpdatedHandler;
  String? _pendingRecipientUserId;

  final isOpeningConversation = false.obs;

  String? get userId => _userId;
  String? get userRole => _userRole;
  bool get isCandidate => _userRole == 'candidate';
  bool get isInviter => _userRole == 'recruiter' || _userRole == 'company';

  /// Candidate setting: whether recruiters may send job invitations.
  final allowJobInvites = true.obs;
  final decliningInviteIds = <String>{}.obs;
  bool get hasPendingRecipient =>
      _pendingRecipientUserId != null && _pendingRecipientUserId!.isNotEmpty;

  List<MessageRoomModel> get filteredRooms {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return rooms;

    return rooms.where((room) {
      final otherUser = room.otherUser(_userId ?? '');
      return (otherUser?.name?.toLowerCase() ?? '').contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _initialize();
  }

  Future<void> _initialize() async {
    _userId = await _authStorageService.getUserId();
    _userRole = await _authStorageService.getUserRole();
    if ((_userId ?? '').isEmpty || (_userRole ?? '').isEmpty) return;

    _newMessageHandler = (payload) {
      if (payload is! Map) return;
      final newMessage = ChatMessageModel.fromJson(
        payload.cast<String, dynamic>(),
      );
      if (newMessage.id.isEmpty || newMessage.roomId.isEmpty) return;

      _upsertRoomPreview(
        roomId: newMessage.roomId,
        lastMessage: _previewOf(newMessage),
      );

      if (selectedRoom.value?.id == newMessage.roomId) {
        final exists = messages.any((item) => item.id == newMessage.id);
        if (!exists) {
          messages.add(newMessage);
        }
        markSelectedRoomRead();
      }
    };

    _unreadCountHandler = (payload) {
      final value = payload is Map ? payload['count'] : payload;
      final count = value is int ? value : int.tryParse('$value');
      if (count != null) unreadCount.value = count;
    };

    _inviteUpdatedHandler = (payload) {
      final roomId = payload is Map ? payload['roomId']?.toString() : null;
      if (roomId != null && roomId == selectedRoom.value?.id) {
        refreshInvites();
      }
    };

    _socketService.on('newMessage', _newMessageHandler!);
    _socketService.on('msg_count', _unreadCountHandler!);
    _socketService.on('jobInviteUpdated', _inviteUpdatedHandler!);
    _socketService.joinNotification(_userId!);
    await Future.wait([
      loadRooms(),
      loadUnreadCount(),
      if (isCandidate) loadInvitePreference(),
    ]);
  }

  String _previewOf(ChatMessageModel message) {
    final invite = message.jobInvite;
    if (invite != null) {
      return 'Job invitation: ${invite.job?.title ?? 'a job'}';
    }
    return message.message.trim().isNotEmpty ? message.message : 'Attachment';
  }

  Future<void> loadInvitePreference() async {
    try {
      allowJobInvites.value = await _repository.fetchAllowJobInvites();
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> setAllowJobInvites(bool allow) async {
    final previous = allowJobInvites.value;
    allowJobInvites.value = allow;
    try {
      await _repository.updateAllowJobInvites(allow);
      Get.snackbar(
        allow ? 'Job invitations on' : 'Job invitations off',
        allow
            ? 'Recruiters can invite you to apply for jobs.'
            : 'Recruiters can no longer send you job invitations.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      allowJobInvites.value = previous;
      Get.snackbar(
        'Not saved',
        'Could not save your setting. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// Re-reads the newest page so invite cards show their latest status.
  Future<void> refreshInvites() async {
    final room = selectedRoom.value;
    if (room == null) return;
    try {
      final response = await _repository.fetchMessages(
        roomId: room.id,
        page: 1,
      );
      if (selectedRoom.value?.id != room.id) return;
      final fresh = {
        for (final m in response.data)
          if (m.jobInvite != null) m.id: m.jobInvite,
      };
      for (var i = 0; i < messages.length; i++) {
        final invite = fresh[messages[i].id];
        if (invite != null) messages[i] = messages[i].withJobInvite(invite);
      }
    } catch (e) {
      error.value = e.toString();
    }
  }

  /// The candidate's "Not interested" answer to an invitation.
  Future<void> declineInvite(ChatMessageModel message) async {
    final invite = message.jobInvite;
    if (invite == null || decliningInviteIds.contains(invite.id)) return;
    decliningInviteIds.add(invite.id);
    try {
      await _repository.declineJobInvite(invite.id);
      final index = messages.indexWhere((m) => m.id == message.id);
      if (index != -1) {
        messages[index] = messages[index].withJobInvite(
          invite.copyWith(status: 'declined'),
        );
      }
      Get.snackbar(
        'Thanks',
        "We've let them know.",
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Not updated',
        MessagingRepository.errorMessage(e, 'Please try again.'),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      decliningInviteIds.remove(invite.id);
    }
  }

  /// Opens a conversation by id, e.g. from a notification or after an invite.
  Future<void> openRoomById(String roomId) async {
    if (roomId.isEmpty) return;
    isOpeningConversation.value = true;
    try {
      _userId ??= await _authStorageService.getUserId();
      _userRole ??= await _authStorageService.getUserRole();
      await loadRooms();
      final room = rooms.firstWhereOrNull((r) => r.id == roomId);
      if (room != null) await selectRoom(room);
    } finally {
      isOpeningConversation.value = false;
    }
  }

  Future<void> loadUnreadCount() async {
    try {
      unreadCount.value = await _repository.fetchUnreadCount();
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> loadRooms() async {
    if ((_userId ?? '').isEmpty || (_userRole ?? '').isEmpty) return;

    isLoadingRooms.value = true;
    error.value = null;
    try {
      final fetched = await _repository.fetchRooms(
        role: _userRole!,
        userId: _userId!,
      );
      rooms.assignAll(fetched);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoadingRooms.value = false;
    }
  }

  /// Create-or-open a conversation with [otherUserId] (e.g. a candidate a
  /// recruiter is viewing) and select it. Safe to call right after navigating
  /// to the messaging screen.
  Future<void> openConversationWith(String otherUserId) async {
    if (otherUserId.isEmpty) return;
    closeConversation();
    _pendingRecipientUserId = otherUserId;
    isOpeningConversation.value = true;
    try {
      _userId ??= await _authStorageService.getUserId();
      _userRole ??= await _authStorageService.getUserRole();

      await loadRooms();

      final target = _findRoomByOtherUser(otherUserId);
      if (target != null) {
        // When this profile already has a conversation, show it in the room
        // list first. The user opens the history by tapping that conversation.
        _pendingRecipientUserId = null;
      }
    } finally {
      isOpeningConversation.value = false;
    }
  }

  void closeConversation() {
    if (_joinedRoomId != null) {
      _socketService.leaveRoom(_joinedRoomId!);
      _joinedRoomId = null;
    }
    selectedRoom.value = null;
    messages.clear();
    attachments.clear();
    messageController.clear();
  }

  MessageRoomModel? _findRoomByOtherUser(String otherUserId) {
    final me = _userId ?? '';
    for (final room in rooms) {
      if (room.otherUser(me)?.id == otherUserId) return room;
    }
    return null;
  }

  Future<void> selectRoom(MessageRoomModel room) async {
    if (_joinedRoomId != null && _joinedRoomId != room.id) {
      _socketService.leaveRoom(_joinedRoomId!);
    }

    selectedRoom.value = room;
    _pendingRecipientUserId = null;
    messages.clear();
    attachments.clear();
    messageController.clear();
    _currentPage = 0;
    _totalPages = 1;
    hasMoreMessages.value = true;

    _joinedRoomId = room.id;
    _socketService.joinRoom(room.id);
    await loadMessages(reset: true);
    await markSelectedRoomRead();
  }

  Future<void> markSelectedRoomRead() async {
    final roomId = selectedRoom.value?.id;
    if (roomId == null || roomId.isEmpty) return;
    try {
      unreadCount.value = await _repository.markRoomRead(roomId);
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> loadMessages({bool reset = false}) async {
    final room = selectedRoom.value;
    if (room == null) return;

    if (reset) {
      isLoadingMessages.value = true;
      _currentPage = 0;
      _totalPages = 1;
      hasMoreMessages.value = true;
      messages.clear();
    } else {
      if (!hasMoreMessages.value || isLoadingMore.value) return;
      isLoadingMore.value = true;
    }

    try {
      final nextPage = _currentPage + 1;
      final response = await _repository.fetchMessages(
        roomId: room.id,
        page: nextPage,
      );

      _currentPage = response.page;
      _totalPages = response.totalPages;
      hasMoreMessages.value = _currentPage < _totalPages;

      final pageMessages = response.data.reversed.toList();
      if (reset) {
        messages.assignAll(pageMessages);
      } else {
        messages.insertAll(0, pageMessages);
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoadingMessages.value = false;
      isLoadingMore.value = false;
    }
  }

  Future<void> loadOlderMessages() async {
    await loadMessages(reset: false);
  }

  Future<void> pickAttachments() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: false,
      type: FileType.any,
    );

    if (result != null) {
      attachments.assignAll(
        result.files.where(
          (item) => item.path != null && item.path!.isNotEmpty,
        ),
      );
    }
  }

  void removeAttachment(int index) {
    attachments.removeAt(index);
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty && attachments.isEmpty) return;

    _userId ??= await _authStorageService.getUserId();
    if ((_userId ?? '').isEmpty) return;

    var room = selectedRoom.value;
    final draftAttachments = List<PlatformFile>.from(attachments);

    isSending.value = true;
    try {
      if (room == null) {
        final recipientId = _pendingRecipientUserId;
        if (recipientId == null || recipientId.isEmpty) return;

        // Do not create empty rooms when the profile is first opened. The room
        // is created only when the recruiter/company actually presses Send.
        await _repository.createRoom(
          otherUserId: recipientId,
          currentUserId: _userId!,
          currentUserRole: _userRole ?? '',
        );
        await loadRooms();
        room = _findRoomByOtherUser(recipientId);
        if (room == null) {
          throw StateError('Conversation could not be created');
        }

        await selectRoom(room);
        messageController.text = text;
        attachments.assignAll(draftAttachments);
      }

      final files = draftAttachments
          .where((item) => item.path != null && item.path!.isNotEmpty)
          .map((item) => File(item.path!))
          .toList();

      final response = await _repository.sendMessage(
        userId: _userId!,
        roomId: room.id,
        message: text,
        files: files,
      );

      if (response != null) {
        final exists = messages.any((item) => item.id == response.id);
        if (!exists) {
          messages.add(response);
        }
      }

      _upsertRoomPreview(
        roomId: room.id,
        lastMessage: text.isNotEmpty ? text : 'Attachment',
      );

      messageController.clear();
      attachments.clear();
    } catch (e) {
      error.value = e.toString();
      Get.snackbar(
        'Message not sent',
        'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSending.value = false;
    }
  }

  void _upsertRoomPreview({
    required String roomId,
    required String lastMessage,
  }) {
    final index = rooms.indexWhere((room) => room.id == roomId);
    if (index == -1) return;

    final updated = rooms[index].copyWith(
      lastMessage: lastMessage,
      updatedAt: DateTime.now().toUtc(),
    );
    rooms.removeAt(index);
    rooms.insert(0, updated);

    if (selectedRoom.value?.id == roomId) {
      selectedRoom.value = updated;
    }
  }

  @override
  void onClose() {
    if (_joinedRoomId != null) {
      _socketService.leaveRoom(_joinedRoomId!);
    }
    if (_newMessageHandler != null) {
      _socketService.off('newMessage', _newMessageHandler!);
    }
    if (_unreadCountHandler != null) {
      _socketService.off('msg_count', _unreadCountHandler!);
    }
    if (_inviteUpdatedHandler != null) {
      _socketService.off('jobInviteUpdated', _inviteUpdatedHandler!);
    }
    messageController.dispose();
    super.onClose();
  }
}
