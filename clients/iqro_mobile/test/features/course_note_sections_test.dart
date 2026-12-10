import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqro_mobile/core/theme/iqro_theme.dart';
import 'package:iqro_mobile/features/courses/course_models.dart';
import 'package:iqro_mobile/features/courses/course_note_sections.dart';
import 'package:iqro_mobile/features/courses/course_notes_view.dart';
import 'package:iqro_mobile/l10n/generated/app_localizations.dart';

import 'course_test_data.dart';

String _text(NoteLine line) => line.map((segment) => segment.text).join();

void main() {
  final json = courseDocsJson('notes-sections.cases.json')! as Map;
  final cases = (json['cases']! as List).cast<Map<Object?, Object?>>();

  for (final item in cases) {
    test('lays out the case «${item['name']}» as the site does', () {
      final blocks = parseNoteBlocks(item['blocks']);
      final sections = layoutNoteSections(blocks);
      final actual = [
        for (final section in sections)
          {
            'heading': section.heading == null
                ? null
                : _text(section.heading!.text),
            'number': section.number,
            'accent': section.accent,
            'quotes': [
              for (final (index, block) in section.blocks.indexed)
                if (block is NoteQuote)
                  () {
                    final split = splitEvidence(block);
                    final title = evidenceTitle(section.blocks, index);
                    return {
                      'kind': split.kind?.name,
                      'title': title == null ? null : _text(title),
                      'arabic_lines': split.arabic.length,
                      'translation_lines': split.translation.length,
                    };
                  }(),
            ],
          },
      ];
      expect(actual, item['sections']);
    });
  }

  for (final item in cases) {
    testWidgets('draws every question number of «${item['name']}» as a chip', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: IqroTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CourseNotesView(
                blocks: parseNoteBlocks(item['blocks']),
                sections: true,
              ),
            ),
          ),
        ),
      );
      expect(
        find.byType(QuestionNumberChip),
        findsNWidgets(item['chips']! as int),
      );
    });
  }

  test('question numbers become chips as on the site', () {
    for (final item in (json['numbers']! as List).cast<Map>()) {
      expect(
        [
          for (final part in splitQuestionNumbers(item['text'] as String))
            {'text': part.text, 'number': part.number},
        ],
        item['parts'],
        reason: item['text'] as String,
      );
    }
  });

  for (final (name, theme) in [
    ('light', IqroTheme.light()),
    ('dark', IqroTheme.dark()),
  ]) {
    testWidgets('draws a topic as cards with evidence plates ($name)', (
      tester,
    ) async {
      final putnik = cases.firstWhere(
        (item) => item['name'] == 'uraza_putnik_ru',
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: CourseNotesView(
                blocks: parseNoteBlocks(putnik['blocks']),
                sections: true,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Аят'), findsOneWidget);
      expect(find.text('Хадис'), findsNWidgets(3));
      expect(
        find.byKey(const ValueKey('course-note-evidence-arabic')),
        findsNWidgets(4),
      );
      expect(find.byType(QuestionNumberChip), findsWidgets);
      expect(find.text('№ 1862'), findsWidgets);
      // The note of the Hanafi madhhab is a labelled pill.
      expect(find.text('Пояснение'), findsOneWidget);
      // The bold line before a quote is its title, not a paragraph of its own.
      expect(find.text('1'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });
  }
}
