
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heritagebot/main.dart' as app;

import '../support/heritagebot_fixtures.dart';
import '../support/story_submission_flow.dart';

// =====================================================
// HERITAGEBOT - TEST CASE 050
// =====================================================
//
// Proponent: James Stephen O. Ramos
// Module: Community Contributor Management
// Unit: Submit Heritage Story
//
// Description:
// Submit empty story body.
//
// Expected Result:
// Show required-field error and do not save.
//
// Current application fields:
// 1. Story Title
// 2. Heritage Story
// 3. Source URL (optional)
//
// Actual button: Submit for Review
//
// No production lib/ modifications.
// Fake Firebase only.
// =====================================================

const FakeAuthAccount kContributor = FakeAuthAccount(
  uid: 'case050-contributor-uid',
  email: 'case050.contributor@heritagebot.test',
  password: 'Case050Pass!',
  displayName: 'James Contributor',
);

const String kTitle =
    'The Bell Ringers of Casa Gorordo';

const String kStory = '';

const String kSourceUrl =
    'https://www.nationalmuseum.gov.ph/';

late HeritageBotTestBackend backend;

// =====================================================
// FIND FORM FIELD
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
// FIND SUBMIT BUTTON
// =====================================================

Finder submitButtonFinder() {
  final screen = find.byType(
    app.SubmitCommunityStoryScreen,
  );

  final label = find.descendant(
    of: screen,
    matching: find.text('Submit for Review'),
  );

  return find.ancestor(
    of: label,
    matching: find.byType(ElevatedButton),
  );
}

// =====================================================
// SCROLL TO SUBMIT BUTTON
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
          'CASE-050: The submission form '
          'must be scrollable.',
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
        'CASE-050: Submit for Review '
        'button must be available.',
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
    'CASE-050 - Submit empty story body: '
    'required-field error is shown',
    (WidgetTester tester) async {
      usePhoneSurface(tester);

      // -----------------------------------------------
      // STEP 1: VERIFY TEST INPUTS
      // -----------------------------------------------

      expect(
        kTitle.length,
        greaterThanOrEqualTo(5),
      );

      expect(
        kStory,
        isEmpty,
      );

      expect(
        Uri.parse(kSourceUrl).scheme,
        'https',
      );

      // -----------------------------------------------
      // STEP 2: SIGN IN CONTRIBUTOR
      // -----------------------------------------------

      await signInBeforeLaunch(kContributor);

      // -----------------------------------------------
      // STEP 3: OPEN STORY FORM
      // -----------------------------------------------

      await openSubmitStoryScreen(tester);

      final form = find.byType(
        app.SubmitCommunityStoryScreen,
      );

      expect(
        form,
        findsOneWidget,
      );

      expect(
        storedSubmissions(backend),
        isEmpty,
        reason:
            'CASE-050: No submission '
            'must exist before testing.',
      );

      // -----------------------------------------------
      // STEP 4: FIND ALL THREE FIELDS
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
      // STEP 5: ENTER VALID TITLE
      // -----------------------------------------------

      await tester.ensureVisible(titleField);

      await tester.enterText(
        titleField,
        kTitle,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 6: LEAVE HERITAGE STORY EMPTY
      // -----------------------------------------------

      await tester.ensureVisible(storyField);

      await tester.enterText(
        storyField,
        kStory,
      );

      await tester.pump();

      // -----------------------------------------------
      // STEP 7: ENTER VALID SOURCE URL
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
      // STEP 8: VERIFY INPUT VALUES
      // -----------------------------------------------

      final titleValue = tester
          .widget<TextField>(titleField)
          .controller
          ?.text
          .trim();

      final storyValue = tester
          .widget<TextField>(storyField)
          .controller
          ?.text
          .trim();

      final sourceValue = tester
          .widget<TextField>(sourceField)
          .controller
          ?.text
          .trim();

      expect(
        titleValue,
        kTitle,
      );

      expect(
        storyValue,
        isEmpty,
        reason:
            'CASE-050: The story body '
            'must remain empty.',
      );

      expect(
        sourceValue,
        kSourceUrl,
      );

      print(
        'CASE-050 emptyStoryConfirmed=true',
      );

      // -----------------------------------------------
      // STEP 9: FIND SUBMIT BUTTON
      // -----------------------------------------------

      final submitButton =
          await locateSubmitButton(tester);

      await tester.ensureVisible(submitButton);

      await tester.pump();

      // -----------------------------------------------
      // STEP 10: ATTEMPT STORY SUBMISSION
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
      // STEP 11: READ VALIDATION MESSAGES
      // -----------------------------------------------

      final messages = snackBarTexts(tester);

      final stillOnForm =
          form.evaluate().isNotEmpty;

      final visibleTexts = tester
          .widgetList<Text>(
            find.descendant(
              of: form,
              matching: find.byType(Text),
            ),
          )
          .map(
            (widget) =>
                widget.data ??
                widget.textSpan?.toPlainText() ??
                '',
          )
          .where(
            (text) => text.trim().isNotEmpty,
          )
          .toList();

      final inlineErrors = tester
          .widgetList<InputDecorator>(
            find.descendant(
              of: form,
              matching: find.byType(InputDecorator),
            ),
          )
          .map(
            (widget) =>
                widget.decoration.errorText ?? '',
          )
          .where(
            (text) => text.trim().isNotEmpty,
          )
          .toList();

      print(
        'CASE-050 snackbar messages=$messages',
      );

      print(
        'CASE-050 inline errors=$inlineErrors',
      );

      print(
        'CASE-050 visible form texts=$visibleTexts',
      );

      // -----------------------------------------------
      // STEP 12: CHECK STORY-BODY VALIDATION
      // -----------------------------------------------

      final bodyErrorPattern = RegExp(
        r'(story|content|body|narrative)'
        r'.{0,100}'
        r'(required|empty|enter|provide|write|at least|minimum|characters|short|meaningful)'
        r'|'
        r'(required|empty|enter|provide|write|at least|minimum)'
        r'.{0,100}'
        r'(story|content|body|narrative)',
        caseSensitive: false,
      );

      bool isBodyError(String message) {
        return bodyErrorPattern.hasMatch(message) &&
            !RegExp(
              r'title',
              caseSensitive: false,
            ).hasMatch(message);
      }

      final bodyErrorInSnackbar =
          messages.any(isBodyError);

      final bodyErrorInForm =
          visibleTexts.any(isBodyError);

      final bodyErrorInline =
          inlineErrors.any(isBodyError);

      final bodyRequiredVisible =
          stillOnForm &&
          (
            bodyErrorInSnackbar ||
            bodyErrorInForm ||
            bodyErrorInline
          );

      // -----------------------------------------------
      // STEP 13: VERIFY NO FIRESTORE WRITE
      // -----------------------------------------------

      final stored =
          storedSubmissions(backend);

      final submissionCreated =
          stored.isNotEmpty;

      // -----------------------------------------------
      // STEP 14: OBSERVED RESULTS
      // -----------------------------------------------

      final observed = <String, bool>{
        'submissionCreated':
            submissionCreated,
        'bodyRequiredVisible':
            bodyRequiredVisible,
        'stillOnForm':
            stillOnForm,
      };

      print(
        'CASE-050 observed=$observed',
      );

      printOnFailure(
        'CASE-050 diagnostics:\n'
        'observed=$observed\n'
        'messages=$messages\n'
        'inlineErrors=$inlineErrors\n'
        'visibleTexts=$visibleTexts\n'
        'storedSubmissions=$stored',
      );

      // ===============================================
      // STEP 15: FINAL ASSERTIONS
      // ===============================================

      expect(
        submissionCreated,
        isFalse,
        reason:
            'CASE-050: An empty story body '
            'must not create a submission.',
      );

      expect(
        stillOnForm,
        isTrue,
        reason:
            'CASE-050: The contributor '
            'must remain on the submission form.',
      );

      expect(
        bodyRequiredVisible,
        isTrue,
        reason:
            'CASE-050: The form must show '
            'a story-body validation error '
            'when the heritage story is empty.',
      );

      // -----------------------------------------------
      // STEP 16: CLEANUP
      // -----------------------------------------------

      await unmountApp(tester);
    },
  );
}
