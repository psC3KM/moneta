import 'package:material_ui/material_ui.dart';

import '../constants/category_color_palette.dart';

class CategoryColorPicker extends StatelessWidget {
  const CategoryColorPicker({
    super.key,
    required this.groups,
    required this.selectedColor,
    required this.onColorSelected,
  });

  final List<CategoryColorGroup> groups;
  final int selectedColor;
  final ValueChanged<int> onColorSelected;

  @override
  Widget build(BuildContext context) {
    final isCurrentColorAvailable = groups.any(
      (group) => group.colors.contains(selectedColor),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCurrentColorAvailable) ...[
          _buildGroup(context, 'Текущий цвет', [selectedColor]),
          const SizedBox(height: 16),
        ],
        for (final group in groups) ...[
          _buildGroup(context, group.name, group.colors),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildGroup(BuildContext context, String title, List<int> colors) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors.map((value) {
            final selected = selectedColor == value;
            final color = Color(value);

            return Semantics(
              button: true,
              selected: selected,
              label: 'Цвет ${color.toARGB32().toRadixString(16)}',
              child: InkWell(
                onTap: () => onColorSelected(value),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.outlineVariant,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: selected
                      ? Icon(
                          Icons.check,
                          color: color.computeLuminance() > 0.5
                              ? Colors.black87
                              : Colors.white,
                          size: 22,
                        )
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
