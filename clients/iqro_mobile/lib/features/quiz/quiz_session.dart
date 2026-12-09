import 'dart:math' as math;

import 'quiz_models.dart';

enum QuizMode {
  all('all'),
  mistakes('mistakes');

  const QuizMode(this.json);

  final String json;
}

/// One answer as stored: `{"question", "option", "correct"}`.
typedef QuizAnswer = ({String question, String option, bool correct});

/// A question as asked in this attempt: options in the order shown.
typedef QuizAskedQuestion = ({QuizQuestion question, List<QuizOption> options});

/// One pass through a quiz, all questions or only the mistakes. Pure: no
/// storage, no clock; the screen records the result.
class QuizSession {
  QuizSession._(this.document, this.mode, this.questions);

  /// [mistakes] are question keys; those gone from [document] are skipped.
  /// Options are shuffled each attempt unless the question keeps its order.
  factory QuizSession.start(
    QuizDocument document, {
    QuizMode mode = QuizMode.all,
    Iterable<String> mistakes = const [],
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final wanted = mistakes.toSet();
    final questions = [
      for (final question in document.questions)
        if (mode == QuizMode.all || wanted.contains(question.key))
          (
            question: question,
            options: question.keepOrder
                ? question.options
                : (List.of(question.options)..shuffle(rng)),
          ),
    ];
    return QuizSession._(document, mode, List.unmodifiable(questions));
  }

  final QuizDocument document;
  final QuizMode mode;
  final List<QuizAskedQuestion> questions;
  final List<QuizAnswer> _answers = [];

  List<QuizAnswer> get answers => List.unmodifiable(_answers);

  int _index = 0;

  /// The question on screen, from 0.
  int get index => _index;

  int get total => questions.length;

  QuizAskedQuestion get current => questions[_index];

  /// The answer to the question on screen, once given.
  QuizAnswer? get currentAnswer =>
      _answers.length > _index ? _answers[_index] : null;

  bool get isLast => _index + 1 >= total;

  /// Every question is answered and «Result» was pressed.
  bool get finished => _finished;
  bool _finished = false;

  int get correctCount => _answers.where((answer) => answer.correct).length;

  /// Questions answered wrong in this attempt, in the order asked.
  List<QuizQuestion> get wrongQuestions => [
    for (final (i, answer) in _answers.indexed)
      if (!answer.correct) questions[i].question,
  ];

  /// Checks [option] for the question on screen; a second tap changes
  /// nothing.
  QuizAnswer answer(String option) {
    final given = currentAnswer;
    if (given != null) return given;
    final question = current.question;
    if (!question.options.any((candidate) => candidate.key == option)) {
      throw ArgumentError.value(option, 'option', 'not an option');
    }
    final answer = (
      question: question.key,
      option: option,
      correct: option == question.correct,
    );
    _answers.add(answer);
    return answer;
  }

  /// To the next question, or to the result after the last one.
  void next() {
    if (currentAnswer == null) return;
    if (isLast) {
      _finished = true;
    } else {
      _index++;
    }
  }
}
