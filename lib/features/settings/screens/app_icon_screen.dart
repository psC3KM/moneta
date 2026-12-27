import 'package:material_ui/material_ui.dart';

import '../../../services/app_icon_service.dart';

class AppIconScreen extends StatefulWidget {
  const AppIconScreen({super.key});

  @override
  State<AppIconScreen> createState() => _AppIconScreenState();
}

class _AppIconScreenState extends State<AppIconScreen> {
  String _selectedIconId = AppIconService.defaultIconId;
  bool _isLoading = true;
  String? _changingIconId;

  @override
  void initState() {
    super.initState();
    _loadSelectedIcon();
  }

  Future<void> _loadSelectedIcon() async {
    try {
      final iconId = await AppIconService.loadSelectedIcon();

      if (!mounted) return;

      setState(() {
        _selectedIconId = iconId;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectIcon(String iconId) async {
    if (_changingIconId != null || iconId == _selectedIconId) {
      return;
    }

    setState(() {
      _changingIconId = iconId;
    });

    try {
      await AppIconService.changeAppIcon(iconId);

      if (!mounted) return;

      setState(() {
        _selectedIconId = iconId;
        _changingIconId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Иконка приложения изменена'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _changingIconId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось изменить иконку приложения'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildIconPreview(String iconId) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/app_icons/moneta_${iconId}_background.png',
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
          Image.asset(
            'assets/app_icons/moneta_${iconId}_foreground.png',
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        ],
      ),
    );
  }

  Widget _buildIconCard(String iconId) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = iconId == _selectedIconId;
    final isChanging = iconId == _changingIconId;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _isLoading || _changingIconId != null
            ? null
            : () => _selectIcon(iconId),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? colorScheme.primary : Colors.transparent,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _buildIconPreview(iconId),
                    if (isChanging)
                      Container(
                        color: colorScheme.surface.withValues(alpha: 0.65),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                    if (isSelected)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: colorScheme.primary,
                          child: Icon(
                            Icons.check,
                            size: 18,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Вариант $iconId',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Иконка приложения')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: AppIconService.iconIds.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (context, index) {
                return _buildIconCard(AppIconService.iconIds[index]);
              },
            ),
    );
  }
}
