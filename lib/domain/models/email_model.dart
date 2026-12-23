import 'package:flutter/material.dart';

enum EmailPriority {
  urgent,
  high,
  medium,
  low;

  String get label {
    switch (this) {
      case EmailPriority.urgent:
        return 'Urgent';
      case EmailPriority.high:
        return 'High';
      case EmailPriority.medium:
        return 'Medium';
      case EmailPriority.low:
        return 'Low';
    }
  }

  Color get color {
    switch (this) {
      case EmailPriority.urgent:
        return const Color(0xFFD32F2F);
      case EmailPriority.high:
        return const Color(0xFFE65100);
      case EmailPriority.medium:
        return const Color(0xFF1976D2);
      case EmailPriority.low:
        return const Color(0xFF607D8B);
    }
  }

  Color get bgColor {
    switch (this) {
      case EmailPriority.urgent:
        return const Color(0xFFFFEBEE);
      case EmailPriority.high:
        return const Color(0xFFFFF3E0);
      case EmailPriority.medium:
        return const Color(0xFFE3F2FD);
      case EmailPriority.low:
        return const Color(0xFFECEFF1);
    }
  }

  static EmailPriority fromString(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'urgent':
        return EmailPriority.urgent;
      case 'high':
        return EmailPriority.high;
      case 'low':
        return EmailPriority.low;
      default:
        return EmailPriority.medium;
    }
  }
}

enum EmailCategory {
  jobsInternships,
  interviews,
  university,
  assignmentsExams,
  scholarships,
  coursesCertifications,
  officialWork,
  personal,
  linkedIn,
  socialMedia,
  promotions,
  spam,
  other;

  String get label {
    switch (this) {
      case EmailCategory.jobsInternships:
        return 'Jobs & Internships';
      case EmailCategory.interviews:
        return 'Interviews';
      case EmailCategory.university:
        return 'University';
      case EmailCategory.assignmentsExams:
        return 'Assignments & Exams';
      case EmailCategory.scholarships:
        return 'Scholarships';
      case EmailCategory.coursesCertifications:
        return 'Courses & Certifications';
      case EmailCategory.officialWork:
        return 'Official Work Emails';
      case EmailCategory.personal:
        return 'Personal Emails';
      case EmailCategory.linkedIn:
        return 'LinkedIn';
      case EmailCategory.socialMedia:
        return 'Social Media';
      case EmailCategory.promotions:
        return 'Promotions';
      case EmailCategory.spam:
        return 'Spam';
      case EmailCategory.other:
        return 'Other Emails';
    }
  }

  String get shortLabel {
    switch (this) {
      case EmailCategory.jobsInternships:
        return 'Jobs';
      case EmailCategory.interviews:
        return 'Interviews';
      case EmailCategory.university:
        return 'University';
      case EmailCategory.assignmentsExams:
        return 'Exams';
      case EmailCategory.scholarships:
        return 'Scholarships';
      case EmailCategory.coursesCertifications:
        return 'Courses';
      case EmailCategory.officialWork:
        return 'Official';
      case EmailCategory.personal:
        return 'Personal';
      case EmailCategory.linkedIn:
        return 'LinkedIn';
      case EmailCategory.socialMedia:
        return 'Social';
      case EmailCategory.promotions:
        return 'Promos';
      case EmailCategory.spam:
        return 'Spam';
      case EmailCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case EmailCategory.jobsInternships:
        return Icons.work_outline_rounded;
      case EmailCategory.interviews:
        return Icons.event_available_rounded;
      case EmailCategory.university:
        return Icons.school_outlined;
      case EmailCategory.assignmentsExams:
        return Icons.assignment_outlined;
      case EmailCategory.scholarships:
        return Icons.emoji_events_outlined;
      case EmailCategory.coursesCertifications:
        return Icons.workspace_premium_outlined;
      case EmailCategory.officialWork:
        return Icons.business_center_outlined;
      case EmailCategory.personal:
        return Icons.person_outline_rounded;
      case EmailCategory.linkedIn:
        return Icons.badge_outlined;
      case EmailCategory.socialMedia:
        return Icons.public_rounded;
      case EmailCategory.promotions:
        return Icons.local_offer_outlined;
      case EmailCategory.spam:
        return Icons.report_gmailerrorred_rounded;
      case EmailCategory.other:
        return Icons.mail_outline_rounded;
    }
  }

  Color get color {
    switch (this) {
      case EmailCategory.jobsInternships:
        return const Color(0xFF1565C0);
      case EmailCategory.interviews:
        return const Color(0xFFD32F2F);
      case EmailCategory.university:
        return const Color(0xFF2E7D32);
      case EmailCategory.assignmentsExams:
        return const Color(0xFFE65100);
      case EmailCategory.scholarships:
        return const Color(0xFF6A1B9A);
      case EmailCategory.coursesCertifications:
        return const Color(0xFF00838F);
      case EmailCategory.officialWork:
        return const Color(0xFF283593);
      case EmailCategory.personal:
        return const Color(0xFFAD1457);
      case EmailCategory.linkedIn:
        return const Color(0xFF0A66C2);
      case EmailCategory.socialMedia:
        return const Color(0xFF78909C);
      case EmailCategory.promotions:
        return const Color(0xFF8D6E63);
      case EmailCategory.spam:
        return const Color(0xFFC62828);
      case EmailCategory.other:
        return const Color(0xFF546E7A);
    }
  }

  Color get bgColor {
    return color.withValues(alpha: 0.12);
  }

  bool get defaultNotify {
    switch (this) {
      case EmailCategory.jobsInternships:
      case EmailCategory.interviews:
      case EmailCategory.university:
      case EmailCategory.assignmentsExams:
      case EmailCategory.scholarships:
      case EmailCategory.coursesCertifications:
      case EmailCategory.officialWork:
      case EmailCategory.personal:
      case EmailCategory.linkedIn:
        return true;
      case EmailCategory.socialMedia:
      case EmailCategory.promotions:
      case EmailCategory.spam:
      case EmailCategory.other:
        return false;
    }
  }

  static EmailCategory fromKey(String? key) {
    for (final c in EmailCategory.values) {
      if (c.name == key) return c;
    }
    return EmailCategory.other;
  }
}

class EmailSummary {
  final String about;
  final String sender;
  final String whyImportant;
  final String requiredAction;
  final String? deadline;

  const EmailSummary({
    required this.about,
    required this.sender,
    required this.whyImportant,
    required this.requiredAction,
    this.deadline,
  });

  Map<String, dynamic> toJson() => {
        'about': about,
        'sender': sender,
        'whyImportant': whyImportant,
        'requiredAction': requiredAction,
        'deadline': deadline,
      };

  factory EmailSummary.fromJson(Map<String, dynamic> json) => EmailSummary(
        about: (json['about'] as String?) ?? '',
        sender: (json['sender'] as String?) ?? '',
        whyImportant: (json['whyImportant'] as String?) ?? '',
        requiredAction: (json['requiredAction'] as String?) ?? 'No action required',
        deadline: (json['deadline'] as String?)?.trim().isEmpty == true
            ? null
            : json['deadline'] as String?,
      );
}

class EmailItem {
  final String id;
  final String ownerUserId;
  final String gmailMessageId;
  final String? threadId;
  final String senderName;
  final String senderEmail;
  final String subject;
  final String bodyPreview;
  final String bodyText;
  final DateTime receivedAt;
  final bool isRead;
  final bool isImportant;
  final bool isSaved;
  final EmailCategory category;
  final EmailPriority priority;
  final EmailSummary? summary;
  final bool isManuallyCategorized;
  final String? unsubscribeUrl;
  final bool supportsOneClickUnsubscribe;
  final bool isPotentialSpam;
  final String? spamReason;
  final bool isTrashed;

  const EmailItem({
    required this.id,
    required this.ownerUserId,
    required this.gmailMessageId,
    this.threadId,
    required this.senderName,
    required this.senderEmail,
    required this.subject,
    required this.bodyPreview,
    required this.bodyText,
    required this.receivedAt,
    this.isRead = false,
    this.isImportant = false,
    this.isSaved = false,
    this.category = EmailCategory.other,
    this.priority = EmailPriority.medium,
    this.summary,
    this.isManuallyCategorized = false,
    this.unsubscribeUrl,
    this.supportsOneClickUnsubscribe = false,
    this.isPotentialSpam = false,
    this.spamReason,
    this.isTrashed = false,
  });

  bool get hasDeadline =>
      summary?.deadline != null && summary!.deadline!.trim().isNotEmpty;
  bool get canUnsubscribe =>
      unsubscribeUrl != null && unsubscribeUrl!.trim().isNotEmpty;

  EmailItem copyWith({
    bool? isRead,
    bool? isImportant,
    bool? isSaved,
    EmailCategory? category,
    EmailPriority? priority,
    EmailSummary? summary,
    bool? isManuallyCategorized,
    String? unsubscribeUrl,
    bool? supportsOneClickUnsubscribe,
    bool? isPotentialSpam,
    String? spamReason,
    bool? isTrashed,
  }) {
    return EmailItem(
      id: id,
      ownerUserId: ownerUserId,
      gmailMessageId: gmailMessageId,
      threadId: threadId,
      senderName: senderName,
      senderEmail: senderEmail,
      subject: subject,
      bodyPreview: bodyPreview,
      bodyText: bodyText,
      receivedAt: receivedAt,
      isRead: isRead ?? this.isRead,
      isImportant: isImportant ?? this.isImportant,
      isSaved: isSaved ?? this.isSaved,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      summary: summary ?? this.summary,
      isManuallyCategorized:
          isManuallyCategorized ?? this.isManuallyCategorized,
      unsubscribeUrl: unsubscribeUrl ?? this.unsubscribeUrl,
      supportsOneClickUnsubscribe:
          supportsOneClickUnsubscribe ?? this.supportsOneClickUnsubscribe,
      isPotentialSpam: isPotentialSpam ?? this.isPotentialSpam,
      spamReason: spamReason ?? this.spamReason,
      isTrashed: isTrashed ?? this.isTrashed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerUserId': ownerUserId,
        'gmailMessageId': gmailMessageId,
        'threadId': threadId,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'subject': subject,
        'bodyPreview': bodyPreview,
        'bodyText': bodyText,
        'receivedAt': receivedAt.toIso8601String(),
        'isRead': isRead,
        'isImportant': isImportant,
        'isSaved': isSaved,
        'category': category.name,
        'priority': priority.name,
        'summary': summary?.toJson(),
        'isManuallyCategorized': isManuallyCategorized,
        'unsubscribeUrl': unsubscribeUrl,
        'supportsOneClickUnsubscribe': supportsOneClickUnsubscribe,
        'isPotentialSpam': isPotentialSpam,
        'spamReason': spamReason,
        'isTrashed': isTrashed,
      };

  factory EmailItem.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic raw) {
      if (raw is DateTime) return raw;
      if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
      try {
        final dynamic d = raw;
        if (d != null && d.toDate != null) return d.toDate() as DateTime;
      } catch (_) {}
      return DateTime.now();
    }

    return EmailItem(
      id: (json['id'] as String?) ?? '',
      ownerUserId: (json['ownerUserId'] as String?) ?? '',
      gmailMessageId: (json['gmailMessageId'] as String?) ?? '',
      threadId: json['threadId'] as String?,
      senderName: (json['senderName'] as String?) ?? 'Unknown Sender',
      senderEmail: (json['senderEmail'] as String?) ?? '',
      subject: (json['subject'] as String?) ?? '(No Subject)',
      bodyPreview: (json['bodyPreview'] as String?) ?? '',
      bodyText: (json['bodyText'] as String?) ?? '',
      receivedAt: parseDate(json['receivedAt']),
      isRead: (json['isRead'] as bool?) ?? false,
      isImportant: (json['isImportant'] as bool?) ?? false,
      isSaved: (json['isSaved'] as bool?) ?? false,
      category: EmailCategory.fromKey(json['category'] as String?),
      priority: EmailPriority.fromString(json['priority'] as String?),
      summary: json['summary'] is Map
          ? EmailSummary.fromJson(
              Map<String, dynamic>.from(json['summary'] as Map))
          : null,
      isManuallyCategorized: (json['isManuallyCategorized'] as bool?) ?? false,
      unsubscribeUrl: json['unsubscribeUrl'] as String?,
      supportsOneClickUnsubscribe:
          (json['supportsOneClickUnsubscribe'] as bool?) ?? false,
      isPotentialSpam: (json['isPotentialSpam'] as bool?) ?? false,
      spamReason: json['spamReason'] as String?,
      isTrashed: (json['isTrashed'] as bool?) ?? false,
    );
  }
}

class EmailAssistantSettings {
  final String ownerUserId;
  final bool isGmailConnected;
  final String? connectedEmail;
  final DateTime? lastSyncedAt;
  final String syncStatus; // 'not_connected', 'synced', 'syncing', 'error'
  final String? syncError;
  final String aiInstructions;
  final Map<String, bool> categoryNotifications;
  final bool autoSyncEnabled;
  final String? backendWorkerUrl;

  const EmailAssistantSettings({
    required this.ownerUserId,
    this.isGmailConnected = false,
    this.connectedEmail,
    this.lastSyncedAt,
    this.syncStatus = 'not_connected',
    this.syncError,
    required this.aiInstructions,
    required this.categoryNotifications,
    this.autoSyncEnabled = true,
    this.backendWorkerUrl,
  });

  static const String defaultInstructions =
      'Whenever I receive a job or interview email, notify me immediately.\n'
      'Keep university and assignment emails in separate folders.\n'
      'Do not send notifications for Facebook, Instagram, promotions or spam.\n'
      'Notify me about scholarship deadlines and official work announcements.';

  factory EmailAssistantSettings.defaults({required String ownerUserId}) {
    final map = <String, bool>{
      for (final c in EmailCategory.values) c.name: c.defaultNotify,
    };
    return EmailAssistantSettings(
      ownerUserId: ownerUserId,
      isGmailConnected: false,
      syncStatus: 'not_connected',
      aiInstructions: defaultInstructions,
      categoryNotifications: map,
      autoSyncEnabled: true,
    );
  }

  bool isCategoryNotifyEnabled(EmailCategory category) {
    return categoryNotifications[category.name] ?? category.defaultNotify;
  }

  EmailAssistantSettings copyWith({
    bool? isGmailConnected,
    String? connectedEmail,
    DateTime? lastSyncedAt,
    String? syncStatus,
    String? syncError,
    String? aiInstructions,
    Map<String, bool>? categoryNotifications,
    bool? autoSyncEnabled,
    String? backendWorkerUrl,
  }) {
    return EmailAssistantSettings(
      ownerUserId: ownerUserId,
      isGmailConnected: isGmailConnected ?? this.isGmailConnected,
      connectedEmail: connectedEmail ?? this.connectedEmail,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncError: syncError ?? this.syncError,
      aiInstructions: aiInstructions ?? this.aiInstructions,
      categoryNotifications:
          categoryNotifications ?? this.categoryNotifications,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      backendWorkerUrl: backendWorkerUrl ?? this.backendWorkerUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'ownerUserId': ownerUserId,
        'isGmailConnected': isGmailConnected,
        'connectedEmail': connectedEmail,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
        'syncStatus': syncStatus,
        'syncError': syncError,
        'aiInstructions': aiInstructions,
        'categoryNotifications': categoryNotifications,
        'autoSyncEnabled': autoSyncEnabled,
        'backendWorkerUrl': backendWorkerUrl,
      };

  factory EmailAssistantSettings.fromJson(
    Map<String, dynamic> json, {
    required String fallbackUid,
  }) {
    DateTime? parseOptDate(dynamic raw) {
      if (raw == null) return null;
      if (raw is DateTime) return raw;
      if (raw is String) return DateTime.tryParse(raw);
      try {
        final dynamic d = raw;
        if (d.toDate != null) return d.toDate() as DateTime;
      } catch (_) {}
      return null;
    }

    final defaults = EmailAssistantSettings.defaults(ownerUserId: fallbackUid);
    final rawNotif = json['categoryNotifications'];
    final notifMap = Map<String, bool>.from(defaults.categoryNotifications);
    if (rawNotif is Map) {
      rawNotif.forEach((k, v) {
        if (v is bool) notifMap[k.toString()] = v;
      });
    }

    return EmailAssistantSettings(
      ownerUserId: (json['ownerUserId'] as String?) ?? fallbackUid,
      isGmailConnected: (json['isGmailConnected'] as bool?) ?? false,
      connectedEmail: json['connectedEmail'] as String?,
      lastSyncedAt: parseOptDate(json['lastSyncedAt']),
      syncStatus: (json['syncStatus'] as String?) ?? 'not_connected',
      syncError: json['syncError'] as String?,
      aiInstructions:
          (json['aiInstructions'] as String?) ?? defaults.aiInstructions,
      categoryNotifications: notifMap,
      autoSyncEnabled: (json['autoSyncEnabled'] as bool?) ?? true,
      backendWorkerUrl: json['backendWorkerUrl'] as String?,
    );
  }
}
