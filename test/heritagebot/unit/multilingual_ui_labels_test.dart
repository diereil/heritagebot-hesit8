import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/language_service.dart';
import 'package:heritagebot/ui/widgets/heritage_localized_text.dart';
import '../support/heritagebot_test_harness.dart' show testAppShell;

void main() {
  test('common labels are present for 7 HeritageBot languages', () {
    for (final code in ['en','fil','ja','ko','zh','nl','es']) {
      expect(appText(code, 'changePassword'), isNotEmpty);
      expect(translateUiText(code, 'Save New Password'), isNotEmpty);
    }
    expect(translateUiText('ja', 'Walking'), '徒歩');
    expect(translateUiText('es', 'Source URL (optional)'), 'URL de la fuente (opcional)');
  });
  testWidgets('localized label reacts when preferred language changes', (tester) async {
    final original = LanguageController.current.value.code;
    try {
      LanguageController.current.value = languageByCode('ja');
      await tester.pumpWidget(testAppShell(home: Scaffold(body: HeritageLocalizedText('Walking'))));
      expect(find.text('徒歩'), findsOneWidget);
      LanguageController.current.value = languageByCode('es');
      await tester.pump();
      expect(find.text('A pie'), findsOneWidget);
    } finally {
      LanguageController.current.value = languageByCode(original);
    }
  });
}
