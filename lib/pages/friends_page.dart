import 'package:flutter/material.dart';

import '../models/friend.dart';
import '../services/api_service.dart';
import '../utils/app_config.dart';
import '../utils/constants.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import 'friends_search_page.dart';
import 'public_profile_page.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final ApiService _api = ApiService();
  bool _loading = false;
  List<FriendUser> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await _api.getMyFollows();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _unfollow(String userId) async {
    final ok = await _api.unfollowUser(userId: userId);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _items = _items.where((u) => u.id != userId).toList(growable: false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppGradientButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FriendsSearchPage(),
                ),
              );
              if (mounted) _load();
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_add_alt_1),
                SizedBox(width: 10),
                Text('Dodaj znajomego'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(
                child: Text(
                  'Nie masz jeszcze znajomych.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            Column(
              children: [
                for (final u in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _FriendTile(
                      user: u,
                      onOpen: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PublicProfilePage(userId: u.id),
                          ),
                        );
                      },
                      onRemove: () => _unfollow(u.id),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final FriendUser user;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _FriendTile({
    required this.user,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final level = AppConfig.currentLevel(user.xp).name;
    return AppGradientCard(
      padding: const EdgeInsets.all(14),
      onTap: onOpen,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.surface4.withValues(alpha: 0.7),
              ),
            ),
            child: const Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  level,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${user.xp} XP',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Usuń',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
