import 'package:flutter/material.dart';

import '../data/help_guides.dart';

class TypeFreeHelpDialog extends StatelessWidget {
  const TypeFreeHelpDialog({
    super.key,
    required this.language,
    required this.title,
    required this.separateLanguages,
    required this.coachAvailable,
  });

  final String language, title;
  final bool separateLanguages;
  final bool coachAvailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chapters = helpGuide(language).chapters(
      separateLanguages: separateLanguages,
      coachAvailable: coachAvailable,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      backgroundColor: theme.colorScheme.surface,
      child: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 10, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final chapter in chapters)
                    ExpansionTile(
                      initiallyExpanded: chapter == chapters.first,
                      title: Text(chapter.title),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chapter.body, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
