import 'dart:async';

import 'package:flutter/material.dart';

import '../models/public_profile.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_gradient_button.dart';
import 'public_profile_page.dart';

class FriendsSearchPage extends StatefulWidget {
  const FriendsSearchPage({super.key});

  @override
  State<FriendsSearchPage> createState() => _FriendsSearchPageState();
}

class _FriendsSearchPageState extends State<FriendsSearchPage> {
  final ApiService _api = ApiService();
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<PublicUserSummary> _results = const [];
  bool _loading = false;
  String? _error;
  final Set<String> _busyFollow = {};

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _results = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 260), () {
      _search(trimmed);
    });
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await _api.searchUsers(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Nie udało się wyszukać wędkarzy.';
      });
    }
  }

  void _openTopPost(BuildContext context, PublicTopPost post) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: AppGradientCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: InteractiveViewer(
                    child: Image(
                      image: appImageProvider(post.photoUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.surface2,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_not_supported,
                          color: Colors.white38,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      post.fish.isEmpty ? 'Zdjęcie' : post.fish,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _MiniStat(label: 'Lajki', value: '${post.likes}'),
                ],
              ),
              const SizedBox(height: 8),
              if (post.spotName.isNotEmpty)
                Text(
                  post.spotName,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('Znajdź wędkarzy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            onChanged: _onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Wpisz nazwę użytkownika…',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.textSecondary))
          else if (results.isEmpty && _controller.text.trim().length >= 2)
            const Text(
              'Brak wyników.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            Column(
              children: [
                for (final user in results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppGradientCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PublicProfilePage(userId: user.id),
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.surface2,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.surface4.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                child: const Icon(Icons.person, color: Colors.white),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  user.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              _XpChip(xp: user.xp),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _MiniStat(label: 'Ryby', value: '${user.totalFish}'),
                              _MiniStat(label: 'Gatunki', value: '${user.totalSpecies}'),
                              _MiniStat(label: 'Posty', value: '${user.posts}'),
                            ],
                          ),
                          if (user.topPosts.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 72,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: user.topPosts.length.clamp(0, 3),
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, i) {
                                  final p = user.topPosts[i];
                                  return GestureDetector(
                                    onTap: () => _openTopPost(context, p),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: AspectRatio(
                                        aspectRatio: 1,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image(
                                              image:
                                                  appImageProvider(p.photoUrl),
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  Container(
                                                    color: AppColors.surface2,
                                                    alignment: Alignment.center,
                                                    child: const Icon(
                                                      Icons
                                                          .image_not_supported,
                                                      color: Colors.white38,
                                                    ),
                                                  ),
                                            ),
                                            Positioned(
                                              left: 6,
                                              top: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      Colors.black.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                ),
                                                child: Text(
                                                  p.fish,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              right: 6,
                                              bottom: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      Colors.black.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                ),
                                                child: Text(
                                                  '${p.likes}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: AppGradientButton(
                                  onPressed: _busyFollow.contains(user.id)
                                      ? null
                                      : () async {
                                          setState(
                                            () => _busyFollow.add(user.id),
                                          );
                                          final ok = user.isFollowing
                                              ? await _api.unfollowUser(
                                                  userId: user.id,
                                                )
                                              : await _api.followUser(
                                                  userId: user.id,
                                                );
                                          if (!mounted) return;
                                          setState(
                                            () => _busyFollow.remove(user.id),
                                          );
                                          if (!ok) return;
                                          setState(() {
                                            _results = _results
                                                .map(
                                                  (u) => u.id == user.id
                                                      ? PublicUserSummary(
                                                          id: u.id,
                                                          username: u.username,
                                                          xp: u.xp,
                                                          totalFish: u.totalFish,
                                                          totalSpecies:
                                                              u.totalSpecies,
                                                          posts: u.posts,
                                                          isFollowing:
                                                              !u.isFollowing,
                                                          topPosts: u.topPosts,
                                                        )
                                                      : u,
                                                )
                                                .toList(growable: false);
                                          });
                                        },
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        user.isFollowing
                                            ? Icons.check_circle
                                            : Icons.person_add_alt_1,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        user.isFollowing
                                            ? 'Obserwujesz'
                                            : 'Obserwuj',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.surface4.withValues(alpha: 0.7)),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _XpChip extends StatelessWidget {
  final int xp;

  const _XpChip({required this.xp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
      ),
      child: Text(
        '$xp XP',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
