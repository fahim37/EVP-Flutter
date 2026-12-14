import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/constants/key_constants.dart';
import '../../../../core/network/services/secure_store_services.dart';
import '../models/chat_message_model.dart';
import '../models/job_invite_model.dart';
import '../models/message_room_model.dart';

class MessagingRepository {
  MessagingRepository({SecureStoreServices? secureStoreServices})
    : _secureStoreServices = secureStoreServices ?? SecureStoreServices();

  final SecureStoreServices _secureStoreServices;

  Future<Dio> _dio({bool multipart = false}) async {
    final dio = Dio();
    dio.options.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': multipart ? 'multipart/form-data' : 'application/json',
    });
    final token = await _secureStoreServices.retrieveData(
      KeyConstants.accessToken,
    );
    if (token != null && token.isNotEmpty) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('Messaging API -> ${options.method} ${options.uri}');
          handler.next(options);
        },
        onError: (error, handler) {
          debugPrint(
            'Messaging API error -> ${error.response?.statusCode} '
            '${error.requestOptions.uri}: ${error.response?.data}',
          );
          handler.next(error);
        },
      ),
    );
    return dio;
  }

  /// Creates a conversation while sending both the authenticated identity and
  /// legacy participant fields, keeping old and new backend deployments
  /// compatible. Returns null for an already-existing room (HTTP 409).
  Future<String?> createRoom({
    required String otherUserId,
    required String currentUserId,
    required String currentUserRole,
  }) async {
    final dio = await _dio();
    final requestData = <String, dynamic>{'userId': otherUserId};
    if (currentUserRole == 'recruiter') {
      requestData['recruiterId'] = currentUserId;
    } else if (currentUserRole == 'company') {
      requestData['companyId'] = currentUserId;
    }
    try {
      final response = await dio.post(
        ApiConstants.messaging.createRoom,
        data: requestData,
      );
      final responseData = response.data is Map ? response.data['data'] : null;
      final id = responseData is Map
          ? (responseData['_id'] ?? responseData['id'])
          : null;
      return id?.toString();
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) return null;
      rethrow;
    }
  }

  Future<List<MessageRoomModel>> fetchRooms({
    required String role,
    required String userId,
  }) async {
    final dio = await _dio();
    final response = await dio.get(
      ApiConstants.messaging.rooms(role: role, userId: userId),
    );
    final data = response.data is Map<String, dynamic>
        ? response.data['data']
        : null;
    if (data is! List) {
      return <MessageRoomModel>[];
    }

    return data
        .whereType<Map>()
        .map((item) => MessageRoomModel.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<int> fetchUnreadCount() async {
    final dio = await _dio();
    final response = await dio.get(ApiConstants.messaging.unreadCount);
    final data = response.data is Map ? response.data['data'] : null;
    final count = data is Map ? data['count'] : null;
    return count is int ? count : int.tryParse('$count') ?? 0;
  }

  Future<int> markRoomRead(String roomId) async {
    final dio = await _dio();
    final response = await dio.patch(
      ApiConstants.messaging.markRoomRead(roomId),
    );
    final data = response.data is Map ? response.data['data'] : null;
    final count = data is Map ? data['count'] : null;
    return count is int ? count : int.tryParse('$count') ?? 0;
  }

  Future<PagedMessagesModel> fetchMessages({
    required String roomId,
    required int page,
    int limit = 20,
  }) async {
    final dio = await _dio();
    final response = await dio.get(
      ApiConstants.messaging.roomMessages(
        roomId: roomId,
        page: page,
        limit: limit,
      ),
    );

    if (response.data is Map<String, dynamic>) {
      return PagedMessagesModel.fromJson(response.data);
    }
    return PagedMessagesModel(data: const [], page: 1, totalPages: 1);
  }

  Future<ChatMessageModel?> sendMessage({
    required String userId,
    required String roomId,
    required String message,
    required List<File> files,
  }) async {
    final dio = await _dio(multipart: true);
    final formData = FormData.fromMap({
      'userId': userId,
      'roomId': roomId,
      'message': message,
      'files': [
        for (final file in files)
          await MultipartFile.fromFile(
            file.path,
            filename: file.path.split(Platform.pathSeparator).last,
          ),
      ],
    });

    final response = await dio.post(
      ApiConstants.messaging.sendMessage,
      data: formData,
    );

    final data = response.data is Map<String, dynamic>
        ? response.data['data']
        : null;
    if (data is Map<String, dynamic>) {
      return ChatMessageModel.fromJson(data);
    }
    return null;
  }

  /// Server message from a failed request, for showing to the user.
  static String errorMessage(Object error, String fallback) {
    if (error is DioException) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      if (message != null && message.trim().isNotEmpty) return message;
    }
    return fallback;
  }

  /// The signed-in recruiter's or company's open jobs for [candidateId].
  Future<InvitableJobsResult> fetchInvitableJobs(String candidateId) async {
    final dio = await _dio();
    final response = await dio.get(
      ApiConstants.jobInvites.invitableJobs(candidateId),
    );
    final data = response.data is Map ? response.data['data'] : null;
    return InvitableJobsResult.fromJson(
      data is Map ? data.cast<String, dynamic>() : <String, dynamic>{},
    );
  }

  /// Sends a job invitation and returns the id of the chat it was posted in.
  Future<String> sendJobInvite({
    required String candidateId,
    required String jobId,
    String note = '',
  }) async {
    final dio = await _dio();
    final response = await dio.post(
      ApiConstants.jobInvites.create,
      data: {'candidateId': candidateId, 'jobId': jobId, 'note': note.trim()},
    );
    final data = response.data is Map ? response.data['data'] : null;
    return data is Map ? '${data['roomId'] ?? ''}' : '';
  }

  /// The candidate's "not interested" answer to an invitation.
  Future<void> declineJobInvite(String inviteId) async {
    final dio = await _dio();
    await dio.patch(ApiConstants.jobInvites.decline(inviteId));
  }

  Future<bool> fetchAllowJobInvites() async {
    final dio = await _dio();
    final response = await dio.get(ApiConstants.jobInvites.preferences);
    final data = response.data is Map ? response.data['data'] : null;
    return !(data is Map && data['allowJobInvites'] == false);
  }

  Future<void> updateAllowJobInvites(bool allow) async {
    final dio = await _dio();
    await dio.patch(
      ApiConstants.jobInvites.preferences,
      data: {'allowJobInvites': allow},
    );
  }
}
