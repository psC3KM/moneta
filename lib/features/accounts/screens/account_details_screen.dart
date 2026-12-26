import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Счета пока не добавлены',
        description:
            'Здесь будут отображаться ваши карты, наличные и другие счета.',
      ),
    );
  }
}
