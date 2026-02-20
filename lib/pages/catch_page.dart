import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import 'add_catch_page.dart';

class CatchPage extends StatefulWidget {
  const CatchPage({super.key});

  @override
  State<CatchPage> createState() => _CatchPageState();
}

class _CatchPageState extends State<CatchPage> {
  Future<void> _addCatch() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AddCatchPage()));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children:
          <Widget>[
                AppGradientCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dodaj rybę',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Dodaj złowioną rybę do historii. Publikacja do społeczności działa tylko ze zdjęciem z aplikacji.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: AppGradientButton(
                          onPressed: _addCatch,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, size: 18),
                              SizedBox(width: 10),
                              Text('Dodaj rybę'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ]
              .animate(interval: 70.ms)
              .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
    );
  }
}
