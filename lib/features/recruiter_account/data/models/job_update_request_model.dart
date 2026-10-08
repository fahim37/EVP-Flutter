class UpdateJobRequest {
  UpdateJobRequest({
    this.applicationRequirement,
    this.arcrivedJob,
    this.careerStage,
    this.compensation,
    this.createdAt,
    this.customQuestion,
    this.deadline,
    this.description,
    this.department,
    this.educationExperience,
    this.employementType,
    this.experience,
    this.expiryDate,
    this.expirationDateDays,
    this.extendExpiry,
    this.jobApprove,
    this.jobCategoryId,
    this.location,
    this.locationType,
    this.name,
    this.publishDate,
    this.website_Url,
    this.recruiterId,
    this.role,
    this.salaryRange,
    this.shift,
    this.status,
    this.title,
    this.updatedAt,
    this.userId,
    this.vacancy,
    this.id,
    this.companyId,
    this.responsibilities,
    this.benefits,
  });

  List<ApplicationRequirement>? applicationRequirement;
  bool? arcrivedJob;
  String? careerStage;
  String? compensation;
  String? createdAt;
  List<CustomQuestion>? customQuestion;
  String? deadline;
  String? description;
  String? department;
  List<dynamic>? educationExperience;
  String? employementType;
  String? experience;
  String? expiryDate;
  String? expirationDateDays;
  bool? extendExpiry;
  String? jobApprove;
  String? jobCategoryId;
  String? location;
  String? locationType;
  String? name;
  String? publishDate;
  String? website_Url;
  String? recruiterId;
  String? role;
  String? salaryRange;
  String? shift;
  String? status;
  String? title;
  String? updatedAt;
  String? userId;
  int? vacancy;
  String? id;
  String? companyId;
  List<String>? responsibilities;
  List<String>? benefits;

  factory UpdateJobRequest.fromJson(Map<String, dynamic> json) {
    return UpdateJobRequest(
      applicationRequirement: json['applicationRequirement'] != null
          ? List<ApplicationRequirement>.from(
              json['applicationRequirement'].map(
                (x) => ApplicationRequirement.fromJson(x),
              ),
            )
          : null,
      arcrivedJob: json['arcrivedJob'],
      website_Url: json['website_Url'] ?? json['companyUrl'],
      careerStage: json['career_Stage'],
      compensation: json['compensation'],
      createdAt: json['createdAt'],
      customQuestion: json['customQuestion'] != null
          ? List<CustomQuestion>.from(
              json['customQuestion'].map((x) => CustomQuestion.fromJson(x)),
            )
          : null,
      deadline: json['deadline'],
      description: json['description'],
      department: json['department'],
      educationExperience: json['educationExperience'],
      employementType: json['employement_Type'],
      experience: json['experience'],
      expiryDate: json['expiryDate'],
      expirationDateDays: json['expirationDate']?.toString(),
      extendExpiry: json['extendExpiry'],
      jobApprove: json['jobApprove'],
      jobCategoryId: json['jobCategoryId'],
      location: json['location'],
      locationType: json['location_Type'],
      name: json['name'],
      publishDate: json['publishDate'],
      recruiterId: json['recruiterId'],
      role: json['role'],
      salaryRange: json['salaryRange'],
      shift: json['shift'],
      status: json['status'],
      title: json['title'],
      updatedAt: json['updatedAt'],
      userId: json['userId'],
      vacancy: json['vacancy'],
      id: json['_id'],
      companyId: json['companyId'],
      responsibilities: (json['responsibilities'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList(),
      benefits: (json['benefits'] as List<dynamic>?)
          ?.map((item) => item.toString())
          .toList(),
    );
  }

  // PATCH requests preserve all omitted fields, including dates and approval.
  Map<String, dynamic> toJson() => {
    if (userId != null) 'userId': userId,
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (location != null) 'location': location,
    if (vacancy != null) 'vacancy': vacancy,
    if (experience != null) 'experience': experience,
    if (jobCategoryId != null && jobCategoryId!.isNotEmpty)
      'jobCategoryId': jobCategoryId,
    if (name != null) 'name': name,
    if (role != null) 'role': role,
    if (compensation != null) 'compensation': compensation,
    if (employementType != null && employementType!.isNotEmpty)
      'employement_Type': employementType,
    if (careerStage != null && careerStage!.isNotEmpty)
      'career_Stage': careerStage,
    if (locationType != null && locationType!.isNotEmpty)
      'location_Type': locationType,
    if (website_Url != null) 'website_Url': website_Url,
    if (salaryRange != null) 'salaryRange': salaryRange,
    if (shift != null) 'shift': shift,
    if (status != null) 'status': status,
    if (arcrivedJob != null) 'arcrivedJob': arcrivedJob,
    if (publishDate != null) 'publishDate': publishDate,
    if (deadline != null) 'deadline': deadline,
    if (expiryDate != null) 'expiryDate': expiryDate,
    if (expirationDateDays != null) 'expirationDate': expirationDateDays,
    if (extendExpiry != null) 'extendExpiry': extendExpiry,
    if (applicationRequirement != null)
      'applicationRequirement': applicationRequirement!
          .map((item) => item.toJson())
          .toList(),
    if (customQuestion != null)
      'customQuestion': customQuestion!.map((item) => item.toJson()).toList(),
    if (responsibilities != null) 'responsibilities': responsibilities,
    if (educationExperience != null) 'educationExperience': educationExperience,
    if (benefits != null) 'benefits': benefits,
  };
}

class ApplicationRequirement {
  ApplicationRequirement({this.requirement, this.status, this.id});

  String? requirement;
  String? status;
  String? id;

  factory ApplicationRequirement.fromJson(Map<String, dynamic> json) {
    return ApplicationRequirement(
      requirement: json['requirement'],
      status: json['status'],
      id: json['_id'],
    );
  }

  Map<String, dynamic> toJson() => {
    'requirement': requirement,
    'status': status,
    if (id != null) '_id': id,
  };
}

class CustomQuestion {
  CustomQuestion({this.question, this.id});

  String? question;
  String? id;

  factory CustomQuestion.fromJson(Map<String, dynamic> json) {
    return CustomQuestion(question: json['question'], id: json['_id']);
  }

  Map<String, dynamic> toJson() => {
    'question': question,
    if (id != null) '_id': id,
  };
}
