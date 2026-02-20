import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/spot.dart';
import '../services/api_service.dart';
import '../services/app_shell_actions.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../utils/app_config.dart';
import '../utils/image_providers.dart';
import '../widgets/app_gradient_button.dart';
import '../widgets/app_gradient_card.dart';
import '../widgets/app_toast.dart';

class AddCatchPage extends StatefulWidget {
  final String? initialSpotId;
  final String? initialSpotName;

  const AddCatchPage({
    super.key,
    this.initialSpotId,
    this.initialSpotName,
  });

  @override
  State<AddCatchPage> createState() => _AddCatchPageState();
}

class _AddCatchPageState extends State<AddCatchPage> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();

  String _fish = _fishOptions.first;

  final _photoUrl = TextEditingController();
  String _photoSource = 'CAMERA';
  DateTime? _capturedAt;

  double _lengthCmValue = 0; // 0 = unset
  double _weightKgValue = 0; // 0 = unset
  final TextEditingController _lengthMetersController = TextEditingController();
  final TextEditingController _lengthCentimetersController =
      TextEditingController();
  final TextEditingController _weightKilogramsController =
      TextEditingController();
  final TextEditingController _weightGramsController = TextEditingController();

  String? _baitType;
  String? _baitDetail;
  String? _baitColor;
  String? _groundbait;

  bool _sharePublic = false;
  bool _saving = false;

  bool _didInit = false;
  bool _spotsLoading = false;
  List<FishingSpot> _spots = const [];
  FishingSpot? _spot;

  @override
  void dispose() {
    _photoUrl.dispose();
    _lengthMetersController.dispose();
    _lengthCentimetersController.dispose();
    _weightKilogramsController.dispose();
    _weightGramsController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;
    final state = AppStateScope.of(context);
    _applyRecommendations(state: state);
    _loadSpotsIfNeeded(state: state);
  }

  Future<void> _loadSpotsIfNeeded({required AppState state}) async {
    if (_spotsLoading) return;
    if (state.activeSession != null) return;
    setState(() => _spotsLoading = true);
    try {
      final items = await _api.getMySpots();
      if (!mounted) return;
      FishingSpot? preferred;
      final initialSpotId = widget.initialSpotId?.trim();
      final initialSpotName = widget.initialSpotName?.trim();
      if (initialSpotId != null && initialSpotId.isNotEmpty) {
        for (final item in items) {
          if (item.id == initialSpotId) {
            preferred = item;
            break;
          }
        }
      }
      if (preferred == null && initialSpotName != null && initialSpotName.isNotEmpty) {
        for (final item in items) {
          if (item.name.trim().toLowerCase() == initialSpotName.toLowerCase()) {
            preferred = item;
            break;
          }
        }
      }
      setState(() {
        _spots = items;
        _spot ??= preferred ?? (items.isEmpty ? null : items.first);
      });
    } finally {
      if (mounted) setState(() => _spotsLoading = false);
    }
  }

  void _applyRecommendations({required AppState state}) {
    final session = state.activeSession;
    final recommendedMethod = session == null
        ? _defaultMethodForFish(_fish)
        : _recommendedMethod(
            state: state,
            spotId: session.spot.id,
            fish: _fish,
          );
    final recommendedBait = _recommendedBaitType(
      state: state,
      spotId: session?.spot.id,
      fish: _fish,
      method: recommendedMethod,
    );
    if (_baitType == null && recommendedBait != null) {
      _baitType = _findBaitCodeForRecommendation(
        baitName: recommendedBait,
        preferredMethod: recommendedMethod,
      );
    }
  }

  void _setFish(String fish) {
    final state = AppStateScope.of(context);
    setState(() {
      _fish = fish;
      _baitType = null;
      _baitDetail = null;
      _baitColor = null;
      _groundbait = null;
      _applyRecommendations(state: state);
    });
  }

  InputDecoration _dropdownDecoration(String label) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
    );
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.03),
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  List<DropdownMenuItem<String>> _buildGroupedBaitItems() {
    final items = <DropdownMenuItem<String>>[];
    String? lastGroup;
    for (final bait in _baitDefinitions) {
      if (bait.group != lastGroup) {
        lastGroup = bait.group;
        items.add(
          DropdownMenuItem<String>(
            enabled: false,
            value: '__group_${bait.group}',
            child: Text(
              bait.group,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
      items.add(
        DropdownMenuItem<String>(
          value: bait.code,
          child: Text(bait.name),
        ),
      );
    }
    return items;
  }

  int _parsePart(TextEditingController controller, {required int max}) {
    final text = controller.text.trim();
    if (text.isEmpty) return 0;
    final parsed = int.tryParse(text);
    if (parsed == null) return 0;
    return parsed.clamp(0, max);
  }

  void _onLengthPartsChanged() {
    final meters = _parsePart(_lengthMetersController, max: 3);
    final centimeters = _parsePart(_lengthCentimetersController, max: 99);
    final cm = (meters * 100 + centimeters).clamp(0, 300).toDouble();
    setState(() => _lengthCmValue = cm);
  }

  void _onWeightPartsChanged() {
    final kilograms = _parsePart(_weightKilogramsController, max: 110);
    final grams = _parsePart(_weightGramsController, max: 999);
    final kg = (kilograms + grams / 1000).clamp(0, 110).toDouble();
    setState(() => _weightKgValue = kg);
  }

  String _resolvedMethod(AppState state) {
    final fromBait = _methodForBaitCode(_baitType);
    if (fromBait != null) return fromBait;
    final session = state.activeSession;
    if (session == null) return _defaultMethodForFish(_fish);
    return _recommendedMethod(
      state: state,
      spotId: session.spot.id,
      fish: _fish,
    );
  }

  void _takePhoto() {
    _photoUrl.text =
        'https://picsum.photos/seed/camera_${DateTime.now().millisecondsSinceEpoch}/900/1200';
    _photoSource = 'CAMERA';
    _capturedAt = DateTime.now();
    setState(() {});
  }

  void _pickGallery() {
    _photoUrl.text =
        'https://picsum.photos/seed/gallery_${DateTime.now().millisecondsSinceEpoch}/900/1200';
    _photoSource = 'GALLERY';
    _capturedAt = null;
    _sharePublic = false;
    setState(() {});
  }

  Future<void> _save() async {
    if (_saving) return;
    final state = AppStateScope.of(context);
    final session = state.activeSession;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;
    if (_photoUrl.text.trim().isEmpty) {
      showAppToast(
        context,
        icon: AppToastIcon.error,
        message: 'Zrób zdjęcie, żeby dodać zdobycz.',
      );
      return;
    }

    FishingSpot? resolvedSpot = session?.spot ?? _spot;
    if (resolvedSpot == null) {
      // We may not have every water in the database — allow private catches without selecting a spot.
      try {
        resolvedSpot = await _api.ensurePrivateSpot();
        if (!mounted) return;
        setState(() => _spot = resolvedSpot);
      } catch (_) {
        // Fallback (offline): keep it local with a synthetic private spot.
        resolvedSpot = const FishingSpot(
          id: 'private_spot',
          name: 'Prywatne wpisy',
          lat: 52.2297,
          lng: 21.0122,
          isPrivate: true,
        );
      }
    }

    setState(() => _saving = true);
    final xpBefore = state.xp;
    CaughtFish? created;
    try {
      final method = _resolvedMethod(state);
      final baitTypeOptions = _baitDefinitions.map((b) => b.code).toSet();
      final safeBaitType = baitTypeOptions.contains(_baitType) ? _baitType : null;
      final baitDef = _baitByCode(safeBaitType);
      final isSpinningBait = baitDef?.method == 'Spinning';
      final baitDetailOptions = _uniqueOptions(baitDef?.variants ?? const []);
      final safeBaitDetail = baitDetailOptions.contains(_baitDetail)
          ? _baitDetail
          : null;
      final safeBaitColor = isSpinningBait &&
              _spinningLureColorOptions.contains(_baitColor)
          ? _baitColor
          : null;
      final safeGroundbait = !isSpinningBait &&
              _groundbaitOptions.contains(_groundbait)
          ? _groundbait
          : null;
      final baitDetailsCombined = _composeBaitDetails(
        detail: safeBaitDetail,
        color: safeBaitColor,
        groundbait: safeGroundbait,
      );
      created = await state.addCatch(
        method: method,
        fish: _fish,
        photoUrl: _photoUrl.text.trim(),
        photoSource: _photoSource,
        sharePublic:
            _sharePublic &&
            _photoSource == 'CAMERA' &&
            !(resolvedSpot.isPrivate),
        spot: resolvedSpot,
        capturedAt: _capturedAt,
        lengthCm: _lengthCmValue <= 0
            ? null
            : _lengthCmValue.round().clamp(1, 300),
        weightKg: _weightKgValue <= 0
            ? null
            : double.parse(_weightKgValue.toStringAsFixed(1)).clamp(0.1, 110),
        baitType: baitDef?.name,
        baitColor: baitDetailsCombined,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }

    if (!mounted) return;
    if (created == null) {
      final ctx = context;
      if (!ctx.mounted) return;
      await showCatchOutcomePreviewOverlay(ctx, CatchPreviewType.failed);
      return;
    }

    final openHome = AppShellActions.openHome;
    final notifications = <CatchPreviewType>[
      if (created.isNewSpecies) CatchPreviewType.newSpecies,
      if (created.isNewRecord) CatchPreviewType.newRecord,
      CatchPreviewType.saved,
    ];

    if (!mounted) return;
    final fallbackOverlayContext = Navigator.of(
      context,
      rootNavigator: true,
    ).context;
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      openHome?.call();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final overlayContext =
          AppShellActions.overlayContext ??
          fallbackOverlayContext;
      if (!overlayContext.mounted) return;
      final xpAfter = state.xp;
      for (final notification in notifications) {
        await showCatchOutcomePreviewOverlay(
          overlayContext,
          notification,
          catchEntry: created,
          xpBefore: xpBefore,
          xpAfter: xpAfter,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final session = state.activeSession;

    final previewUrl = _photoUrl.text.trim();
    final dex = state.fishDexStats[_fish];
    final baitTypeOptions = _baitDefinitions.map((b) => b.code).toSet();
    final selectedBaitType = baitTypeOptions.contains(_baitType)
        ? _baitType
        : null;
    final selectedBait = _baitByCode(selectedBaitType);
    final isSpinningBait = selectedBait?.method == 'Spinning';
    final baitDetailOptions = _uniqueOptions(selectedBait?.variants ?? const []);
    final selectedBaitDetail = baitDetailOptions.contains(_baitDetail)
        ? _baitDetail
        : null;
    final spinningColorOptions = _uniqueOptions(_spinningLureColorOptions);
    final selectedBaitColor = isSpinningBait &&
            spinningColorOptions.contains(_baitColor)
        ? _baitColor
        : null;
    final groundbaitOptions = _uniqueOptions(_groundbaitOptions);
    final selectedGroundbait = !isSpinningBait &&
            groundbaitOptions.contains(_groundbait)
        ? _groundbait
        : null;

    final resolvedSpot = session?.spot ?? _spot;
    final canTogglePublic =
        _photoSource == 'CAMERA' &&
        resolvedSpot != null &&
        !(resolvedSpot.isPrivate);
    final today = _dayKey(DateTime.now());
    final hasCaughtSpeciesToday = state.catches.any(
      (c) => _dayKey(c.createdAt) == today && c.fish == _fish,
    );
    final usedBonusSpecies = state.catches
        .where((c) => _dayKey(c.createdAt) == today && c.countedForStats)
        .map((c) => c.fish)
        .toSet()
        .length;
    final bonusEligible =
        !hasCaughtSpeciesToday && usedBonusSpecies < AppConfig.maxSpeciesCountedPerDay;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1A2D),
      appBar: AppBar(
        title: const Text('Dodaj zdobycz'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Zapisz'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppGradientCard(
            backgroundColor: const Color(0xFF131F34),
            borderColor: AppColors.primary.withValues(alpha: 0.22),
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    [
                          Text(
                            'Zdjęcie',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: previewUrl.isEmpty
                                ? Container(
                                    key: const ValueKey('empty'),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface2,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.photo_camera,
                                          color: AppColors.primary,
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Aby dodać do społeczności, zrób zdjęcie teraz w aplikacji.',
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : ClipRRect(
                                    key: const ValueKey('preview'),
                                    borderRadius: BorderRadius.circular(14),
                                    child: AspectRatio(
                                      aspectRatio: 4 / 5,
                                      child: Image(
                                        image: appImageProvider(previewUrl),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          color: AppColors.surface2,
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'Nie udało się załadować zdjęcia',
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final narrow = constraints.maxWidth < 340;
                              final buttons = [
                                AppGradientButton(
                                  onPressed: _saving ? null : _takePhoto,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.photo_camera, size: 18),
                                      SizedBox(width: 10),
                                      Text('Zrób zdjęcie'),
                                    ],
                                  ),
                                ),
                                AppGradientButton(
                                  onPressed: _saving ? null : _pickGallery,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.photo_library_outlined, size: 18),
                                      SizedBox(width: 10),
                                      Text('Galeria (profil)'),
                                    ],
                                  ),
                                ),
                              ];
                              if (narrow) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    buttons[0],
                                    const SizedBox(height: 10),
                                    buttons[1],
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: buttons[0]),
                                  const SizedBox(width: 10),
                                  Expanded(child: buttons[1]),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 16),
                          if (_saving) ...[
                            const LinearProgressIndicator(minHeight: 2),
                            const SizedBox(height: 14),
                          ],
                          if (session == null) ...[
                            Text(
                              'Miejscówka',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            if (_spotsLoading)
                              const LinearProgressIndicator(minHeight: 2)
                            else if (_spots.isEmpty)
                              const Text(
                                'Brak miejscówek. Dodaj miejscówkę na Mapie (+).',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              )
                            else
                              DropdownButtonFormField<FishingSpot>(
                                key: ValueKey(_spot?.id ?? 'spot'),
                                initialValue: _spot,
                                isExpanded: true,
                                borderRadius: BorderRadius.circular(18),
                                dropdownColor: AppColors.surface2,
                                iconEnabledColor: Colors.white70,
                                items: _spots
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.name),
                                      ),
                                    )
                                    .toList(growable: false),
                                onChanged: (v) => setState(() => _spot = v),
                                decoration: _dropdownDecoration(
                                  'Wybierz miejscówkę',
                                ),
                              ),
                            const SizedBox(height: 16),
                          ],

                          Row(
                            children: [
                              Text(
                                'Gatunek',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey('fish_$_fish'),
                            initialValue: _fish,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(18),
                            dropdownColor: AppColors.surface2,
                            iconEnabledColor: Colors.white70,
                            items: _fishOptions
                                .map(
                                  (f) => DropdownMenuItem(
                                    value: f,
                                    child: Text(f),
                                  ),
                                )
                                .toList(growable: false),
                            decoration: _dropdownDecoration('Wybierz rybę'),
                            onChanged: (v) => v == null ? null : _setFish(v),
                          ),
                          const SizedBox(height: 12),

                          Text(
                            'Przynęta i zanęta',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A2740),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Na co złapana',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  key: ValueKey(
                                    'bait_type_${_baitType ?? 'null'}',
                                  ),
                                  initialValue: selectedBaitType,
                                  isExpanded: true,
                                  borderRadius: BorderRadius.circular(18),
                                  dropdownColor: AppColors.surface2,
                                  iconEnabledColor: Colors.white70,
                                  items: _buildGroupedBaitItems(),
                                  decoration: _dropdownDecoration(
                                    _baitPrimaryLabel(),
                                  ),
                                  onChanged: (v) => setState(() {
                                    _baitType = v;
                                    _baitDetail = null;
                                    if (_methodForBaitCode(v) == 'Spinning') {
                                      _groundbait = null;
                                    } else {
                                      _baitColor = null;
                                    }
                                  }),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  key: ValueKey(
                                    'bait_detail_${_baitType ?? 'null'}_${_baitDetail ?? 'null'}',
                                  ),
                                  initialValue: selectedBaitDetail,
                                  isExpanded: true,
                                  borderRadius: BorderRadius.circular(18),
                                  dropdownColor: AppColors.surface2,
                                  iconEnabledColor: Colors.white70,
                                  items: baitDetailOptions
                                      .map(
                                        (item) => DropdownMenuItem(
                                          value: item,
                                          child: Text(item),
                                        ),
                                      )
                                      .toList(growable: false),
                                  decoration: _dropdownDecoration(
                                    _baitSecondaryLabel(),
                                  ),
                                  onChanged: (v) =>
                                      setState(() => _baitDetail = v),
                                ),
                                const SizedBox(height: 8),
                                if (isSpinningBait)
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(
                                      'bait_color_${_baitType ?? 'null'}_${_baitColor ?? 'null'}',
                                    ),
                                    initialValue: selectedBaitColor,
                                    isExpanded: true,
                                    borderRadius: BorderRadius.circular(18),
                                    dropdownColor: AppColors.surface2,
                                    iconEnabledColor: Colors.white70,
                                    items: spinningColorOptions
                                        .map(
                                          (item) => DropdownMenuItem(
                                            value: item,
                                            child: Text(item),
                                          ),
                                        )
                                        .toList(growable: false),
                                    decoration: _dropdownDecoration(
                                      'Kolor przynęty (opcjonalnie)',
                                    ),
                                    onChanged: (v) =>
                                        setState(() => _baitColor = v),
                                  )
                                else
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(
                                      'groundbait_${_groundbait ?? 'null'}',
                                    ),
                                    initialValue: selectedGroundbait,
                                    isExpanded: true,
                                    borderRadius: BorderRadius.circular(18),
                                    dropdownColor: AppColors.surface2,
                                    iconEnabledColor: Colors.white70,
                                    items: groundbaitOptions
                                        .map(
                                          (item) => DropdownMenuItem(
                                            value: item,
                                            child: Text(item),
                                          ),
                                        )
                                        .toList(growable: false),
                                    decoration: _dropdownDecoration(
                                      'Zanęta (opcjonalnie)',
                                    ),
                                    onChanged: (v) =>
                                        setState(() => _groundbait = v),
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),
                          Text(
                            'Wymiary (opcjonalnie)',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          _SplitMetricCard(
                            title: 'Długość',
                            subtitle: dex?.bestLengthCm == null
                                ? null
                                : 'Rekord: ${dex!.bestLengthCm} cm',
                            firstController: _lengthMetersController,
                            secondController: _lengthCentimetersController,
                            firstLabel: 'Metry',
                            secondLabel: 'Centymetry',
                            firstSuffix: 'm',
                            secondSuffix: 'cm',
                            firstHint: '0',
                            secondHint: '45',
                            onChanged: _onLengthPartsChanged,
                            trailingHint: _lengthCmValue <= 0
                                ? '—'
                                : '${_lengthCmValue.round()} cm',
                          ),
                          const SizedBox(height: 10),
                          _SplitMetricCard(
                            title: 'Waga',
                            subtitle: dex?.bestWeightKg == null
                                ? null
                                : 'Rekord: ${dex!.bestWeightKg!.toStringAsFixed(2)} kg',
                            firstController: _weightKilogramsController,
                            secondController: _weightGramsController,
                            firstLabel: 'Kilogramy',
                            secondLabel: 'Gramy',
                            firstSuffix: 'kg',
                            secondSuffix: 'g',
                            firstHint: '0',
                            secondHint: '850',
                            onChanged: _onWeightPartsChanged,
                            trailingHint: _weightKgValue <= 0
                                ? '—'
                                : '${_weightKgValue.toStringAsFixed(2)} kg',
                          ),

                          const SizedBox(height: 12),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _sharePublic,
                            onChanged: !canTogglePublic
                                ? null
                                : (v) => setState(() => _sharePublic = v),
                            title: const Text('Udostępnij'),
                            subtitle: const Text(
                              'Włączone: trafia do społeczności. Wyłączone: tylko profil (znajomi).',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          _MiniTaskRow(
                            title: 'Udostępnij zdjęcie w społeczności',
                            xp: AppConfig.xpShareCatch,
                            done: state.todayPublicPosts > 0,
                            details:
                                'Działa tylko dla zdjęcia zrobionego w aplikacji i z wybraną miejscówką. '
                                'Po zapisie wpis trafi do feedu i społeczności tej miejscówki.',
                          ),
                          if (!canTogglePublic && _photoSource == 'GALLERY')
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'Zdjęcia z galerii nie trafiają do społeczności.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          if (!canTogglePublic &&
                              _photoSource == 'CAMERA' &&
                              session == null &&
                              _spot == null)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'Aby udostępnić, wybierz miejscówkę.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),

                          const SizedBox(height: 10),
                          _MiniTaskRow(
                            title: 'Na co wzięło (1. okaz dnia)',
                            xp: AppConfig.xpCatchBonusWithBait,
                            done: !bonusEligible,
                            details:
                                'Uzupełnij pola "Na co złapana" dla pierwszego okazu gatunku danego dnia. '
                                'Po zapisie zadanie odhaczy się automatycznie.',
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: AppGradientButton(
                              onPressed: _saving ? null : _save,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check, size: 18),
                                  SizedBox(width: 10),
                                  Text('Zapisz zdobycz'),
                                ],
                              ),
                            ),
                          ),
                        ]
                        .animate(interval: 55.ms)
                        .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
                        .slideY(
                          begin: 0.03,
                          end: 0,
                          curve: Curves.easeOutCubic,
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _fishOptions = <String>[
  'Okoń',
  'Szczupak',
  'Sandacz',
  'Karp',
  'Płoć',
  'Leszcz',
  'Boleń',
  'Kleń',
];

class _BaitDefinition {
  final String code;
  final String name;
  final String group;
  final String method;
  final List<String> variants;

  const _BaitDefinition({
    required this.code,
    required this.name,
    required this.group,
    required this.method,
    required this.variants,
  });
}

const _baitDefinitions = <_BaitDefinition>[
  _BaitDefinition(
    code: 'spin_wobler',
    name: 'Wobler',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: [
      'Minnow',
      'Crankbait',
      'Jerkbait',
      'Twitchbait',
      'Lipless',
      'Popper',
      'Walker / Stickbait',
      'Prop bait',
      'Swimbait',
    ],
  ),
  _BaitDefinition(
    code: 'spin_guma',
    name: 'Guma',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: [
      'Ripper',
      'Twister',
      'Shad / Kopyto',
      'Jaskółka',
      'Slug',
      'Creature bait',
      'Tube',
    ],
  ),
  _BaitDefinition(
    code: 'spin_blystka',
    name: 'Błystka',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['Obrotowa', 'Wahadłowa', 'Inline'],
  ),
  _BaitDefinition(
    code: 'spin_spinnerbait',
    name: 'Spinnerbait',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['Willow', 'Colorado', 'Indiana'],
  ),
  _BaitDefinition(
    code: 'spin_chatterbait',
    name: 'Chatterbait',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['Standard', 'Mini', 'Weedless'],
  ),
  _BaitDefinition(
    code: 'spin_cykada',
    name: 'Cykada',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['7 g', '14 g', '21 g'],
  ),
  _BaitDefinition(
    code: 'spin_pilker',
    name: 'Pilker',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['10 g', '20 g', '40 g'],
  ),
  _BaitDefinition(
    code: 'spin_jig_kogut',
    name: 'Jig / kogut',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['Jig główka', 'Kogut', 'Cheburashka'],
  ),
  _BaitDefinition(
    code: 'spin_streamer',
    name: 'Streamer',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['Mały', 'Średni', 'Duży'],
  ),
  _BaitDefinition(
    code: 'spin_mandula',
    name: 'Mandula',
    group: 'Spinningowe',
    method: 'Spinning',
    variants: ['2 segmenty', '3 segmenty', 'Pływająca'],
  ),
  _BaitDefinition(
    code: 'splawik_ochotka',
    name: 'Ochotka',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Mała żywa', 'Duża żywa', 'Pęczek'],
  ),
  _BaitDefinition(
    code: 'splawik_biale_robaki',
    name: 'Białe robaki',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['1 szt.', '2-3 szt.', 'Pęczek'],
  ),
  _BaitDefinition(
    code: 'splawik_pinki',
    name: 'Pinki',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Pojedyncza', 'Podwójna', 'Mix kolorów'],
  ),
  _BaitDefinition(
    code: 'splawik_dzdzownica',
    name: 'Dżdżownica',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Mała żywa', 'Średnia żywa', 'Duża żywa'],
  ),
  _BaitDefinition(
    code: 'splawik_rosowka',
    name: 'Rosówka',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Mała żywa', 'Średnia żywa', 'Duża żywa'],
  ),
  _BaitDefinition(
    code: 'splawik_kaster',
    name: 'Kaster',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Jasny', 'Ciemny', 'Mix'],
  ),
  _BaitDefinition(
    code: 'splawik_kukurydza',
    name: 'Kukurydza',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['1 ziarnko', '2 ziarnka', 'Pływająca'],
  ),
  _BaitDefinition(
    code: 'splawik_groch',
    name: 'Groch',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Pojedynczy', 'Podwójny', 'Gotowany'],
  ),
  _BaitDefinition(
    code: 'splawik_peczak',
    name: 'Pęczak',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Miękki', 'Twardszy', 'Aromatyzowany'],
  ),
  _BaitDefinition(
    code: 'splawik_pszenica',
    name: 'Pszenica',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['1 ziarnko', '2 ziarnka', 'Kiełkowana'],
  ),
  _BaitDefinition(
    code: 'splawik_konopie',
    name: 'Konopie',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Gotowane', 'Prażone', 'Mix'],
  ),
  _BaitDefinition(
    code: 'splawik_chleb',
    name: 'Chleb',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Skórka', 'Miękisz', 'Tostowy'],
  ),
  _BaitDefinition(
    code: 'splawik_ciasto',
    name: 'Ciasto',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Naturalne', 'Wanilia', 'Miodowe'],
  ),
  _BaitDefinition(
    code: 'splawik_ser',
    name: 'Ser',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['Twardy', 'Topiony', 'Aromatyzowany'],
  ),
  _BaitDefinition(
    code: 'splawik_pellet_miekki',
    name: 'Pellet miękki',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['2 mm', '4 mm', '6 mm'],
  ),
  _BaitDefinition(
    code: 'splawik_mini_dumbells',
    name: 'Mini dumbells',
    group: 'Spławikowe',
    method: 'Spławik',
    variants: ['6 mm', '8 mm', '10 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_rosowka',
    name: 'Rosówka',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała żywa', 'Średnia żywa', 'Duża żywa'],
  ),
  _BaitDefinition(
    code: 'grunt_dendrobena',
    name: 'Dendrobena',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała żywa', 'Średnia żywa', 'Duża żywa'],
  ),
  _BaitDefinition(
    code: 'grunt_kukurydza',
    name: 'Kukurydza',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['1 ziarnko', '2 ziarnka', 'Pływająca'],
  ),
  _BaitDefinition(
    code: 'grunt_kukurydza_plywajaca',
    name: 'Kukurydza pływająca',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała', 'Średnia', 'Duża'],
  ),
  _BaitDefinition(
    code: 'grunt_groch',
    name: 'Groch',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Pojedynczy', 'Podwójny', 'Gotowany'],
  ),
  _BaitDefinition(
    code: 'grunt_ciecierzyca',
    name: 'Ciecierzyca',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Pojedyncza', 'Podwójna', 'Gotowana'],
  ),
  _BaitDefinition(
    code: 'grunt_peczak',
    name: 'Pęczak',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Miękki', 'Twardszy', 'Aromatyzowany'],
  ),
  _BaitDefinition(
    code: 'grunt_pszenica',
    name: 'Pszenica',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['1 ziarnko', '2 ziarnka', 'Kiełkowana'],
  ),
  _BaitDefinition(
    code: 'grunt_konopie',
    name: 'Konopie',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Gotowane', 'Prażone', 'Mix'],
  ),
  _BaitDefinition(
    code: 'grunt_orzech_tygrysi',
    name: 'Orzech tygrysi',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Połówka', 'Cały', 'Pływający'],
  ),
  _BaitDefinition(
    code: 'grunt_pellet',
    name: 'Pellet',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['6 mm', '10 mm', '14 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_pellet_haczykowy',
    name: 'Pellet haczykowy',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['8 mm', '10 mm', '12 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_kulka_proteinowa',
    name: 'Kulka proteinowa',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['12 mm', '16 mm', '20 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_boilie_tonace',
    name: 'Boilie tonące',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['12 mm', '16 mm', '20 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_pop_up',
    name: 'Pop-up',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['10 mm', '12 mm', '15 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_wafters',
    name: 'Wafters',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['8 mm', '10 mm', '12 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_dumbells',
    name: 'Dumbells',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['6 mm', '8 mm', '10 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_mini_boilie',
    name: 'Mini boilie',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['6 mm', '8 mm', '10 mm'],
  ),
  _BaitDefinition(
    code: 'grunt_ciasto',
    name: 'Ciasto',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Naturalne', 'Wanilia', 'Miodowe'],
  ),
  _BaitDefinition(
    code: 'grunt_chleb',
    name: 'Chleb',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Skórka', 'Miękisz', 'Tostowy'],
  ),
  _BaitDefinition(
    code: 'grunt_robak',
    name: 'Robak',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mały żywy', 'Średni żywy', 'Duży żywy'],
  ),
  _BaitDefinition(
    code: 'grunt_biale_robaki',
    name: 'Białe robaki',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['1 szt.', '2-3 szt.', 'Pęczek'],
  ),
  _BaitDefinition(
    code: 'grunt_ochotka',
    name: 'Ochotka',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała żywa', 'Duża żywa', 'Pęczek'],
  ),
  _BaitDefinition(
    code: 'grunt_pinki',
    name: 'Pinki',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Pojedyncza', 'Podwójna', 'Mix kolorów'],
  ),
  _BaitDefinition(
    code: 'grunt_watrobka',
    name: 'Wątróbka',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Kostka mała', 'Kostka średnia', 'Pasek'],
  ),
  _BaitDefinition(
    code: 'grunt_ser',
    name: 'Ser',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Twardy', 'Topiony', 'Aromatyzowany'],
  ),
  _BaitDefinition(
    code: 'grunt_krewetka',
    name: 'Krewetka',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała', 'Średnia', 'Duża'],
  ),
  _BaitDefinition(
    code: 'grunt_zywiec',
    name: 'Żywiec',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mały żywy', 'Średni żywy', 'Duży żywy'],
  ),
  _BaitDefinition(
    code: 'grunt_martwa_rybka',
    name: 'Martwa rybka',
    group: 'Gruntowe',
    method: 'Grunt',
    variants: ['Mała', 'Średnia', 'Duża'],
  ),
];

const _groundbaitOptions = <String>[
  'Brak zanęty',
  'Naturalna',
  'Rybna',
  'Krwista',
  'Ochotka',
  'Krill',
  'Scopex',
  'Wanilia',
  'Karmel',
  'Miód',
  'Biszkopt',
  'Piernik',
  'Kokos',
  'Truskawka',
  'Ananas',
  'Śliwka',
  'Banana',
  'Ananas-Maślanka',
  'Czosnek',
  'Konopia',
  'Orzech',
  'Orzech tygrysi',
  'Aminokwasowa',
  'Halibut',
  'Ryba',
  'Squid',
  'Krab',
  'Rak',
  'Ser',
  'Pikantna rybna',
  'Słodka',
  'Pikantna',
  'Ciemna rzeczna',
  'Jasna jeziorowa',
];

const _spinningLureColorOptions = <String>[
  'Biały',
  'Czarny',
  'Szary',
  'Srebrny',
  'Złoty',
  'Żółty',
  'Pomarańczowy',
  'Czerwony',
  'Różowy',
  'Zielony',
  'Niebieski',
  'Fioletowy',
  'Brązowy',
  'Naturalny',
  'Perła',
  'Chartreuse',
  'Motoroil',
  'Przezroczysty',
  'UV',
  'Fluo',
  'Firetiger',
  'Płoć',
  'Ukleja',
  'Bluegill',
];

enum CatchPreviewType { newSpecies, newRecord, saved, failed }

Future<void> showCatchOutcomePreviewOverlay(
  BuildContext context,
  CatchPreviewType type,
  {CaughtFish? catchEntry, int? xpBefore, int? xpAfter}
) async {
  final before = xpBefore ?? 980;
  final after = xpAfter ?? 1100;
  final gained = (after - before).clamp(0, 1 << 30);
  final fishName = catchEntry?.fish ?? 'Okoń';
  final publishInfo = switch (catchEntry?.publishStatus) {
    'PUBLISHED' => 'Udostępniono w społeczności miejscówki.',
    'PENDING' => 'Wpis oczekuje na sprawdzenie.',
    'PRIVATE' => 'Zapisano prywatnie.',
    _ => 'Połów zapisany.',
  };

  switch (type) {
    case CatchPreviewType.newSpecies:
      await showCenterOverlay(
        context,
        title: 'Nowy gatunek: $fishName',
        message: 'FishDex odblokowany',
        asset: 'Ryba.png',
        badgeSize: 0,
        badgeWidget: const SizedBox.shrink(),
        maxWidth: 360,
        titleFontSize: 16,
        duration: const Duration(seconds: 3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _UnlockFishDexIcon(),
            const SizedBox(height: 6),
            _UnlockSpeciesNameReveal(name: fishName),
            const SizedBox(height: 8),
            _XpGainBreakdown(
              xpBefore: before,
              xpAfter: after,
              gains: gained > 0
                  ? [_XpGain('Nowy gatunek w FishDex', gained)]
                  : const [],
            ),
          ],
        ),
      );
      return;
    case CatchPreviewType.newRecord:
      await showCenterOverlay(
        context,
        title: 'NOWY REKORD!',
        message: 'Szczupak',
        asset: 'Puchar.png',
        badgeSize: 0,
        badgeWidget: const SizedBox.shrink(),
        centerTitle: true,
        titleTrailing: const _PulsingAsset(asset: 'Puchar.png', size: 52),
        maxWidth: 340,
        titleFontSize: 23,
        showCloseButton: false,
        duration: const Duration(seconds: 3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RecordCompare(
              previousBestLengthCm: catchEntry?.previousBestLengthCm,
              previousBestWeightKg: catchEntry?.previousBestWeightKg,
              currentLengthCm: catchEntry?.lengthCm,
              currentWeightKg: catchEntry?.weightKg,
            ),
          ],
        ),
      );
      return;
    case CatchPreviewType.saved:
      await showCenterOverlay(
        context,
        title: 'Dodano rybę do kolekcji',
        message: publishInfo,
        asset: 'Udane.png',
        badgeSize: 96,
        badgeAlignment: Alignment.topCenter,
        badgeTranslate: const Offset(0, -50),
        maxWidth: 340,
        duration: const Duration(seconds: 3),
        content: _XpGainBreakdown(
          xpBefore: before,
          xpAfter: after,
          gains: gained > 0 ? [_XpGain('Za ten połów', gained)] : const [],
        ),
      );
      return;
    case CatchPreviewType.failed:
      await showCenterOverlay(
        context,
        title: 'Dodanie nieudane',
        message: 'Spróbuj ponownie.',
        asset: 'Nieudane.png',
        badgeSize: 120,
        duration: const Duration(seconds: 3),
      );
      return;
  }
}

String _defaultMethodForFish(String fish) {
  switch (fish) {
    case 'Szczupak':
    case 'Okoń':
    case 'Sandacz':
    case 'Boleń':
    case 'Kleń':
      return 'Spinning';
    case 'Karp':
      return 'Grunt';
    case 'Płoć':
    case 'Leszcz':
    default:
      return 'Spławik';
  }
}

List<String> _uniqueOptions(List<String> options) {
  final ordered = <String>{};
  for (final option in options) {
    ordered.add(option);
  }
  return ordered.toList(growable: false);
}

class _SplitMetricCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final TextEditingController firstController;
  final TextEditingController secondController;
  final String firstLabel;
  final String secondLabel;
  final String firstSuffix;
  final String secondSuffix;
  final String firstHint;
  final String secondHint;
  final VoidCallback onChanged;
  final String trailingHint;

  const _SplitMetricCard({
    required this.title,
    required this.subtitle,
    required this.firstController,
    required this.secondController,
    required this.firstLabel,
    required this.secondLabel,
    required this.firstSuffix,
    required this.secondSuffix,
    required this.firstHint,
    required this.secondHint,
    required this.onChanged,
    required this.trailingHint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2740),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subtitle!,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: firstController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: firstLabel,
                    suffixText: firstSuffix,
                    hintText: firstHint,
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: secondController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: secondLabel,
                    suffixText: secondSuffix,
                    hintText: secondHint,
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Zapis: $trailingHint',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnlockFishDexIcon extends StatefulWidget {
  const _UnlockFishDexIcon();

  @override
  State<_UnlockFishDexIcon> createState() => _UnlockFishDexIconState();
}

class _UnlockFishDexIconState extends State<_UnlockFishDexIcon>
    with SingleTickerProviderStateMixin {
  static const double _swapAt = 0.72;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final unlocked = t >= _swapAt;

        if (!unlocked) {
          final ramp = (t / _swapAt).clamp(0.0, 1.0);
          final amp = 3 + 20 * ramp; // vibration gets stronger
          final dx = math.sin(t * math.pi * 2 * 10) * amp;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: Image.asset('nieodblokowana.png', width: 190, height: 190),
          );
        }

        final u = ((t - _swapAt) / (1 - _swapAt)).clamp(0.0, 1.0);
        final impact = Curves.elasticOut.transform(u);
        final scale = 0.82 + 0.22 * impact;
        final dy = (1 - Curves.easeOutCubic.transform(u)) * 8;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: Image.asset('odblokowana.png', width: 190, height: 190),
          ),
        );
      },
    );
  }
}

class _UnlockSpeciesNameReveal extends StatefulWidget {
  final String name;
  const _UnlockSpeciesNameReveal({required this.name});

  @override
  State<_UnlockSpeciesNameReveal> createState() => _UnlockSpeciesNameRevealState();
}

class _UnlockSpeciesNameRevealState extends State<_UnlockSpeciesNameReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _scramble(double t) {
    const source = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final reveal = (widget.name.length * t).floor();
    final seed = (t * 1000).floor();
    final chars = <String>[];
    for (var i = 0; i < widget.name.length; i++) {
      if (i < reveal) {
        chars.add(widget.name[i]);
      } else if (widget.name[i] == ' ') {
        chars.add(' ');
      } else {
        chars.add(source[(seed + i * 13) % source.length]);
      }
    }
    return chars.join();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOut.transform(_c.value);
        return Text(
          _scramble(t),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        );
      },
    );
  }
}

class _FloatingFishEmoji extends StatefulWidget {
  const _FloatingFishEmoji();

  @override
  State<_FloatingFishEmoji> createState() => _FloatingFishEmojiState();
}

class _FloatingFishEmojiState extends State<_FloatingFishEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final dy = -3 + (Curves.easeInOut.transform(_c.value) * 6);
        return Transform.translate(
          offset: Offset(0, dy),
          child: child,
        );
      },
      child: const Icon(
        Icons.set_meal,
        size: 18,
        color: Color(0xFF4ADE80),
      ),
    );
  }
}

class _PulsingAsset extends StatefulWidget {
  final String asset;
  final double size;
  const _PulsingAsset({required this.asset, required this.size});

  @override
  State<_PulsingAsset> createState() => _PulsingAssetState();
}

class _PulsingAssetState extends State<_PulsingAsset>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        final scale = 0.94 + 0.10 * t;
        return Transform.scale(scale: scale, child: child);
      },
      child: Image.asset(
        widget.asset,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _RecordCompare extends StatefulWidget {
  final int? previousBestLengthCm;
  final double? previousBestWeightKg;
  final int? currentLengthCm;
  final double? currentWeightKg;

  const _RecordCompare({
    required this.previousBestLengthCm,
    required this.previousBestWeightKg,
    required this.currentLengthCm,
    required this.currentWeightKg,
  });

  @override
  State<_RecordCompare> createState() => _RecordCompareState();
}

class _RecordCompareState extends State<_RecordCompare>
    with SingleTickerProviderStateMixin {
  bool _showNew = false;

  bool get _lengthImproved {
    final current = widget.currentLengthCm;
    final previous = widget.previousBestLengthCm;
    if (current == null) return false;
    if (previous == null) return true;
    return current > previous;
  }

  bool get _weightImproved {
    final current = widget.currentWeightKg;
    final previous = widget.previousBestWeightKg;
    if (current == null) return false;
    if (previous == null) return true;
    return current > previous;
  }

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      setState(() => _showNew = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    String fmtLen(int? cm) => cm == null ? '—' : '$cm cm';
    String fmtW(double? kg) => kg == null ? '—' : '${kg.toStringAsFixed(1)} kg';

    String deltaLen() {
      if (!_lengthImproved) return '';
      if (widget.previousBestLengthCm == null ||
          widget.currentLengthCm == null) {
        return '';
      }
      final d = widget.currentLengthCm! - widget.previousBestLengthCm!;
      if (d <= 0) return '';
      return '+$d cm';
    }

    String deltaW() {
      if (!_weightImproved) return '';
      if (widget.previousBestWeightKg == null ||
          widget.currentWeightKg == null) {
        return '';
      }
      final d = widget.currentWeightKg! - widget.previousBestWeightKg!;
      if (d <= 0.05) return '';
      return '+${d.toStringAsFixed(1)} kg';
    }

    return Row(
      children: [
        Expanded(
          child: _RecordStatCard(
            label: 'Wielkość',
            oldValue: fmtLen(widget.previousBestLengthCm),
            newValue: fmtLen(widget.currentLengthCm),
            delta: deltaLen(),
            showNew: _showNew && _lengthImproved,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RecordStatCard(
            label: 'Waga',
            oldValue: fmtW(widget.previousBestWeightKg),
            newValue: fmtW(widget.currentWeightKg),
            delta: deltaW(),
            showNew: _showNew && _weightImproved,
          ),
        ),
      ],
    );
  }
}

class _RecordStatCard extends StatelessWidget {
  final String label;
  final String oldValue;
  final String newValue;
  final String delta;
  final bool showNew;

  const _RecordStatCard({
    required this.label,
    required this.oldValue,
    required this.newValue,
    required this.delta,
    required this.showNew,
  });

  @override
  Widget build(BuildContext context) {
    final child = showNew
        ? Column(
            key: const ValueKey('new'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                newValue,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF22C55E),
                  fontSize: 13,
                ),
              ),
              if (delta.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  delta,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF22C55E),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          )
        : Column(
            key: const ValueKey('old'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                oldValue,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFEF4444),
                  fontSize: 12,
                ),
              ),
            ],
          );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _XpGainBreakdown extends StatefulWidget {
  final int xpBefore;
  final int xpAfter;
  final List<_XpGain> gains;
  const _XpGainBreakdown({
    required this.xpBefore,
    required this.xpAfter,
    required this.gains,
  });

  @override
  State<_XpGainBreakdown> createState() => _XpGainBreakdownState();
}

class _XpGainBreakdownState extends State<_XpGainBreakdown> {
  static const Color _xpBarBlue = Color(0xFF3B82F6);
  int _visible = 0;
  late int _currentXp;
  double _progress = 0;
  double _prevProgress = 0;

  @override
  void initState() {
    super.initState();
    _currentXp = widget.xpBefore;
    _progress = AppConfig.progressToNext(_currentXp);
    _prevProgress = _progress;
    if (widget.gains.isEmpty) {
      _currentXp = widget.xpAfter;
      _progress = AppConfig.progressToNext(_currentXp);
      _prevProgress = _progress;
      _visible = 0;
      return;
    }
    _queueStep(0);
  }

  void _queueStep(int index) {
    if (index >= widget.gains.length) return;
    Future<void>.delayed(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      setState(() {
        _visible = index + 1;
        _currentXp += widget.gains[index].xp;
        _prevProgress = _progress;
        _progress = AppConfig.progressToNext(_currentXp);
      });
      _queueStep(index + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = AppConfig.currentLevel(_currentXp);
    final next = AppConfig.nextLevel(_currentXp);
    final progress = AppConfig.progressToNext(_currentXp);
    final nextXp = next?.minXp ?? current.minXp;
    final baseProgress = AppConfig.progressToNext(widget.xpBefore);
    final greenStart = baseProgress.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: _prevProgress, end: progress),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => SizedBox(
              height: 10,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.18),
                    ),
                  ),
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v,
                      child: Container(
                        color: _xpBarBlue,
                      ),
                    ),
                  ),
                  if (v > greenStart)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: greenStart,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  if (v > greenStart && v > 0)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: v,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FractionallySizedBox(
                              widthFactor: ((v - greenStart) / v)
                                  .clamp(0.0, 1.0),
                              child: Container(color: const Color(0xFF22C55E)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'XP: $_currentXp / $nextXp',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
        if (widget.gains.isNotEmpty) const SizedBox(height: 6),
        for (var i = 0; i < _visible; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Za ${widget.gains[i].label}: +${widget.gains[i].xp} XP',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

class _XpGain {
  final String label;
  final int xp;
  const _XpGain(this.label, this.xp);
}

class _MiniTaskRow extends StatelessWidget {
  final String title;
  final int xp;
  final bool done;
  final String? details;

  const _MiniTaskRow({
    required this.title,
    required this.xp,
    required this.done,
    this.details,
  });

  @override
  Widget build(BuildContext context) {
    final canOpenDetails = details != null && details!.trim().isNotEmpty;
    return InkWell(
      onTap: !canOpenDetails
          ? null
          : () {
              showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                backgroundColor: AppColors.surface2,
                builder: (_) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        details!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle : Icons.info_outline,
              size: 18,
              color: done ? AppColors.success : AppColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            if (canOpenDetails) ...[
              const Icon(
                Icons.help_outline,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
              ),
              child: Text(
                '+$xp XP',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _recommendedMethod({
  required AppState state,
  required String spotId,
  required String fish,
}) {
  final counts = <String, int>{};
  for (final c in state.catches) {
    if (c.spotId != spotId) continue;
    if (c.fish != fish) continue;
    counts.update(c.method, (v) => v + 1, ifAbsent: () => 1);
  }
  if (counts.isEmpty) return _defaultMethodForFish(fish);
  final entries = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return entries.first.key;
}

String? _recommendedBaitType({
  required AppState state,
  String? spotId,
  required String fish,
  required String method,
}) {
  final counts = <String, int>{};
  for (final c in state.catches) {
    if (spotId != null && c.spotId != spotId) continue;
    if (c.fish != fish) continue;
    if (c.method != method) continue;
    final bait = c.baitType;
    if (bait == null || bait.trim().isEmpty) continue;
    counts.update(bait, (v) => v + 1, ifAbsent: () => 1);
  }
  if (counts.isEmpty) return null;
  final entries = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return entries.first.key;
}

String _dayKey(DateTime dt) {
  final d = DateTime(dt.year, dt.month, dt.day);
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

_BaitDefinition? _baitByCode(String? code) {
  if (code == null || code.trim().isEmpty) return null;
  for (final bait in _baitDefinitions) {
    if (bait.code == code) return bait;
  }
  return null;
}

String? _methodForBaitCode(String? code) => _baitByCode(code)?.method;

String? _findBaitCodeForRecommendation({
  required String baitName,
  required String preferredMethod,
}) {
  _BaitDefinition? firstMatch;
  for (final bait in _baitDefinitions) {
    if (bait.name != baitName) continue;
    firstMatch ??= bait;
    if (bait.method == preferredMethod) return bait.code;
  }
  return firstMatch?.code;
}

String? _composeBaitDetails({String? detail, String? color, String? groundbait}) {
  final detailText = detail?.trim();
  final colorText = color?.trim();
  final groundbaitText = groundbait?.trim();
  final normalizedGroundbait =
      (groundbaitText == null ||
          groundbaitText.isEmpty ||
          groundbaitText == 'Brak zanęty')
      ? null
      : groundbaitText;
  final hasDetail = detailText != null && detailText.isNotEmpty;
  final hasColor = colorText != null && colorText.isNotEmpty;
  if (!hasDetail && !hasColor && normalizedGroundbait == null) {
    return null;
  }
  final parts = <String>[];
  if (hasDetail) parts.add(detailText);
  if (hasColor) parts.add('Kolor: $colorText');
  if (normalizedGroundbait != null) parts.add('Zanęta: $normalizedGroundbait');
  if (parts.isEmpty) {
    return null;
  }
  return parts.join(' • ');
}

String _baitPrimaryLabel() => 'Przynęta';

String _baitSecondaryLabel() => 'Wariant (opcjonalnie)';
