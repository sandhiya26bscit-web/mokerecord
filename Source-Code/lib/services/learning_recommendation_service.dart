import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_recommendation.dart';
import '../models/reading_history_entry.dart';
import '../models/rental_library_entry.dart';
import 'agreement_storage.dart';
import 'complaint_storage.dart';
import 'inspection_storage.dart';
import 'privacy_security_service.dart';
import 'reading_history_storage.dart';
import 'rental_library_storage.dart';

class LearningRecommendationService {
  const LearningRecommendationService({
    this.libraryStorage = const RentalLibraryStorage(),
    this.historyStorage = const ReadingHistoryStorage(),
    this.agreementStorage = const AgreementStorage(),
    this.complaintStorage = const ComplaintStorage(),
    this.inspectionStorage = const InspectionStorage(),
  });

  static const focusTopicsStorageKey = 'learning_focus_topics_v1';
  static const dismissedIdsStorageKey = 'learning_dismissed_ids_v1';

  final RentalLibraryStorage libraryStorage;
  final ReadingHistoryStorage historyStorage;
  final AgreementStorage agreementStorage;
  final ComplaintStorage complaintStorage;
  final InspectionStorage inspectionStorage;

  Future<Set<LibraryTopic>> loadFocusTopics() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(focusTopicsStorageKey);
    if (raw == null) return <LibraryTopic>{};
    return raw.map(LibraryTopic.fromName).toSet();
  }

  Future<void> saveFocusTopics(Set<LibraryTopic> topics) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      focusTopicsStorageKey,
      topics.map((t) => t.name).toList(),
    );
  }

  Future<Set<LibraryTopic>> toggleFocusTopic(LibraryTopic topic) async {
    final next = await loadFocusTopics();
    if (next.contains(topic)) {
      next.remove(topic);
    } else {
      next.add(topic);
    }
    await saveFocusTopics(next);
    return next;
  }

  Future<Set<String>> loadDismissedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(dismissedIdsStorageKey);
    return raw != null ? raw.toSet() : <String>{};
  }

  Future<void> saveDismissedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(dismissedIdsStorageKey, ids.toList());
  }

  Future<Set<String>> dismissRecommendation(String entryId) async {
    final next = await loadDismissedIds();
    next.add(entryId);
    await saveDismissedIds(next);
    return next;
  }

  Future<void> clearDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(dismissedIdsStorageKey);
  }

  Future<LearningRecommendationsResult> loadRecommendations() async {
    final privacy = await const PrivacyStorage().loadSettings();
    final usePersonalSignals = privacy.analyticsConsent;

    final customEntries = await libraryStorage.loadCustomEntries();
    final bookmarks = await libraryStorage.loadBookmarks();
    final history = usePersonalSignals
        ? await historyStorage.loadHistory()
        : const <ReadingHistoryEntry>[];
    final agreements = usePersonalSignals
        ? await agreementStorage.loadAgreements()
        : const [];
    final complaints = usePersonalSignals
        ? await complaintStorage.loadComplaints()
        : const [];
    final inspections = usePersonalSignals
        ? await inspectionStorage.loadReports()
        : const [];
    final focusTopics = await loadFocusTopics();
    final dismissedIds = await loadDismissedIds();

    final allEntries = <RentalLibraryEntry>[
      ...customEntries,
      ...RentalLibraryEntry.builtInEntries,
    ];

    final recommendations = rankRecommendations(
      allEntries: allEntries,
      history: history,
      bookmarks: bookmarks,
      focusTopics: focusTopics,
      dismissedIds: dismissedIds,
      agreementsCount: agreements.length,
      complaintsCount: complaints.length,
      inspectionsCount: inspections.length,
    );

    final readIds = history.map((h) => h.entryId).toSet();
    final availableIds = allEntries.map((e) => e.id).toSet();
    final readAvailableCount = readIds.where(availableIds.contains).length;

    final preferred = <LibraryTopic>{
      ...focusTopics,
      ...ReadingHistoryStorage.extractRecentTopics(history),
    }.toList();

    final profile = LearningProfile(
      preferredTopics: preferred,
      totalEntriesRead: readAvailableCount,
      totalEntriesAvailable: allEntries.length,
      savedBookmarksCount: bookmarks.length,
      agreementsCount: agreements.length,
      complaintsCount: complaints.length,
      inspectionsCount: inspections.length,
    );

    return LearningRecommendationsResult(
      profile: profile,
      recommendations: recommendations,
      focusTopics: focusTopics,
      dismissedIds: dismissedIds,
    );
  }

  static List<LearningRecommendation> rankRecommendations({
    required List<RentalLibraryEntry> allEntries,
    required List<ReadingHistoryEntry> history,
    required Set<String> bookmarks,
    required Set<LibraryTopic> focusTopics,
    Set<String> dismissedIds = const <String>{},
    int agreementsCount = 0,
    int complaintsCount = 0,
    int inspectionsCount = 0,
  }) {
    final readIds = history.map((h) => h.entryId).toSet();
    final topicViewCounts = <LibraryTopic, int>{};
    for (final item in history) {
      topicViewCounts[item.topic] =
          (topicViewCounts[item.topic] ?? 0) + item.viewCount;
    }

    final bookmarkedTopics = <LibraryTopic>{};
    for (final entry in allEntries) {
      if (bookmarks.contains(entry.id)) {
        bookmarkedTopics.add(entry.topic);
      }
    }

    final ranked = <LearningRecommendation>[];
    for (final entry in allEntries) {
      if (dismissedIds.contains(entry.id)) continue;

      final isRead = readIds.contains(entry.id);
      final isBookmarked = bookmarks.contains(entry.id);
      var score = 20.0;
      var reason = RecommendationReason.starterPick;
      var explanation = 'Essential rental knowledge for every tenant.';

      if (!isRead) {
        score += 24;
        reason = RecommendationReason.unreadNextStep;
        explanation = 'You have not read this ${entry.kind.label} yet.';
      } else {
        score -= 12;
      }

      if (focusTopics.contains(entry.topic)) {
        score += 34;
        reason = RecommendationReason.preferredTopic;
        explanation =
            'Matches your selected focus topic: ${entry.topic.label}.';
      }

      final topicViews = topicViewCounts[entry.topic] ?? 0;
      if (topicViews > 0) {
        score += (topicViews * 8).clamp(8, 24).toDouble();
        if (!focusTopics.contains(entry.topic) && !isRead) {
          reason = RecommendationReason.preferredTopic;
          explanation =
              'Recommended because you recently read about ${entry.topic.label}.';
        }
      }

      if (bookmarkedTopics.contains(entry.topic) && !isBookmarked) {
        score += 18;
        if (reason == RecommendationReason.unreadNextStep ||
            reason == RecommendationReason.starterPick) {
          reason = RecommendationReason.bookmarkedTopic;
          explanation =
              'Related to guides you bookmarked under ${entry.topic.label}.';
        }
      }

      if (complaintsCount > 0 &&
          (entry.topic == LibraryTopic.maintenance ||
              entry.topic == LibraryTopic.tenantRights)) {
        score += 20;
        if (!focusTopics.contains(entry.topic)) {
          reason = RecommendationReason.maintenanceSignal;
          explanation =
              'Relevant to your logged maintenance complaints ($complaintsCount).';
        }
      }

      if (agreementsCount > 0 &&
          (entry.topic == LibraryTopic.agreements ||
              entry.topic == LibraryTopic.depositsAndRent)) {
        score += 20;
        if (!focusTopics.contains(entry.topic)) {
          reason = RecommendationReason.activeLeaseSignal;
          explanation =
              'Tailored to your tracked rental agreements ($agreementsCount).';
        }
      }

      if (inspectionsCount > 0 &&
          (entry.topic == LibraryTopic.inspections ||
              entry.topic == LibraryTopic.moveInOut)) {
        score += 20;
        if (!focusTopics.contains(entry.topic)) {
          reason = RecommendationReason.inspectionSignal;
          explanation =
              'Helpful alongside your house inspection reports ($inspectionsCount).';
        }
      }

      if (entry.kind == LibraryEntryKind.guide) {
        score += 6;
      }

      if (history.isEmpty &&
          focusTopics.isEmpty &&
          agreementsCount == 0 &&
          complaintsCount == 0 &&
          inspectionsCount == 0) {
        if (entry.id == 'guide_agreement_checklist' ||
            entry.id == 'guide_move_in' ||
            entry.id == 'faq_deposit_refund') {
          score += 12;
          reason = RecommendationReason.starterPick;
          explanation =
              'Top starter pick for setting up and protecting your stay.';
        }
      }

      ranked.add(
        LearningRecommendation(
          entry: entry,
          score: score,
          reason: reason,
          explanation: explanation,
          isRead: isRead,
          isBookmarked: isBookmarked,
        ),
      );
    }

    ranked.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
      return a.entry.title.compareTo(b.entry.title);
    });

    return ranked;
  }
}
