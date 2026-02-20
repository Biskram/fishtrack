import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/app_state.dart';
import '../utils/constants.dart';
import '../widgets/app_gradient_card.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const _demoAccounts = <String>[
    'demo1@fishtrack.app',
    'demo2@fishtrack.app',
    'demo3@fishtrack.app',
    'demo4@fishtrack.app',
    'demo5@fishtrack.app',
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ustawienia')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children:
            [
                  AppGradientCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Szybkie przełączanie kont (dev)',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Hasło: password123 • Dane zapisują się osobno dla każdego konta.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._demoAccounts.map((email) {
                    final selected = state.email == email;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surface2,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Icon(
                              selected
                                  ? Icons.check_circle
                                  : Icons.person_outline,
                              color: selected
                                  ? AppColors.success
                                  : Colors.white,
                            ),
                          ),
                          title: Text(email),
                          subtitle: Text(
                            selected ? 'Aktywne' : 'Dotknij, żeby przełączyć',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          onTap: selected
                              ? null
                              : () async {
                                  await state.switchDemoAccount(email);
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                },
                        ),
                      ),
                    );
                  }),
                ]
                .animate(interval: 60.ms)
                .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}
