import 'dart:convert';

import 'package:iqro_mobile/features/quiz/quiz_repository.dart';

import 'course_test_data.dart';

/// The shared quiz examples of docs/courses.
Map<String, Object?> quizListJson() =>
    Map<String, Object?>.from(courseDocsJson('quiz-list.example.json')! as Map);

Map<String, Object?> quizDocumentJson() => Map<String, Object?>.from(
  courseDocsJson('quiz-document.example.json')! as Map,
);

/// The second quiz of the list, without a course, as a document.
Map<String, Object?> otherQuizDocumentJson() {
  final json = quizDocumentJson();
  final quiz = json['quiz']! as Map;
  quiz['slug'] = 'adab-chteniya';
  quiz['version'] = '2';
  quiz['title'] = 'Этикет чтения Корана';
  quiz['course'] = null;
  json['questions'] = [(json['questions']! as List).last];
  return json;
}

class FakeQuizGateway implements QuizRemoteGateway {
  FakeQuizGateway({Object? list, Map<String, Object?>? documents})
    : list = list ?? quizListJson(),
      documents =
          documents ??
          {
            'ramadan-1': quizDocumentJson(),
            'adab-chteniya': otherQuizDocumentJson(),
          };

  /// The list answer, or an exception to throw.
  Object? list;

  /// Documents by slug; a missing one is 404, an exception is thrown.
  Map<String, Object?> documents;

  final listRequests = <String>[];
  final documentRequests = <String>[];

  @override
  Future<Object?> quizzes(String language) async {
    listRequests.add(language);
    final answer = list;
    if (answer is Exception) throw answer;
    return jsonDecode(jsonEncode(answer));
  }

  @override
  Future<Object?> quiz(String slug, String language) async {
    documentRequests.add('$slug.$language');
    final answer = documents[slug];
    if (answer == null) throw notFoundError;
    if (answer is Exception) throw answer;
    final copy = jsonDecode(jsonEncode(answer)) as Map<String, Object?>;
    // The example is Russian; the server answers in the language asked.
    (copy['quiz']! as Map)['language'] = language;
    return copy;
  }
}
