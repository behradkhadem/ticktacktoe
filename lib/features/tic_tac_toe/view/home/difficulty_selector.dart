import 'package:flutter/material.dart';

import '../../model/data/difficulty.dart';
import '../game_labels.dart';

class DifficultySelector extends StatelessWidget {
  const DifficultySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Difficulty selected;
  final ValueChanged<Difficulty>? onChanged;

  static const _padding = 8.0;
  static const _iconSize = 16.0;

  double _horizontalWidth(BuildContext context, TextStyle? style) {
    var widestSegment = 48.0;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    for (final difficulty in Difficulty.values) {
      painter.text = TextSpan(text: difficulty.label, style: style);
      painter.layout();
      // Reserve room for selection on any segment to keep the layout stable.
      final width = painter.width + 2 * _padding + _iconSize + 8;
      if (width > widestSegment) widestSegment = width;
    }
    painter.dispose();
    return widestSegment * Difficulty.values.length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge;
    final horizontalWidth = _horizontalWidth(context, textStyle);
    return LayoutBuilder(
      builder: (context, constraints) => SegmentedButton<Difficulty>(
        direction: constraints.maxWidth >= horizontalWidth
            ? Axis.horizontal
            : Axis.vertical,
        selected: {selected},
        onSelectionChanged: onChanged == null
            ? null
            : (selection) => onChanged!(selection.single),
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(textStyle),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: _padding, vertical: 8),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colors.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            return states.contains(WidgetState.selected)
                ? colors.primaryContainer
                : colors.surfaceContainerLow;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return null;
            return states.contains(WidgetState.selected)
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant;
          }),
        ),
        selectedIcon: const Icon(Icons.check, size: _iconSize),
        segments: [
          for (final difficulty in Difficulty.values)
            ButtonSegment(
              value: difficulty,
              label: Text(
                difficulty.label,
                key: Key('difficulty_${difficulty.name}'),
              ),
            ),
        ],
      ),
    );
  }
}
