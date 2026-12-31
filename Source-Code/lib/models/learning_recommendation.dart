import 'rental_library_entry.dart';

enum RecommendationReason {
  preferredTopic('Matches Focus Topic'),
  unreadNextStep('Recommended Next'),
  activeLeaseSignal('Lease & Agreement Signal'),
  maintenanceSignal('Repairs & Maintenance Signal'),
  inspectionSignal('Inspection Signal'),
  bookmarkedTopic('Based on Saved Topics'),
  starterPick('Essential Starter');

  const RecommendationReason(this.label);

  final String label;
}

class LearningRecommendation {
  const LearningRecommendation({
    required this.entry,
    required this.score,
    required this.reason,
    required this.explanation,
    required this.isRead,
    required this.isBookmarked,
  });

  final RentalLibraryEntry entry;
  final double score;
  final RecommendationReason reason;
  final String explanation;
  final bool isRead;
  final bool isBookmarked;

  int get matchPercent => score.clamp(10, 99).round();
}

class LearningProfile {
  const LearningProfile({
    required this.preferredTopics,
    required this.totalEntriesRead,
    required this.totalEntriesAvailable,
    required this.savedBookmarksCount,
    required this.agreementsCount,
    required this.complaintsCount,
    required this.inspectionsCount,
  });

  final List<LibraryTopic> preferredTopics;
  final int totalEntriesRead;
  final int totalEntriesAvailable;
  final int savedBookmarksCount;
  final int agreementsCount;
  final int complaintsCount;
  final int inspectionsCount;

  double get completionRate => totalEntriesAvailable == 0
      ? 0
      : (totalEntriesRead / totalEntriesAvailable).clamp(0.0, 1.0);
}

class LearningRecommendationsResult {
  const LearningRecommendationsResult({
    required this.profile,
    required this.recommendations,
    required this.focusTopics,
    required this.dismissedIds,
  });

  final LearningProfile profile;
  final List<LearningRecommendation> recommendations;
  final Set<LibraryTopic> focusTopics;
  final Set<String> dismissedIds;
}
