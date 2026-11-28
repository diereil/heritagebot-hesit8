import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/language_service.dart';

void main() {
  test('seven supported languages retain their own journal and profile labels', () {
    expect(supportedLanguages.map((l) => l.code).toSet(),
        <String>{'en', 'fil', 'ko', 'ja', 'zh', 'nl', 'es'});
    for (final language in supportedLanguages) {
      expect(appText(language.code, 'myJournal').isNotEmpty, isTrue);
      expect(appText(language.code, 'profile').isNotEmpty, isTrue);
      expect(appText(language.code, 'translatingContent').isNotEmpty, isTrue);
    }
    expect(appText('ja', 'myJournal'), 'マイジャーナル');
    expect(appText('nl', 'profile'), 'Profiel');
  });

  test('journal and notification controls translate into the selected language', () {
    expect(translateUiText('ja', 'Edit'), '編集');
    expect(translateUiText('ja', 'Delete'), '削除');
    expect(translateUiText('ko', 'Notifications'), '알림');
    expect(translateUiText('es', 'Stories'), 'Historias');
    expect(translateUiText('nl', 'Role'), 'Rol');
    expect(translateUiText('fil', 'Contribute'), 'Mag-ambag');
  });
}
