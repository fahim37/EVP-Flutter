class ApiConstants {
  /// [Base Configuration]
  // static const String baseDomain = 'http://10.10.26.127:5002';
  static const String baseDomain = 'https://api.evpitch.com';
  static const String baseUrl = '$baseDomain/api/v1';
  static const String socketUrl = baseDomain;

  /// Public website base, used to build shareable profile links
  /// (e.g. `$webBaseUrl/rp/<slug>` for a recruiter).
  static const String webBaseUrl = 'https://evpitch.com';

  /// Public list of all subscription plans (the same one the website shows).
  static const String subscriptionPlans = '$baseUrl/subscription/plans';

  // add by zafor
  // static const String baseDomain = 'https://api.evpitch.com';
  // static const String baseDomain = 'http://10.10.5.88:5001'; // zafor
  //add by zafor end

  //static const String baseDomain = 'https://api.evpitch.com';
  // static const String baseDomain = 'http://10.10.5.67:5001';//eshita
  // static const String baseDomain = 'http://10.10.5.53:5001';//eshita
  // static const String baseDomain = 'http://10.10.5.33:5001';//eshita

  // static const String baseUrl = '$baseDomain/api/v1';

  // static const String baseDomain = 'https://api.evpitch.com';
  // static const String baseDomain = 'http://10.10.5.3:5000'; // iftikhar
  // static const String baseUrl = '$baseDomain/api/v1';

  /// [Headers]
  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Map<String, String> authHeaders(String token) => {
    ...defaultHeaders,
    'Authorization': 'Bearer $token',
  };

  static Map<String, String> get multipartHeaders => {
    'Accept': 'application/json',
    // Content-Type will be set automatically for multipart
  };

  /// [Endpoint Groups]
  static AuthEndpoints get auth => AuthEndpoints();

  static UserEndpoints get user => UserEndpoints();
  static NotificationEndpoints get notification => NotificationEndpoints();
  static MessagingEndpoints get messaging => MessagingEndpoints();
  static JobInviteEndpoints get jobInvites => JobInviteEndpoints();
  static BookmarkEndpoints get bookmarks => BookmarkEndpoints();

  static TeamEndpointcs get team => TeamEndpointcs();
  static LeagueEndpoints get league => LeagueEndpoints();

  static ContactEndpoints get contact => ContactEndpoints();

  static PaymentEndpoints get payment => PaymentEndpoints();
  static RecruiterAccountApi get recruiter => RecruiterAccountApi();
  static JobEndpoints get jobs => JobEndpoints();
  static ContentEndpoints get content => ContentEndpoints();
  static ElevatorPitchVideo get elevatorPitchVideo => ElevatorPitchVideo();
  static CategoryEndpoints get category => CategoryEndpoints();
  static AlluserEndpoints get allusers => AlluserEndpoints();
  static CompanyAccountApi get company => CompanyAccountApi();
  static ResumeEndpoints get resume => ResumeEndpoints();
  static SearchEndpoints get search => SearchEndpoints();
  static ChatbotEndpoints get chatbot => ChatbotEndpoints();
}

class ChatbotEndpoints {
  final String chat = '${ApiConstants.baseUrl}/chatbot/chat';
}

/// Global search endpoints (people + jobs), mirroring the web frontend's
/// GlobalSearch -> /all-users behaviour.
class SearchEndpoints {
  /// People search (candidate / recruiter / company). Returns the full filtered
  /// list (no server pagination). `q` is URL-encoded. `correction=1` asks the
  /// server to also say when it corrected the spelling.
  String people(String q) =>
      '${ApiConstants.baseUrl}/fetch/all/users?q=${Uri.encodeQueryComponent(q)}&correction=1';

  /// Job search. The backend reads the free-text param as `title` (NOT q/search)
  /// and paginates server-side.
  String jobs(String title, int page, int limit) =>
      '${ApiConstants.baseUrl}/jobs?title=${Uri.encodeQueryComponent(title)}&page=$page&limit=$limit';
}

class ResumeEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/create-resume';
  final String getResume = '$_base/get-resume';
  final String createResume = '$_base/create-resume';
  final String updateResume = '$_base/resume/update';
  final String uploadResume = '${ApiConstants.baseUrl}/resume';
  String userResumes(String userId) =>
      '${ApiConstants.baseUrl}/resume/user/$userId';
}

class JobEndpoints {
  String getJobs(int page, int limit, {String? search}) {
    String url = '${ApiConstants.baseUrl}/jobs?page=$page&limit=$limit';
    if (search != null && search.isNotEmpty) {
      // The backend job search reads `q` (`title` is legacy fallback).
      url += '&q=${Uri.encodeQueryComponent(search)}';
    }
    return url;
  }

  final String applyJob = '${ApiConstants.baseUrl}/applied-jobs';
  final String myAppliedJobIds =
      '${ApiConstants.baseUrl}/applied-jobs/me/job-ids';

  String aiFit(String jobId) =>
      '${ApiConstants.baseUrl}/jobs/${Uri.encodeComponent(jobId)}/ai-fit';
}

class RecruiterAccountApi {
  final String getCompany = '${ApiConstants.baseUrl}/all/companies';
  final String changePass = '${ApiConstants.baseUrl}/user/change-password';
  final String getCategory = '${ApiConstants.baseUrl}/category/job-category';
  final String getCurrency = '${ApiConstants.baseUrl}/courency';
  final String uploadVideo = '${ApiConstants.baseUrl}/all/companies';
  final String createJob = '${ApiConstants.baseUrl}/jobs';
  final String getJob = '${ApiConstants.baseUrl}/jobs/recruiter/company';
  final String connectCompany =
      '${ApiConstants.baseUrl}/company/apply-for-company-employee';
  final String leaveCompany =
      '${ApiConstants.baseUrl}/company/recruiter-leave-company';
  final String follow = '${ApiConstants.baseUrl}/following/follow';
  //final String yourJob = '${ApiConstants.baseUrl}/jobs/recruiter/company';

  static const String _base = '${ApiConstants.baseUrl}/recruiter';
  String createRecruiterAccount = '$_base/recruiter-account';
  String fetchRecruiterInfo(String userId) =>
      '$_base/recruiter-account/$userId';
  String updateRecruiter(String userId) => '$_base/recruiter-account/$userId';
  String getSingleJob(String jobId) => '${ApiConstants.baseUrl}/jobs/$jobId';
  String updateSingleJob(String jobId) =>
      '${ApiConstants.baseUrl}/jobs/update/$jobId';
  String updateArchieveJob(String jobId) =>
      '${ApiConstants.baseUrl}/jobs/$jobId/archive';
  String getPublicView(String slug) =>
      '${ApiConstants.baseUrl}/recruiter/recruiter-account/slug/$slug';
}

class ElevatorPitchVideo {
  static const String _base = '${ApiConstants.baseUrl}/elevator-pitch';

  String uploadVideo(String userId) => '$_base/video/upload-url?userId=$userId';

  String completeVideoUpload(String userId) =>
      '$_base/video/complete?userId=$userId';
  String deleteVideo(String userId) => '$_base/video?userId=$userId';
}

/// [Authentication Endpoints]
class AuthEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/user';

  final String login = '$_base/login';
  final String register = '$_base/register';
  final String verify = '$_base/verify';
  final String refreshToken = '${ApiConstants.baseUrl}/refresh-token';

  // Password Reset Flow
  final String resetPass = '$_base/forget'; // Send OTP for forgot password
  final String otpVerifyResetPassword =
      '$_base/verify-reset-otp'; // OTP verification for password reset
  final String resetPassword = '$_base/reset-password';
  final String otpVerifyRegister =
      '$_base/verify'; // OTP verification (register flow)
  final String changePassword =
      '$_base/change-password'; // Change password with old and new

  // Security Questions
  final String defaultSecurityQuestions =
      '${ApiConstants.baseUrl}/default-security-questions';
  final String securityAnswers = '${ApiConstants.baseUrl}/security-answers';
  final String verifySecurityAnswers =
      '${ApiConstants.baseUrl}/verify-security-answers';
  final String changeEmail = '${ApiConstants.baseUrl}/change-email';
  final String resetPasswordWithToken =
      '${ApiConstants.baseUrl}/security-answers/reset-password';

  get otpVerifyReset => null;
}

class UserEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/user';
  final String updateProfile = '$_base/update';
  final String getUserProfile = '$_base/profile';

  // Account actions
  final String deactivate = '$_base/deactivate';
  final String disable = '$_base/disable';

  // final String create = '$_base/create';
}

class NotificationEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/notifications';

  String list(String userId) => '$_base/$userId';
  String markAllRead(String userId) => '$_base/read/$userId';
  String markRead(String userId, String notificationId) =>
      '$_base/$userId/read/$notificationId';
}

class MessagingEndpoints {
  static const String _messageBase = '${ApiConstants.baseUrl}/message';
  static const String _roomBase = '${ApiConstants.baseUrl}/message-room';

  String get createRoom => '$_roomBase/create-message-room';

  String rooms({required String role, required String userId}) =>
      '$_roomBase/get-message-rooms?type=${Uri.encodeQueryComponent(role)}'
      '&userId=${Uri.encodeQueryComponent(userId)}';

  String get unreadCount => '$_messageBase/unread-count';

  String markRoomRead(String roomId) =>
      '$_messageBase/rooms/${Uri.encodeComponent(roomId)}/read';

  String roomMessages({
    required String roomId,
    required int page,
    required int limit,
  }) => '$_messageBase/$roomId?page=$page&limit=$limit';

  String get sendMessage => _messageBase;
}

class JobInviteEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/job-invites';

  String get create => _base;
  String get preferences => '$_base/preferences';

  String invitableJobs(String candidateId) =>
      '$_base/jobs?candidateId=${Uri.encodeQueryComponent(candidateId)}';

  String decline(String inviteId) =>
      '$_base/${Uri.encodeComponent(inviteId)}/decline';
}

class BookmarkEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/bookmarks';

  String get create => _base;
  String user(String userId) => '$_base/user/$userId';
  String get update => '$_base/update';
}

class TeamEndpointcs {
  static const String _base = '${ApiConstants.baseUrl}/team';

  final String create = '$_base/create';
}

class LeagueEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/league';

  final String getAllLeagues = '$_base/all-league';
}

class ContactEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/contact';
  // API endpoint is /contact/contact-us in the backend
  final String createContact = '$_base/contact-us';
}

class ContentEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/content';
  final String about = '$_base/about';
  final String privacy = '$_base/privacy';
  final String published = '$_base/published';
  // Terms endpoint - some environments spell it 'trems' accidentally; provide both keys
  final String terms = '$_base/terms';
  final String trems = '$_base/trems';

  String getContentByType(String type) => '$_base/$type';

  String getCustomPage(String type) => '$_base/${Uri.encodeComponent(type)}';
}

// New payment endpoints
class PaymentEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/payments';

  final String createPayment = '$_base/create-payment';

  final String confirmPayment = '$_base/confirm-payment';

  /// Links a native App Store / Google Play candidate subscription.
  final String verifyStorePurchase = '$_base/iap/verify';

  final String candidateSubscriptionStatus = '$_base/iap/candidate-status';

  String getUserPayments(String userId, int page, int limit) =>
      '$_base/user/$userId?page=$page&limit=$limit';
}

class CategoryEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/category';
  final String jobCategory = '$_base/job-category';
}

class AlluserEndpoints {
  static const String _base = '${ApiConstants.baseUrl}/all';
  final String alluser = '$_base/user';
}

class CompanyAccountApi {
  static const String _base = '${ApiConstants.baseUrl}/company';
  final String createcompany = '$_base';
  String fetchCompanyInfo(String userId) => '$_base/user/$userId';

  String fetchEmployee(String userId) =>
      '${ApiConstants.baseUrl}/company/company-employess/skills/$userId';

  String fetchUpdateInfo(String userId) => '$_base/$userId';

  String manageJobs(String companyId) =>
      '${ApiConstants.baseUrl}/all-jobs-for-company/company/$companyId';

  final String connectRecruiter = '$_base/add-employee-to-company';
  final String recruiterInvites = '$_base/recruiter-invites';
  final String sentInvites = '$_base/sent-invites';
  final String removeRecruiter = '$_base/remove-employee-to-company';
  String archiveJobs(String jobId) =>
      '${ApiConstants.baseUrl}/jobs/$jobId/archive';
  String applicantJob(String jobId) =>
      '${ApiConstants.baseUrl}/applied-jobs/job/$jobId';
  String topMatches(String jobId) =>
      '${ApiConstants.baseUrl}/applied-jobs/job/$jobId/top-matches';
  final String candidateResume =
      '${ApiConstants.baseUrl}/create-resume/get-resume/anjolie-reed';
  String status(String jobId) =>
      '${ApiConstants.baseUrl}/applied-jobs/$jobId/status';

  String fetchResume(String candidateUserId) =>
      '${ApiConstants.baseUrl}/resume/user/$candidateUserId';

  String updateRecCompany(String recId) =>
      '${ApiConstants.baseUrl}/company/update-company-employee/$recId';

  final String getJobUsage = '${ApiConstants.baseUrl}/jobs/posting/usage';
  String getAllSearchUser(String q) =>
      '${ApiConstants.baseUrl}/fetch/all/users?q=$q';
  //  String getPublicView(String slug) = '${ApiConstants.baseUrl}/company/companies/slug/$slug';

  String getPublicView(String slug) =>
      '${ApiConstants.baseUrl}/company/companies/slug/$slug';

  String getPulicJobs(String companyId) =>
      '${ApiConstants.baseUrl}/all-jobs/company/$companyId';

  String getCandidatePublicView(String slug) =>
      '${ApiConstants.baseUrl}/create-resume/get-resume/$slug';
}
