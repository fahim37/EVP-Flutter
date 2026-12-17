import 'dart:convert';
import 'dart:io';

import '../../contracts/web/multipart_payload.dart';
import '../api_client.dart';
import '../constants/api_constants.dart';
import 'auth_storage_service.dart';

enum ProfileImageRole { candidate, recruiter, company }

enum ProfileImageKind { photo, cover }

class ProfileImageException implements Exception {
  const ProfileImageException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Saves or removes one profile picture on its own, without sending the rest
/// of the profile. Same requests as the website (lib/profile-images.ts).
class ProfileImageService {
  ProfileImageService({ApiClient? apiClient, AuthStorageService? authStorage})
    : _api = apiClient ?? ApiClient(),
      _auth = authStorage ?? AuthStorageService();

  final ApiClient _api;
  final AuthStorageService _auth;

  Future<void> save(
    ProfileImageRole role,
    ProfileImageKind kind,
    File file,
  ) async {
    if (kind == ProfileImageKind.photo) {
      // Updates the account picture and the role's own profile together.
      final payload = MultipartPayload()..putFile('photo', file);
      return _patch(ApiConstants.user.updateProfile, payload);
    }
    final payload = MultipartPayload()..putFile('banner', file);
    switch (role) {
      case ProfileImageRole.candidate:
        return _patch(ApiConstants.resume.updateResume, payload);
      case ProfileImageRole.recruiter:
        return _patch(
          ApiConstants.recruiter.updateRecruiter(await _userId()),
          payload,
        );
      case ProfileImageRole.company:
        return _updateCompany(payload);
    }
  }

  Future<void> remove(ProfileImageRole role, ProfileImageKind kind) async {
    final isPhoto = kind == ProfileImageKind.photo;
    switch (role) {
      case ProfileImageRole.candidate:
        _check(
          await _api.delete<Object?>(
            '${ApiConstants.baseUrl}/create-resume/resume/image/'
            '${isPhoto ? 'photo' : 'banner'}',
            fromJsonT: (json) => json,
          ),
        );
      case ProfileImageRole.recruiter:
        await _patch(
          ApiConstants.recruiter.updateRecruiter(await _userId()),
          MultipartPayload()..putField(isPhoto ? 'photo' : 'banner', ''),
        );
      case ProfileImageRole.company:
        await _updateCompany(
          MultipartPayload()..putField(isPhoto ? 'clogo' : 'banner', ''),
        );
    }
  }

  /// The company endpoint replaces links and services on every update, even
  /// when they are left out, so they are read first and sent back unchanged.
  Future<void> _updateCompany(MultipartPayload payload) async {
    final found = await _api.get<Object?>(
      '${ApiConstants.baseUrl}/company/user/${await _userId()}',
      fromJsonT: (json) => json,
    );
    final data = found.fold(
      (failure) => throw ProfileImageException(failure.message),
      (success) => success.data,
    );
    final companies = data is Map ? data['companies'] : null;
    final company = companies is List && companies.isNotEmpty
        ? companies.first
        : null;
    if (company is! Map || company['_id'] == null) {
      throw const ProfileImageException('Company profile not found.');
    }
    payload
      ..putField('sLink', jsonEncode(company['sLink'] ?? const []))
      ..putField('service', jsonEncode(company['service'] ?? const []));
    _check(
      await _api.put<Object?>(
        '${ApiConstants.baseUrl}/company/${company['_id']}',
        formData: await payload.toFormData(),
        isFormData: true,
        fromJsonT: (json) => json,
      ),
    );
  }

  Future<void> _patch(String endpoint, MultipartPayload payload) async =>
      _check(
        await _api.patch<Object?>(
          endpoint,
          formData: await payload.toFormData(),
          isFormData: true,
          fromJsonT: (json) => json,
        ),
      );

  void _check(dynamic result) => result.fold(
    (failure) => throw ProfileImageException(failure.message as String),
    (_) {},
  );

  Future<String> _userId() async {
    final id = await _auth.getUserId();
    if (id == null || id.isEmpty) {
      throw const ProfileImageException('Please log in again.');
    }
    return id;
  }
}
