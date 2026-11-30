import 'package:flutter/material.dart' hide Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';

class SecondaryText extends StatelessWidget {
  const SecondaryText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
