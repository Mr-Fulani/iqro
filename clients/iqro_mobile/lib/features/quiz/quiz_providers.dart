import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'quiz_models.dart';
import 'quiz_repository.dart';
import 'quiz_store.dart';

const quizzesPath = '/quiz';

String quizPath(String quiz) => '/quiz/${Uri.encodeComponent(quiz)}';

final quizGatewayProvider = Provider<QuizRemoteGateway>(
  (ref) => ApiQuizGateway(ref.watch(apiClientProvider)),
);

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepository(
    remote: ref.watch(quizGatewayProvider),
    database: ref.watch(localDatabaseProvider),
  ),
);

/// The list is asked for each time the section is opened; online every
/// listed document is saved for offline.
final quizCatalogProvider = FutureProvider.autoDispose<QuizCatalog>((ref) {
  final locale = ref.watch(
    appPreferencesProvider.select((value) => value.locale),
  );
  return ref.watch(quizRepositoryProvider).catalog(locale);
});

final quizDocumentProvider = FutureProvider.autoDispose
    .family<QuizDocument, String>((ref, slug) async {
      final locale = ref.watch(
        appPreferencesProvider.select((value) => value.locale),
      );
      final catalog = await ref.watch(quizCatalogProvider.future);
      final quiz = catalog.quiz(slug);
      if (quiz == null) throw QuizUnavailable(slug);
      return ref.watch(quizRepositoryProvider).document(quiz, locale);
    });

final quizStoreProvider = Provider<QuizStore>(
  (ref) => QuizStore(ref.watch(localDatabaseProvider)),
);

final quizResultsProvider = FutureProvider.autoDispose
    .family<QuizResults, String>((ref, quiz) {
      // Results belong to the account; switching it reads the new owner's.
      ref.watch(activeAccountScopeKeyProvider);
      return ref.watch(quizStoreProvider).read(quiz);
    });
