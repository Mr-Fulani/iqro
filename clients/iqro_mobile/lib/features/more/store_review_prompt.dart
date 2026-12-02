import 'package:in_app_review/in_app_review.dart';

import '../../core/storage/preferences_store.dart';
import '../plan/plan_repository.dart';

/// Days of a met reading goal before the store's rating window is asked.
const storeReviewGoalDays = 7;

/// True once [plan] has [storeReviewGoalDays] days with the goal met.
bool readingEarnsStoreReview(DailyPlan? plan) =>
    plan != null &&
    plan.history.where((day) => day.state == 'completed').length >=
        storeReviewGoalDays;

/// The store's own rating window (Google Play, App Store), asked once on
/// this device after a good moment: a week of the reading goal met, or a
/// whole course. The store decides itself whether to show it and how often;
/// the «Rate IQRO» row in More opens the store whenever one wants.
class StoreReviewPrompt {
  StoreReviewPrompt(this._preferences, {InAppReview? review})
    : _review = review ?? InAppReview.instance;

  final PreferencesStore _preferences;
  final InAppReview _review;

  /// Asks once; true when the request went to the store.
  Future<bool> askOnce() async {
    if (_preferences.storeReviewAsked) return false;
    try {
      if (!await _review.isAvailable()) return false;
      await _preferences.markStoreReviewAsked();
      await _review.requestReview();
      return true;
    } on Object {
      return false;
    }
  }
}
