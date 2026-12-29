import 'package:material_ui/material_ui.dart';

import '../constants/category_icon_palette.dart';

class CategoryIconPicker extends StatelessWidget {
  const CategoryIconPicker({
    super.key,
    required this.groups,
    required this.selectedCode,
    required this.onIconSelected,
  });

  final List<CategoryIconGroup> groups;
  final String selectedCode;
  final ValueChanged<String> onIconSelected;

  @override
  Widget build(BuildContext context) {
    final isCurrentIconAvailable = groups.any(
      (group) => group.icons.any((option) => option.code == selectedCode),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCurrentIconAvailable) ...[
          _buildGroup(context, 'Текущая иконка', [
            CategoryIconOption(
              code: selectedCode,
              icon: Icons.category_outlined,
            ),
          ]),
          const SizedBox(height: 16),
        ],
        for (final group in groups) ...[
          _buildGroup(context, group.name, group.icons),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildGroup(
    BuildContext context,
    String title,
    List<CategoryIconOption> options,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final selected = selectedCode == option.code;

            return Semantics(
              button: true,
              selected: selected,
              label: 'Иконка ${option.code}',
              child: InkWell(
                onTap: () => onIconSelected(option.code),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.secondaryContainer
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? colors.primary : colors.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Icon(
                    option.icon,
                    size: 23,
                    color: selected
                        ? colors.onSecondaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
