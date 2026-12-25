import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'common_widgets.dart';
import 'food_image.dart';

/// Autores y licencias de las fotos de alimentos, como piden sus licencias.
class PhotoCreditsRow extends StatelessWidget {
  const PhotoCreditsRow({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => GroupedSurface(
    color: color,
    children: [
      HelpyRow(
        title: 'Fotos de los alimentos',
        subtitle: 'Wikimedia Commons: autores y licencias',
        onTap: () => showHelpySheet<void>(
          context,
          title: 'Fotos de los alimentos',
          builder: (_) => const _Credits(),
        ),
      ),
    ],
  );
}

class _Credits extends StatefulWidget {
  const _Credits();

  @override
  State<_Credits> createState() => _CreditsState();
}

class _CreditsState extends State<_Credits> {
  final _credits = FoodPhotos.credits();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: HelpyTokens.of(context).inkSoft);
    return FutureBuilder(
      future: _credits,
      builder: (context, snapshot) {
        final rows = snapshot.data;
        if (rows == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: CupertinoActivityIndicator(),
          );
        }
        return SelectableText(
          [
            'Fotos recortadas y reducidas para la app.',
            for (final row in rows)
              '${row.title}\n${row.author} · ${row.license}\n${row.source}',
          ].join('\n\n'),
          style: style,
        );
      },
    );
  }
}
