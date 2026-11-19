import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../services/narrative_source_formatter.dart';

/// References attached by the RAG generator, shown as tappable HTTPS links.
/// Opening a link does not imply that HeritageBot has independently verified
/// every historical statement: tourists can inspect the cited source directly.
class NarrativeReferenceLinks extends StatelessWidget {
  final String narrative;

  const NarrativeReferenceLinks({super.key, required this.narrative});

  Future<void> _openReference(
    BuildContext context,
    NarrativeReferenceLink source,
  ) async {
    try {
      final opened = await launchUrl(
        source.url,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to open source. Check your browser and internet connection.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to open source. Check your browser and internet connection.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sources = NarrativeSourceFormatter.clickableReferences(narrative);
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.fact_check_rounded, color: AppColors.brown),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'REFERENCES USED BY HERITAGEBOT RAG',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (sources.isEmpty)
              const Text(
                'No clickable, approved historical reference was cited for this narrative. Ask an administrator to review the AI Knowledge Base.',
                style: TextStyle(color: AppColors.textMuted, height: 1.45),
              )
            else ...[
              const Text(
                'Tap a source to open its original website and check the historical evidence.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              for (final source in sources)
                Semantics(
                  link: true,
                  label:
                      'Open ${source.title}, historical source ${source.citationId}',
                  child: InkWell(
                    onTap: () => _openReference(context, source),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 4,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.open_in_new_rounded,
                            color: AppColors.brown,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '[${source.citationId}] ${source.title}',
                                  style: const TextStyle(
                                    color: AppColors.brown,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                    decorationColor: AppColors.brown,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  source.url.toString(),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            const Text(
              'Sources are provided for verification; AI-generated claims still require critical review.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
