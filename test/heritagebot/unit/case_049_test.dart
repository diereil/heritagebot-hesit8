
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 049
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Submit Heritage Story
//
// Description:
// Submit empty title.
//
// Expected Result:
// Show title validation error and do not save.
//
// Current HeritageBot form:
// 1. Story Title
// 2. Heritage Story
// 3. Source URL (optional)
//
// Actual submit button:
// "Submit for Review"
//
// No production lib/ changes.
// Fake Firebase only.
// =====================================================

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case049-contributor-uid',
  email: 'case049.contributor@heritagebot.test',
  password: 'Case049Pass!',
  displayName: 'James Contributor',
);

const String kTitle = '';

const String kStory =
    'When I was a child, my grandfather worked near Casa Gorordo and told '
    'us how families in Parian gathered in the house during fiestas. He '
    'described the capiz windows, the long dining table and the stories '
    'shared by the elders, which taught us why the house matters to Cebu.';

const String kSourceUrl =
    'https://www.nationalmuseum.gov.ph/';

late HeritageBotTestBackend backend;

// =====================================================
// FIND TEXT FIELD BY LABEL
// =====================================================

Finder fieldWithLabel(String label) {
  return find.descendant(
    of: find.byType(app.SubmitCommunityStoryScreen),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == label,
    ),
  );
}

// =====================================================
// FIND ACTUAL SUBMIT BUTTON
// =====================================================

Finder submitButtonFinder() {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  final text = find.descendant(
    of: screen,
    matching: find.text('Submit for Review'),
  );

  return find.ancestor(
    of: text,
    matching: find.byType(ElevatedButton),
  );
}

// =====================================================
// LOCATE SUBMIT BUTTON BY SCROLLING
// =====================================================

Future<Finder> locateSubmitButton(
  WidgetTester tester,
) async {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  expect(
    screen,
    findsOneWidget,
  );

  var button = submitButtonFinder();

  if (button.evaluate().isEmpty) {
    final scrollables = find.descendant(
      of: screen,
      matching: find.byType(Scrollable),
    );

    expect(
      scrollables,
      findsWidgets,
      reason:
          'CASE-049: Submission form '
          'must have scrollable content.',
    );

    for (var attempt = 0; attempt < 25; attempt++) {
      button = submitButtonFinder();

      if (button.evaluate().isNotEmpty) {
        break;
      }

      await tester.drag(
        scrollables.first,
        const Offset(0, -200),
      );

      await tester.pump(
        const Duration(milliseconds: 100),
      );
    }
  }

  button = submitButtonFinder();

  expect(
    button,
    findsOneWidget,
    reason:
        'CASE-049: Submit for Review '
        'button must be found.',
  );

  return button;
}

// =====================================================
// MAIN TEST
// =====================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    backend = await HeritageBotTestBackend.install(
      accounts: [kContributor],
    );
  });

  setUp(() async {
    await backend.reset();

    seedContributor(
      backend,
      kContributor,
    );
  });

  testWidgets(
    'CASE-049 - Submit empty title: '
    'required-field error is shown',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: VALIDATE TEST INPUTS
      // -----------------------------------------------

      expect(kTitle, isEmpty);

      expect(
        kStory.length,
        greaterThanOrEqualTo(80),
      );

      // -----------------------------------------------
      // STEP 2: SIGN IN
      // -----------------------------------------------

      await signInBeforeLaunch(kContributor);

      // -----------------------------------------------
      // STEP 3: OPEN SUBMISSION FORM
      // -----------------------------------------------

      await openSubmitStoryScreen(tester);

      expect(
        find.byType(app.SubmitCommunityStoryScreen),
        findsOneWidget,
      );

      expect(
        storedSubmissions(backend),
        isEmpty,
        reason:
            'CASE-049: No story should exist '
            'before attempting submission.',
      );

      // -----------------------------------------------
      // STEP 4: LOCATE REQUIRED FIELDS
      // -----------------------------------------------

      final titleField =
          fieldWithLabel('Story Title');

      final storyField =
          fieldWithLabel('Heritage Story');

      final sourceField =
          fieldWithLabel('Source URL (optional)');

      expect(titleField, findsOneWidget);
      expect(storyField, findsOneWidget);
      expect(sourceField, findsOneWidget);

      // -----------------------------------------------
      // STEP 5: LEAVE TITLE EMPTY
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 6: ENTER VALID STORY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 7: ENTER REQUIRED SOURCE URL
      // -----------------------------------------------

      await tester.ensureVisible(sourceField);

      await tester.enterText(
        sourceField,
        kSourceUrl,
      );

      await tester.pump();

      FocusManager.instance.primaryFocus?.unfocus();

      await tester.pump();

      // -----------------------------------------------
      // STEP 8: VERIFY TITLE IS STILL EMPTY
      // -----------------------------------------------

      final titleWidget =
          tester.widget<TextField>(titleField);

      expect(
        titleWidget.controller?.text.trim(),
        isEmpty,
        reason:
            'CASE-049: The story title '
            'must remain empty.',
      );

      print(
        'CASE-049 emptyTitleConfirmed=true',
      );

      // -----------------------------------------------
      // STEP 9: LOCATE SUBMIT BUTTON
      // -----------------------------------------------

      final submitButton =
          await locateSubmitButton(tester);

      await tester.ensureVisible(submitButton);

      await tester.pump();

      // -----------------------------------------------
      // STEP 10: ATTEMPT SUBMISSION
      // -----------------------------------------------

      await tapVisible(
        tester,
        submitButton,
      );

      await tester.pump();

      await pumpFor(
        tester,
        const Duration(milliseconds: 300),
      );

      // -----------------------------------------------
      // STEP 11: COLLECT VALIDATION MESSAGES
      // -----------------------------------------------

      final messages = snackBarTexts(tester);

      final form = find.byType(
        app.SubmitCommunityStoryScreen,
      );

      final visibleTexts = tester
          .widgetList<Text>(
            find.descendant(
              of: form,
              matching: find.byType(Text),
            ),
          )
          .map(
            (widget) =>
                widget.data ?? widget.textSpan?.toPlainText() ?? '',
          )
          .where((value) => value.trim().isNotEmpty)
          .toList();

      print(
        'CASE-049 snackbar messages=$messages',
      );

      print(
        'CASE-049 visible form texts=$visibleTexts',
      );

      // -----------------------------------------------
      // STEP 12: VERIFY FORM REMAINS OPEN
      // -----------------------------------------------

      final stillOnForm =
          form.evaluate().isNotEmpty;

      // -----------------------------------------------
      // STEP 13: CHECK TITLE VALIDATION ERROR
      // -----------------------------------------------

      final titleErrorPattern = RegExp(
        r'title.{0,80}(required|enter|provide|empty|at least|minimum|characters|short)'
        r'|(required|enter|provide).{0,50}title',
        caseSensitive: false,
      );

      final titleErrorInSnackbar = messages.any(
        (message) =>
            titleErrorPattern.hasMatch(message),
      );

      final titleErrorInForm = visibleTexts.any(
        (message) =>
            titleErrorPattern.hasMatch(message),
      );

      // Some Flutter forms display the validation
      // error directly under the TextField.
      final titleInputDecorators = find.descendant(
        of: form,
        matching: find.byType(InputDecorator),
      );

      final inlineErrors = tester
          .widgetList<InputDecorator>(
            titleInputDecorators,
          )
          .map(
            (widget) =>
                widget.decoration.errorText ?? '',
          )
          .where(
            (message) =>
                message.trim().isNotEmpty,
          )
          .toList();

      print(
        'CASE-049 inline errors=$inlineErrors',
      );

      final titleErrorInline = inlineErrors.any(
        (message) =>
            titleErrorPattern.hasMatch(message),
      );

      final titleRequiredVisible =
          stillOnForm &&
          (
            titleErrorInSnackbar ||
            titleErrorInForm ||
            titleErrorInline
          );

      // -----------------------------------------------
      // STEP 14: VERIFY STORY WAS NOT SAVED
      // -----------------------------------------------

      final stored =
          storedSubmissions(backend);

      final submissionCreated =
          stored.isNotEmpty;

      // -----------------------------------------------
      // STEP 15: OBSERVED RESULT
      // -----------------------------------------------

      final observed = <String, bool>{
        'submissionCreated':
            submissionCreated,
        'titleRequiredVisible':
            titleRequiredVisible,
        'stillOnForm':
            stillOnForm,
      };

      print(
        'CASE-049 observed=$observed',
      );

      printOnFailure(
        'CASE-049 diagnostics:\n'
        'observed=$observed\n'
        'snackbars=$messages\n'
        'inlineErrors=$inlineErrors\n'
        'visibleTexts=$visibleTexts\n'
        'storedSubmissions=$stored',
      );

      // ===============================================
      // STEP 16: FINAL ASSERTIONS
      // ===============================================

      expect(
        submissionCreated,
        isFalse,
        reason:
            'CASE-049: An empty title '
            'must prevent story submission.',
      );

      expect(
        stillOnForm,
        isTrue,
        reason:
            'CASE-049: The contributor '
            'must remain on the submission form.',
      );

      expect(
        titleRequiredVisible,
        isTrue,
        reason:
            'CASE-049: A title-specific '
            'validation error must be shown.',
      );

      // -----------------------------------------------
      // STEP 17: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
