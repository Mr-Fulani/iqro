import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/local_database.dart';
import '../dua/dua_repository.dart' show canUseUnverifiedDuaFallback;
import 'quiz_models.dart';

abstract interface class QuizRemoteGateway {
  /// `GET /quizzes?language=`.
  Future<Object?> quizzes(String language);

  /// `GET /quizzes/{slug}?language=`.
  Future<Object?> quiz(String slug, String language);
}

class ApiQuizGateway implements QuizRemoteGateway {
  ApiQuizGateway(this._api);

  final ApiClient _api;

  @override
  Future<Object?> quizzes(String language) => _api.get(
    '/quizzes',
    query: <String, Object?>{'language': language},
    public: true,
  );

  @override
  Future<Object?> quiz(String slug, String language) => _api.get(
    '/quizzes/${Uri.encodeComponent(slug)}',
    query: <String, Object?>{'language': language},
    public: true,
  );
}

/// Quiz list and documents, kept on the device so the section works offline
/// (docs/courses/quiz.md, «Офлайн в приложении»).
///
/// Online the list says which quizzes are visible and which version is
/// current; every listed document is saved right away, they are small. A
/// quiz missing from the list is hidden. Offline the last list is shown,
/// limited to the quizzes whose listed document is stored.
class QuizRepository {
  QuizRepository({
    required QuizRemoteGateway remote,
    required LocalDatabase database,
  }) : _remote = remote,
       _database = database;

  // Expired entries stay usable and are removed long after expiry.
  static const _maxAge = Duration(days: 180);

  final QuizRemoteGateway _remote;
  final LocalDatabase _database;

  static String listCacheKey(String language) => 'quizzes.list.$language';

  static String documentCacheKey(
    String slug,
    String language,
    String version,
  ) => 'quizzes.document.$slug.$language.$version';

  /// The list; online it also saves every listed document.
  Future<QuizCatalog> catalog(String language) async {
    final Object? payload;
    try {
      payload = await _remote.quizzes(language);
    } on Object catch (error) {
      // A server without the section has no quizzes to show.
      if (error is ApiException && error.statusCode == 404) {
        return const QuizCatalog(quizzes: []);
      }
      if (!canUseUnverifiedDuaFallback(error)) rethrow;
      return _offlineCatalog(language);
    }
    final quizzes = parseQuizList(payload);
    await _write(listCacheKey(language), payload);
    await Future.wait([for (final quiz in quizzes) _prefetch(quiz, language)]);
    return QuizCatalog(quizzes: quizzes);
  }

  Future<void> _prefetch(QuizSummary quiz, String language) async {
    try {
      await document(quiz, language);
    } on Object {
      // The quiz still opens online; offline it is not listed.
    }
  }

  /// The document of [quiz] as the list names it.
  Future<QuizDocument> document(QuizSummary quiz, String language) async {
    final cached = await _cachedDocument(quiz.slug, language, quiz.version);
    if (cached != null) return cached;
    final Object? payload;
    try {
      payload = await _remote.quiz(quiz.slug, language);
    } on ApiException catch (error) {
      if (error.statusCode == 404) throw QuizUnavailable(quiz.slug);
      rethrow;
    }
    final document = QuizDocument.fromJson(payload);
    if (document.quiz.slug != quiz.slug || document.quiz.language != language) {
      throw const FormatException('The document belongs to another quiz');
    }
    // A version published between the two requests names itself.
    await _write(
      documentCacheKey(quiz.slug, language, document.quiz.version),
      payload,
    );
    return document;
  }

  Future<QuizCatalog> _offlineCatalog(String language) async {
    final listed = await _read(listCacheKey(language));
    var quizzes = const <QuizSummary>[];
    try {
      if (listed != null) quizzes = parseQuizList(listed.value);
    } on Object {
      // A damaged list shows nothing rather than failing the section.
    }
    final available = <QuizSummary>[];
    for (final quiz in quizzes) {
      if (await _cachedDocument(quiz.slug, language, quiz.version) != null) {
        available.add(quiz);
      }
    }
    return QuizCatalog(quizzes: List.unmodifiable(available), offline: true);
  }

  Future<QuizDocument?> _cachedDocument(
    String slug,
    String language,
    String version,
  ) async {
    final cached = await _read(documentCacheKey(slug, language, version));
    if (cached == null) return null;
    try {
      final document = QuizDocument.fromJson(cached.value);
      if (document.quiz.slug != slug || document.quiz.version != version) {
        return null;
      }
      return document;
    } on Object {
      // A malformed row is a miss; the next valid response replaces it.
      return null;
    }
  }

  Future<CachedValue?> _read(String key) async {
    try {
      return await _database.readCache(key);
    } on Object {
      return null;
    }
  }

  Future<void> _write(String key, Object? payload) async {
    try {
      await _database.writeCache(key, payload, maxAge: _maxAge);
    } on Object {
      // Caching must not turn a valid online response into a failure.
    }
  }
}
