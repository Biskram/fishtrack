// ignore_for_file: unused_field

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/saved_water.dart';
import '../models/spot_rating.dart';
import '../models/water_community.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/app_toast.dart';
import '../widgets/spot_header.dart';
import '../widgets/spot_tabs.dart';
import 'add_catch_page.dart';
import 'forecast_page.dart';

class SpotCommunityPage extends StatefulWidget {
  final String spotId;
  final String spotName;
  final String? hydroFeatureId;

  const SpotCommunityPage({
    super.key,
    required this.spotId,
    required this.spotName,
    this.hydroFeatureId,
  });

  @override
  State<SpotCommunityPage> createState() => _SpotCommunityPageState();
}

class _SpotCommunityPageState extends State<SpotCommunityPage> {
  static const _bg = Color(0xFF0F172A);
  static const _card = Color(0xFF1A1F26);
  static const _panel = Color(0xFF1F2B48);
  static const _panelDeep = Color(0xFF0B1121);
  static const _accent = Color(0xFF3B82F6);
  static const _accentSoft = Color(0xFF5B8DEF);
  static const _muted = Color(0xFF94A3B8);

  final ApiService _api = ApiService();
  final LocationService _location = const LocationService();

  bool _communityLoading = false;
  String? _communityError;
  WaterCommunitySnapshot? _community;
  List<SpotRatingReview> _reviewsOverride = const [];
  List<SpotTip> _tipsOverride = const [];
  SpotRatingValues _draftRating = SpotRatingValues.defaults();
  bool _ratingSubmitting = false;
  bool _showAddReview = false;
  bool _showAddTip = false;
  int _communityPanelIndex = 0;

  List<SavedWater> _myWaters = const [];
  (double, double)? _userPos;
  double? _spotLatOverride;
  double? _spotLngOverride;

  @override
  void initState() {
    super.initState();
    _loadActionsData();
    _loadCommunity();
  }

  Future<void> _loadActionsData() async {
    final pos = await _location.getCurrentLocation();
    final waters = await _api.getMyWaters();
    if (!mounted) return;
    setState(() {
      _userPos = pos == null ? null : (pos.$1, pos.$2);
      _myWaters = waters;
      final targetKey = widget.spotName;
      for (final w in waters) {
        if ((widget.hydroFeatureId != null &&
                w.hydroFeatureId == widget.hydroFeatureId) ||
            w.spotId == widget.spotId ||
            sameNameKey(w.nameKey, targetKey)) {
          _spotLatOverride = w.centroidLat;
          _spotLngOverride = w.centroidLng;
          break;
        }
      }
    });
  }

  Future<void> _loadCommunity() async {
    if (_communityLoading) return;
    setState(() {
      _communityLoading = true;
      _communityError = null;
    });
    try {
      final hydroId = widget.hydroFeatureId;
      final key = normalizeNameKeySearch(widget.spotName);
      final snap = await _api.getWaterCommunity(
        spotId: null,
        nameKey: hydroId == null ? key : null,
        hydroFeatureId: hydroId,
        days: 7,
        limit: 80,
      );
      if (!mounted) return;
      setState(() {
        _community = snap;
        _reviewsOverride = snap.reviews;
        _tipsOverride = snap.tips;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _communityError = 'Nie udało się pobrać społeczności miejscówki.\n$e';
      });
    } finally {
      if (mounted) {
        setState(() => _communityLoading = false);
      } else {
        _communityLoading = false;
      }
    }
  }

  double? get _distanceKm {
    final pos = _userPos;
    final lat = _spotLatOverride;
    final lng = _spotLngOverride;
    if (pos == null || lat == null || lng == null) return null;
    return haversineKm(lat1: pos.$1, lng1: pos.$2, lat2: lat, lng2: lng);
  }

  Future<void> _submitRating() async {
    if (_ratingSubmitting) return;
    setState(() => _ratingSubmitting = true);
    final state = AppStateScope.of(context);
    final ok = await state.rateSpotRemote(widget.spotId, _draftRating);
    if (!mounted) return;
    setState(() => _ratingSubmitting = false);
    showAppToast(
      context,
      message: ok ? 'Zapisano opinię.' : 'Nie udało się zapisać opinii.',
      icon: ok ? AppToastIcon.success : AppToastIcon.error,
    );
    if (ok) {
      await _loadCommunity();
      setState(() => _showAddReview = false);
    }
  }

  Future<void> _voteReview(SpotRatingReview review, bool helpful) async {
    if (review.myVote != null) return;
    try {
      final result = await _api.voteSpotReview(
        spotId: review.spotId,
        reviewId: review.id,
        helpful: helpful,
      );
      if (!mounted) return;
      setState(() {
        final idx = _reviewsOverride.indexWhere((r) => r.id == review.id);
        if (idx == -1) return;
        final updated = SpotRatingReview(
          id: review.id,
          spotId: review.spotId,
          username: review.username,
          createdAt: review.createdAt,
          values: review.values,
          helpful: (result['helpful'] as int?) ?? review.helpful,
          notHelpful: (result['notHelpful'] as int?) ?? review.notHelpful,
          myVote: result['myVote'] as bool?,
          comments: review.comments,
        );
        final next = [..._reviewsOverride];
        next[idx] = updated;
        _reviewsOverride = next;
      });
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Nie udało się zapisać głosu.',
        icon: AppToastIcon.error,
      );
    }
  }

  Future<void> _addReviewComment(SpotRatingReview review, String text) async {
    final value = text.trim();
    if (value.length < 3) return;
    try {
      final comment = await _api.addSpotReviewComment(
        spotId: review.spotId,
        reviewId: review.id,
        text: value,
      );
      if (!mounted) return;
      setState(() {
        final idx = _reviewsOverride.indexWhere((r) => r.id == review.id);
        if (idx == -1) return;
        final existing = _reviewsOverride[idx];
        final nextComment = SpotReviewComment.fromJson(comment);
        final updated = SpotRatingReview(
          id: existing.id,
          spotId: existing.spotId,
          username: existing.username,
          createdAt: existing.createdAt,
          values: existing.values,
          helpful: existing.helpful,
          notHelpful: existing.notHelpful,
          myVote: existing.myVote,
          comments: [...existing.comments, nextComment],
        );
        final next = [..._reviewsOverride];
        next[idx] = updated;
        _reviewsOverride = next;
      });
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Nie udało się dodać komentarza.',
        icon: AppToastIcon.error,
      );
    }
  }

  Future<void> _addTip(String text) async {
    final value = text.trim();
    if (value.length < 3) return;
    try {
      final json = await _api.addSpotTip(spotId: widget.spotId, text: value);
      if (!mounted) return;
      final added = SpotTip.fromJson(json);
      setState(() {
        _tipsOverride = [added, ..._tipsOverride];
        _showAddTip = false;
      });
      showAppToast(
        context,
        message: 'Dodano poradę.',
        icon: AppToastIcon.success,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Nie udało się dodać porady.',
        icon: AppToastIcon.error,
      );
    }
  }

  Future<void> _voteTip(SpotTip tip, bool helpful) async {
    if (tip.myVote != null) return;
    try {
      final result = await _api.voteSpotTip(
        spotId: tip.spotId.isEmpty ? widget.spotId : tip.spotId,
        tipId: tip.id,
        helpful: helpful,
      );
      if (!mounted) return;
      setState(() {
        final idx = _tipsOverride.indexWhere((t) => t.id == tip.id);
        if (idx == -1) return;
        final next = [..._tipsOverride];
        next[idx] = SpotTip(
          id: tip.id,
          spotId: tip.spotId,
          username: tip.username,
          text: tip.text,
          createdAt: tip.createdAt,
          updatedAt: tip.updatedAt,
          helpful: (result['helpful'] as int?) ?? tip.helpful,
          notHelpful: (result['notHelpful'] as int?) ?? tip.notHelpful,
          myVote: result['myVote'] as bool?,
        );
        _tipsOverride = next;
      });
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Nie udało się zapisać głosu.',
        icon: AppToastIcon.error,
      );
    }
  }

  Future<void> _navigateToSpot() async {
    final lat = _spotLatOverride;
    final lng = _spotLngOverride;
    if (lat == null || lng == null) return;
    final uri = Uri.parse('https://maps.apple.com/?ll=$lat,$lng');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _onTabSelected(SpotPrimaryTab tab) {
    if (tab == SpotPrimaryTab.community) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: ForecastPage(
            spotId: widget.spotId,
            spotName: widget.spotName,
          ),
        ),
      ),
    );
  }

  void _updateDraft(String field, int value) {
    setState(() {
      switch (field) {
        case 'cleanliness':
          _draftRating = SpotRatingValues(
            cleanliness: value,
            bites: _draftRating.bites,
            fishCondition: _draftRating.fishCondition,
            access: _draftRating.access,
            quiet: _draftRating.quiet,
            fishingSpots: _draftRating.fishingSpots,
          );
          break;
        case 'bites':
          _draftRating = SpotRatingValues(
            cleanliness: _draftRating.cleanliness,
            bites: value,
            fishCondition: _draftRating.fishCondition,
            access: _draftRating.access,
            quiet: _draftRating.quiet,
            fishingSpots: _draftRating.fishingSpots,
          );
          break;
        case 'fishCondition':
          _draftRating = SpotRatingValues(
            cleanliness: _draftRating.cleanliness,
            bites: _draftRating.bites,
            fishCondition: value,
            access: _draftRating.access,
            quiet: _draftRating.quiet,
            fishingSpots: _draftRating.fishingSpots,
          );
          break;
        case 'access':
          _draftRating = SpotRatingValues(
            cleanliness: _draftRating.cleanliness,
            bites: _draftRating.bites,
            fishCondition: _draftRating.fishCondition,
            access: value,
            quiet: _draftRating.quiet,
            fishingSpots: _draftRating.fishingSpots,
          );
          break;
        case 'quiet':
          _draftRating = SpotRatingValues(
            cleanliness: _draftRating.cleanliness,
            bites: _draftRating.bites,
            fishCondition: _draftRating.fishCondition,
            access: _draftRating.access,
            quiet: value,
            fishingSpots: _draftRating.fishingSpots,
          );
          break;
        case 'fishingSpots':
          _draftRating = SpotRatingValues(
            cleanliness: _draftRating.cleanliness,
            bites: _draftRating.bites,
            fishCondition: _draftRating.fishCondition,
            access: _draftRating.access,
            quiet: _draftRating.quiet,
            fishingSpots: value,
          );
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _community;
    final avg = snapshot?.ratingAvg?.overall;
    final ratingCount = snapshot?.ratingCount ?? 0;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            SpotHeader(title: widget.spotName),
            SpotTabs(active: SpotPrimaryTab.community, onChanged: _onTabSelected),
            Expanded(
              child: _communityLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _communityError != null
                      ? Center(
                          child: Text(
                            _communityError!,
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _LocationCard(
                                name: widget.spotName,
                                distanceKm: _distanceKm,
                                onNavigate: _navigateToSpot,
                                onAddPost: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => AddCatchPage(
                                        initialSpotId: widget.spotId,
                                        initialSpotName: widget.spotName,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              _CommunityOpinionTipsPanel(
                                panelIndex: _communityPanelIndex,
                                onPanelChanged: (value) =>
                                    setState(() => _communityPanelIndex = value),
                                average: avg,
                                count: ratingCount,
                                values: snapshot?.ratingAvg,
                                showAdd: _showAddReview,
                                onToggleAdd: () =>
                                    setState(() => _showAddReview = !_showAddReview),
                                onSubmit: _ratingSubmitting ? null : _submitRating,
                                draft: _draftRating,
                                onChange: _updateDraft,
                                reviews: _reviewsOverride,
                                onVoteReview: _voteReview,
                                onAddReviewComment: _addReviewComment,
                                tips: _tipsOverride,
                                showAddTip: _showAddTip,
                                onToggleAddTip: () =>
                                    setState(() => _showAddTip = !_showAddTip),
                                onSubmitTip: _addTip,
                                onVoteTip: _voteTip,
                              ),
                              if ((_community?.items ?? []).isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _RecentPhotosGrid(items: _community!.items),
                              ],
                              if ((_community?.fishStats ?? {}).isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _FishCards(
                                  stats: _community!.fishStats,
                                  items: _community!.items,
                                ),
                              ],
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final String name;
  final double? distanceKm;
  final VoidCallback? onNavigate;
  final VoidCallback? onAddPost;

  const _LocationCard({
    required this.name,
    required this.distanceKm,
    this.onNavigate,
    this.onAddPost,
  });

  @override
  Widget build(BuildContext context) {
    final distanceLabel =
        distanceKm == null ? '— km' : '${distanceKm!.toStringAsFixed(1)} km';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F26),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(Icons.place, color: Color(0xFF60A5FA)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: const Text(
                            'JEZIORO',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          distanceLabel,
                          style: const TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Polska',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.share),
                color: const Color(0xFF94A3B8),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onNavigate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.navigation, size: 16),
                  label: const Text(
                    'Nawiguj',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAddPost,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFF232930),
                  ),
                  icon: const Icon(Icons.add, size: 16, color: Color(0xFF34D399)),
                  label: const Text(
                    'Dodaj wpis',
                    style: TextStyle(fontWeight: FontWeight.w700),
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

class _CommunityOpinionTipsPanel extends StatelessWidget {
  final int panelIndex;
  final ValueChanged<int> onPanelChanged;
  final double? average;
  final int count;
  final SpotRatingAverages? values;
  final bool showAdd;
  final VoidCallback onToggleAdd;
  final VoidCallback? onSubmit;
  final SpotRatingValues draft;
  final void Function(String, int) onChange;
  final List<SpotRatingReview> reviews;
  final void Function(SpotRatingReview, bool) onVoteReview;
  final Future<void> Function(SpotRatingReview, String) onAddReviewComment;
  final List<SpotTip> tips;
  final bool showAddTip;
  final VoidCallback onToggleAddTip;
  final Future<void> Function(String) onSubmitTip;
  final Future<void> Function(SpotTip, bool) onVoteTip;

  const _CommunityOpinionTipsPanel({
    required this.panelIndex,
    required this.onPanelChanged,
    required this.average,
    required this.count,
    required this.values,
    required this.showAdd,
    required this.onToggleAdd,
    required this.onSubmit,
    required this.draft,
    required this.onChange,
    required this.reviews,
    required this.onVoteReview,
    required this.onAddReviewComment,
    required this.tips,
    required this.showAddTip,
    required this.onToggleAddTip,
    required this.onSubmitTip,
    required this.onVoteTip,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ReviewsSection(
          average: average,
          count: count,
          values: values,
          showAdd: showAdd,
          onToggleAdd: onToggleAdd,
          onSubmit: onSubmit,
          draft: draft,
          onChange: onChange,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1121),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SwitchTabButton(
                  label: 'Opinie',
                  active: panelIndex == 0,
                  onTap: () => onPanelChanged(0),
                ),
              ),
              Expanded(
                child: _SwitchTabButton(
                  label: 'Porady',
                  active: panelIndex == 1,
                  onTap: () => onPanelChanged(1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (panelIndex == 0)
          _ReviewsList(
            reviews: reviews,
            onVote: onVoteReview,
            onAddComment: onAddReviewComment,
          )
        else
          _TipsSection(
            tips: tips,
            showAdd: showAddTip,
            onToggleAdd: onToggleAddTip,
            onSubmit: onSubmitTip,
            onVote: onVoteTip,
          ),
      ],
    );
  }
}

class _SwitchTabButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SwitchTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final double? average;
  final int count;
  final SpotRatingAverages? values;
  final bool showAdd;
  final VoidCallback onToggleAdd;
  final VoidCallback? onSubmit;
  final SpotRatingValues draft;
  final void Function(String, int) onChange;

  const _ReviewsSection({
    required this.average,
    required this.count,
    required this.values,
    required this.showAdd,
    required this.onToggleAdd,
    required this.onSubmit,
    required this.draft,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final hasRatings = count > 0 && average != null;
    final shownAverage = hasRatings ? average! : 0.0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1121),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
                    ),
                    child: const Icon(Icons.star, size: 16, color: Colors.amber),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Opinie miejscówki',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: onToggleAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(showAdd ? 'Anuluj' : 'Dodaj opinię'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2B48).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Row(
              children: [
                Container(
                  width: 90,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1121),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        hasRatings ? shownAverage.toStringAsFixed(1) : '—',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          return Icon(
                            Icons.star,
                            size: 12,
                            color: hasRatings && index < shownAverage.round()
                                ? Colors.amber
                                : Colors.white24,
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$count opinii',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      _StatBar(label: 'Dojazd', value: values?.access),
                      const SizedBox(height: 8),
                      _StatBar(label: 'Czystość', value: values?.cleanliness),
                      const SizedBox(height: 8),
                      _StatBar(label: 'Ilość brań', value: values?.bites),
                      const SizedBox(height: 8),
                      _StatBar(
                        label: 'Kondycja ryb',
                        value: values?.fishCondition,
                      ),
                      const SizedBox(height: 8),
                      _StatBar(label: 'Spokój', value: values?.quiet),
                      const SizedBox(height: 8),
                      _StatBar(
                        label: 'Miejsca',
                        value: values?.fishingSpots,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showAdd) ...[
            const SizedBox(height: 16),
            _AddReviewForm(
              draft: draft,
              onChange: onChange,
              onSubmit: onSubmit,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final String label;
  final double? value;

  const _StatBar({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final shown = value;
    final double pct = shown == null ? 0 : (shown / 5).clamp(0.0, 1.0).toDouble();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              shown == null ? '—' : shown.toStringAsFixed(1),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: Colors.black.withValues(alpha: 0.2),
            color: Colors.amber,
          ),
        ),
      ],
    );
  }
}

class _AddReviewForm extends StatelessWidget {
  final SpotRatingValues draft;
  final void Function(String, int) onChange;
  final VoidCallback? onSubmit;

  const _AddReviewForm({
    required this.draft,
    required this.onChange,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          _RatingRow(
            label: 'Czystość',
            value: draft.cleanliness,
            onChanged: (v) => onChange('cleanliness', v),
          ),
          _RatingRow(
            label: 'Ilość brań',
            value: draft.bites,
            onChanged: (v) => onChange('bites', v),
          ),
          _RatingRow(
            label: 'Kondycja ryb',
            value: draft.fishCondition,
            onChanged: (v) => onChange('fishCondition', v),
          ),
          _RatingRow(
            label: 'Dojazd',
            value: draft.access,
            onChanged: (v) => onChange('access', v),
          ),
          _RatingRow(
            label: 'Spokój',
            value: draft.quiet,
            onChanged: (v) => onChange('quiet', v),
          ),
          _RatingRow(
            label: 'Miejsca do łowienia',
            value: draft.fishingSpots,
            onChanged: (v) => onChange('fishingSpots', v),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size.fromHeight(42),
            ),
            child: const Text('Opublikuj opinię'),
          ),
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _RatingRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Row(
            children: List.generate(5, (index) {
              final filled = index < value;
              return IconButton(
                onPressed: () => onChanged(index + 1),
                iconSize: 16,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.star,
                  color: filled ? Colors.amber : Colors.white24,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _ReviewsList extends StatelessWidget {
  final List<SpotRatingReview> reviews;
  final void Function(SpotRatingReview, bool) onVote;
  final Future<void> Function(SpotRatingReview, String) onAddComment;

  const _ReviewsList({
    required this.reviews,
    required this.onVote,
    required this.onAddComment,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Opinie',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        for (final review in reviews.take(8))
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2B48).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFF3B82F6),
                      child: Text(
                        review.username.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        review.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          Icons.star,
                          size: 12,
                          color: index < review.values.average.round()
                              ? Colors.amber
                              : Colors.white24,
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: review.myVote == null
                          ? () => onVote(review, true)
                          : null,
                      icon: const Icon(Icons.thumb_up, size: 14),
                      label: Text('Pomocna (${review.helpful})'),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: review.myVote == null
                          ? () => onVote(review, false)
                          : null,
                      icon: const Icon(Icons.thumb_down, size: 14),
                      label: Text('Niepomocna (${review.notHelpful})'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _openComments(context, review),
                      icon: const Icon(Icons.chat_bubble_outline, size: 14),
                      label: Text('Komentarze (${review.comments.length})'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _openComments(BuildContext context, SpotRatingReview review) async {
    final ctrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1121),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final comments = review.comments;
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Komentarze do opinii',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: comments.isEmpty
                    ? const Center(
                        child: Text(
                          'Brak komentarzy',
                          style: TextStyle(color: Color(0xFF94A3B8)),
                        ),
                      )
                    : ListView.separated(
                        itemCount: comments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final c = comments[index];
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2B48),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  c.text,
                                  style: const TextStyle(
                                    color: Color(0xFFD1D5DB),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                minLines: 1,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Dodaj komentarz',
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                  filled: true,
                  fillColor: const Color(0xFF1F2B48),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final text = ctrl.text.trim();
                    if (text.length < 3) return;
                    await onAddComment(review, text);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Dodaj komentarz'),
                ),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
  }
}

class _RecentPhotosGrid extends StatelessWidget {
  final List<WaterCommunityItem> items;

  const _RecentPhotosGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    final shown = items.take(6).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Zdjęcia z miejscówki',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton(
              onPressed: items.length > 6
                  ? () => _openAllPhotos(context, items)
                  : null,
              child: const Text('Zobacz więcej'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.0,
          ),
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final item = shown[index];
            return InkWell(
              onTap: () => _openPhotoDetails(context, item),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  item.photoUrl,
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _openAllPhotos(
    BuildContext context,
    List<WaterCommunityItem> allItems,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1121),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          itemCount: allItems.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (_, index) {
            final item = allItems[index];
            return InkWell(
              onTap: () => _openPhotoDetails(ctx, item),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(item.photoUrl, fit: BoxFit.cover),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openPhotoDetails(BuildContext context, WaterCommunityItem item) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0B1121),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(item.photoUrl, fit: BoxFit.cover),
              ),
              const SizedBox(height: 10),
              Text(
                item.fish,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${item.username} • ${item.spotName}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
              if ((item.baitType ?? '').isNotEmpty || (item.baitColor ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Przynęta: ${item.baitType ?? '—'}${(item.baitColor ?? '').isEmpty ? '' : ' (${item.baitColor})'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FishCards extends StatelessWidget {
  final Map<String, WaterCommunityFishStat> stats;
  final List<WaterCommunityItem> items;

  const _FishCards({required this.stats, required this.items});

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<WaterCommunityItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.fish, () => []).add(item);
    }

    final entries = stats.entries.toList()
      ..sort((a, b) => b.value.samples.compareTo(a.value.samples));
    final top = entries.take(6).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aktywność gatunków',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: top.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final entry = top[index];
              final fish = entry.key;
              final stat = entry.value;
              final photos = grouped[fish] ?? const [];
              return _FishCard(
                fish: fish,
                stat: stat,
                photos: photos,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FishCard extends StatefulWidget {
  final String fish;
  final WaterCommunityFishStat stat;
  final List<WaterCommunityItem> photos;

  const _FishCard({
    required this.fish,
    required this.stat,
    required this.photos,
  });

  @override
  State<_FishCard> createState() => _FishCardState();
}

class _FishCardState extends State<_FishCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final topBaits = widget.stat.topBaits;
    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Text(
            widget.fish,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Top przynęta: ${widget.stat.topBait ?? '—'}',
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1121),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Top kolor',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                  ),
                ),
                Text(
                  widget.stat.topColor ?? '—',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: topBaits.isEmpty ? null : () => setState(() => _expanded = !_expanded),
            child: Row(
              children: [
                const Text(
                  'Top 5 przynęt',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${topBaits.length}',
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
          ),
          if (_expanded && topBaits.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final bait in topBaits)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bait.color == null || bait.color!.isEmpty
                            ? bait.bait
                            : '${bait.bait} (${bait.color})',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                    Text(
                      '${bait.votes} gł.',
                      style: const TextStyle(color: Color(0xFF34D399), fontSize: 10),
                    ),
                  ],
                ),
              ),
          ],
          const Text(
            'Zdjęcia',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.photos.length.clamp(0, 3),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final photo = widget.photos[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    photo.photoUrl,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                );
              },
            ),
          ),
          ],
        ),
      ),
    );
  }
}

class _TipsSection extends StatelessWidget {
  final List<SpotTip> tips;
  final bool showAdd;
  final VoidCallback onToggleAdd;
  final Future<void> Function(String) onSubmit;
  final Future<void> Function(SpotTip, bool) onVote;

  const _TipsSection({
    required this.tips,
    required this.showAdd,
    required this.onToggleAdd,
    required this.onSubmit,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Porady społeczności',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            ElevatedButton(
              onPressed: onToggleAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
              ),
              child: Text(showAdd ? 'Anuluj' : 'Dodaj poradę'),
            ),
          ],
        ),
        if (showAdd) ...[
          const SizedBox(height: 8),
          _AddTipForm(onSubmit: onSubmit),
        ],
        const SizedBox(height: 8),
        if (tips.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2B48),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Brak porad od społeczności.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),
          )
        else
          for (final tip in tips.take(10))
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1F2B48),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tip.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${tip.helpful} pomocnych',
                        style: const TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tip.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: tip.myVote == null ? () => onVote(tip, true) : null,
                        icon: const Icon(Icons.thumb_up, size: 14),
                        label: Text('Przydatna (${tip.helpful})'),
                      ),
                      TextButton.icon(
                        onPressed: tip.myVote == null ? () => onVote(tip, false) : null,
                        icon: const Icon(Icons.thumb_down, size: 14),
                        label: Text('Nieprzydatna (${tip.notHelpful})'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _AddTipForm extends StatefulWidget {
  final Future<void> Function(String) onSubmit;

  const _AddTipForm({required this.onSubmit});

  @override
  State<_AddTipForm> createState() => _AddTipFormState();
}

class _AddTipFormState extends State<_AddTipForm> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          TextField(
            controller: _ctrl,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Dodaj poradę dla innych',
              hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
              filled: true,
              fillColor: const Color(0xFF0B1121),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final text = _ctrl.text.trim();
                if (text.length < 3) return;
                await widget.onSubmit(text);
                if (!mounted) return;
                _ctrl.clear();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
              ),
              child: const Text('Opublikuj poradę'),
            ),
          ),
        ],
      ),
    );
  }
}
