import 'dart:convert';
import 'dart:io';

import 'multipart_payload.dart';
import 'web_contract_utils.dart';

class WebSocialLinkInput {
  const WebSocialLinkInput({required this.label, required this.url});

  final String label;
  final String url;
}

class RecruiterAccountInput {
  const RecruiterAccountInput({
    required this.userId,
    required this.firstName,
    required this.sureName,
    required this.title,
    required this.bio,
    required this.country,
    required this.city,
    this.zipCode,
    this.emailAddress,
    this.phoneNumber,
    this.companyId,
    required this.socialLinks,
    this.photo,
    this.banner,
    this.removePhoto = false,
    this.removeBanner = false,
  });

  final String userId;
  final String firstName;
  final String sureName;
  final String title;
  final String bio;
  final String country;
  final String city;
  final String? zipCode;
  final String? emailAddress;
  final String? phoneNumber;
  final String? companyId;
  final List<WebSocialLinkInput> socialLinks;
  final File? photo;
  final File? banner;
  final bool removePhoto;
  final bool removeBanner;
}

class CompanyHonorInput {
  const CompanyHonorInput({
    this.id,
    required this.title,
    required this.programeName,
    required this.programeDate,
    required this.description,
  });

  final String? id;
  final String title;
  final String programeName;
  final String programeDate;
  final String description;

  Map<String, dynamic> toJson() => {
    if (nullIfBlank(id) != null) '_id': id!.trim(),
    'type': nullIfBlank(id) == null ? 'create' : 'update',
    'title': title,
    'programeName': programeName,
    'issuer': programeName,
    'programeDate': normalizeMonthYearToIso(programeDate),
    'description': description,
  };
}

class CompanyAccountInput {
  const CompanyAccountInput({
    required this.userId,
    required this.cname,
    required this.cemail,
    required this.aboutUs,
    required this.industry,
    required this.country,
    required this.city,
    required this.zipcode,
    required this.service,
    required this.employeesId,
    required this.awardsAndHonors,
    required this.socialLinks,
    this.clogo,
    this.banner,
    this.removeLogo = false,
    this.removeBanner = false,
  });

  final String userId;
  final String cname;
  final String cemail;
  final String aboutUs;
  final String industry;
  final String country;
  final String city;
  final String zipcode;
  final List<String> service;
  final List<String> employeesId;
  final List<CompanyHonorInput> awardsAndHonors;
  final List<WebSocialLinkInput> socialLinks;
  final File? clogo;
  final File? banner;
  final bool removeLogo;
  final bool removeBanner;
}

class RecruiterPayloadBuilder {
  static MultipartPayload buildCreate(RecruiterAccountInput input) {
    final payload = MultipartPayload();
    _fillRecruiterFields(payload, input, includeIdentityFields: true);
    return payload;
  }

  static MultipartPayload buildUpdate(RecruiterAccountInput input) {
    final payload = MultipartPayload();
    _fillRecruiterFields(payload, input, includeIdentityFields: false);
    return payload;
  }

  static void _fillRecruiterFields(
    MultipartPayload payload,
    RecruiterAccountInput input, {
    required bool includeIdentityFields,
  }) {
    payload.putField('userId', input.userId);
    payload.putField('firstName', input.firstName);
    payload.putField('sureName', input.sureName);
    payload.putField('title', input.title);
    payload.putField('bio', input.bio);
    payload.putField('country', input.country);
    payload.putField('city', input.city);

    if (includeIdentityFields) {
      payload.putField('emailAddress', input.emailAddress);
      payload.putField('phoneNumber', input.phoneNumber);
      payload.putField('zipCode', input.zipCode);
    } else if (nullIfBlank(input.zipCode) != null) {
      payload.putField('zipCode', input.zipCode);
    }

    if (nullIfBlank(input.companyId) != null) {
      payload.putField('companyId', input.companyId);
    }

    for (var index = 0; index < input.socialLinks.length; index++) {
      final link = input.socialLinks[index];
      payload.putField('sLink[$index][label]', link.label);
      payload.putField('sLink[$index][url]', link.url);
    }
    // No indexed fields reads as "unchanged" to the server, so on update say
    // "none" explicitly, or the last remaining link can never be removed.
    if (!includeIdentityFields && input.socialLinks.isEmpty) {
      payload.putField('sLink', '[]');
    }

    payload.putFile('photo', input.photo);
    payload.putFile('banner', input.banner);
    if (!includeIdentityFields) {
      if (input.removePhoto && input.photo == null) {
        payload.putField('photo', '');
      }
      if (input.removeBanner && input.banner == null) {
        payload.putField('banner', '');
      }
    }
  }
}

class CompanyPayloadBuilder {
  static MultipartPayload build(CompanyAccountInput input) {
    final payload = MultipartPayload();

    payload.putField('userId', input.userId);
    payload.putField('cname', input.cname);
    payload.putField('cemail', input.cemail);
    payload.putField('aboutUs', input.aboutUs);
    payload.putField('industry', input.industry);
    payload.putField('country', input.country);
    payload.putField('city', input.city);
    payload.putField('zipcode', input.zipcode);
    payload.putField('service', jsonEncode(input.service));
    payload.putField('employeesId', jsonEncode(input.employeesId));
    final honorsJson = encodeJsonList(
      input.awardsAndHonors.map((item) => item.toJson()).toList(),
    );
    payload.putField('awardsAndHonors', honorsJson);
    payload.putField('AwardsAndHonors', honorsJson);
    payload.putField('honors', honorsJson);
    payload.putField(
      'sLink',
      jsonEncode(
        input.socialLinks
            .map((link) => {'label': link.label, 'url': link.url})
            .toList(),
      ),
    );
    payload.putFile('clogo', input.clogo);
    payload.putFile('banner', input.banner);
    if (input.removeLogo && input.clogo == null) {
      payload.putField('clogo', '');
    }
    if (input.removeBanner && input.banner == null) {
      payload.putField('banner', '');
    }

    return payload;
  }
}
