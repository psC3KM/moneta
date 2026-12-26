import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';

class OperationsScreen extends StatelessWidget {
  const OperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Пока нет операций',
        description: 'Добавьте первый расход или доход, чтобы начать вести учёт финансов.',
      ),
    );
  }
}
