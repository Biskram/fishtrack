import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import 'add_catch_page.dart';
import '../ui/app_theme.dart';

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
    final chrome = context.chrome;
    return ListView(
      padding: const EdgeInsets.all(16),
      children:
          <Widget>[
                AppGradientCard(
                  gradient: LinearGradient(
                    colors: [
                      chrome.cardBackgroundAlt,
                      chrome.cardBackground,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderColor: Colors.white.withValues(alpha: 0.08),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              gradient: chrome.primaryGradient,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: chrome.favoriteSpotShadow.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_chart_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dodaj rybę',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Dodaj zdjęcie, wybierz gatunek i zapisz połów w kilka chwil.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: AppGradientButton(
                          onPressed: _addCatch,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add, size: 18),
                              SizedBox(width: 10),
                              Text('Dodaj zdjęcie ryby'),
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
