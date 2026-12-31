import 'dart:convert';

enum FeedbackCategory {
  property('Property'),
  landlord('Landlord'),
  maintenance('Maintenance'),
  neighborhood('Neighborhood'),
  amenities('Amenities'),
  app('App & Experience');

  const FeedbackCategory(this.label);

  final String label;

  static FeedbackCategory fromName(String? value) {
    return FeedbackCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => FeedbackCategory.property,
    );
  }
}

enum FeedbackStatus {
  submitted('Submitted'),
  reviewed('Reviewed'),
  implemented('Implemented');

  const FeedbackStatus(this.label);

  final String label;

  static FeedbackStatus fromName(String? value) {
    return FeedbackStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => FeedbackStatus.submitted,
    );
  }
}

class TenantFeedback {
  const TenantFeedback({
    required this.id,
    required this.subject,
    this.category = FeedbackCategory.property,
    required this.rating,
    required this.feedbackText,
    this.suggestionText = '',
    this.wouldRecommend = true,
    this.status = FeedbackStatus.submitted,
    this.responseNote = '',
    required this.createdAt,
  });

  final String id;
  final String subject;
  final FeedbackCategory category;
  final int rating;
  final String feedbackText;
  final String suggestionText;
  final bool wouldRecommend;
  final FeedbackStatus status;
  final String responseNote;
  final DateTime createdAt;

  bool get hasSuggestion => suggestionText.trim().isNotEmpty;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return subject.toLowerCase().contains(q) ||
        feedbackText.toLowerCase().contains(q) ||
        suggestionText.toLowerCase().contains(q) ||
        category.label.toLowerCase().contains(q) ||
        status.label.toLowerCase().contains(q);
  }

  static double averageRating(List<TenantFeedback> items) {
    if (items.isEmpty) return 0.0;
    final sum = items.fold(0, (acc, item) => acc + item.rating);
    return sum / items.length;
  }

  static double recommendPercent(List<TenantFeedback> items) {
    if (items.isEmpty) return 0.0;
    final recommended = items.where((item) => item.wouldRecommend).length;
    return (recommended / items.length) * 100;
  }

  static int suggestionCount(List<TenantFeedback> items) =>
      items.where((item) => item.hasSuggestion).length;

  TenantFeedback copyWith({
    String? id,
    String? subject,
    FeedbackCategory? category,
    int? rating,
    String? feedbackText,
    String? suggestionText,
    bool? wouldRecommend,
    FeedbackStatus? status,
    String? responseNote,
    DateTime? createdAt,
  }) {
    return TenantFeedback(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      category: category ?? this.category,
      rating: rating ?? this.rating,
      feedbackText: feedbackText ?? this.feedbackText,
      suggestionText: suggestionText ?? this.suggestionText,
      wouldRecommend: wouldRecommend ?? this.wouldRecommend,
      status: status ?? this.status,
      responseNote: responseNote ?? this.responseNote,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subject': subject,
        'category': category.name,
        'rating': rating,
        'feedbackText': feedbackText,
        'suggestionText': suggestionText,
        'wouldRecommend': wouldRecommend,
        'status': status.name,
        'responseNote': responseNote,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TenantFeedback.fromJson(Map<String, dynamic> json) {
    final rawRating = (json['rating'] as num?)?.toInt() ?? 5;
    return TenantFeedback(
      id: json['id'] as String,
      subject: json['subject'] as String,
      category: FeedbackCategory.fromName(json['category'] as String?),
      rating: rawRating.clamp(1, 5),
      feedbackText: (json['feedbackText'] as String?) ?? '',
      suggestionText: (json['suggestionText'] as String?) ?? '',
      wouldRecommend: (json['wouldRecommend'] as bool?) ?? true,
      status: FeedbackStatus.fromName(json['status'] as String?),
      responseNote: (json['responseNote'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static String encodeList(List<TenantFeedback> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<TenantFeedback> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TenantFeedback.fromJson)
        .toList();
  }
}
