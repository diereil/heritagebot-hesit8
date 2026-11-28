import 'package:flutter/material.dart';

import '../../services/heritage_translation_service.dart';
import '../../services/language_service.dart';

/// On-screen translation only: the original journal and site records remain
/// unchanged. Failures are visible instead of silently implying translation.
class HeritageTranslatedContent extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const HeritageTranslatedContent({super.key, required this.text, this.style});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageController.current,
      builder: (context, language, _) {
        if (language.code == 'en' || text.trim().isEmpty) {
          return Text(text, style: style);
        }
        return FutureBuilder<String>(
          future: HeritageTranslationService().translateForDisplay(
            text: text,
            languageCode: language.code,
          ),
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return Text(snapshot.data!, style: style);
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    appText(language.code, 'translationUnavailable'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.redAccent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(text, style: style),
                ],
              );
            }
            return Text(
              appText(language.code, 'translatingContent'),
              style: style,
            );
          },
        );
      },
    );
  }
}
