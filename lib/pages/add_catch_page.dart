import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/spot.dart';
import '../services/api_service.dart';
import '../services/app_shell_actions.dart';
import '../services/app_state.dart';
import '../ui/app_theme.dart';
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
  final ImagePicker _imagePicker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _optionalSectionKey = GlobalKey();
  bool _didAutoAdvanceToOptional = false;

  String _fish = _fishOptions.first;
  bool _fishPicked = false;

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
  bool _syncingLengthFields = false;

  String _catchMethod = 'Spinning';
  String? _baitType;
  String? _baitDetail;
  String? _baitColor;
  String? _baitColorSecondary;
  String? _groundbait;

  bool _sharePublic = false;
  bool _saving = false;

  bool _didInit = false;
  bool _spotsLoading = false;
  List<FishingSpot> _spots = const [];
  FishingSpot? _spot;

  @override
  void dispose() {
    _scrollController.dispose();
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
    _catchMethod = recommendedMethod;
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
      _fishPicked = true;
      _catchMethod = _defaultMethodForFish(fish);
      _baitType = null;
      _baitDetail = null;
      _baitColor = null;
      _baitColorSecondary = null;
      _groundbait = null;
      _applyRecommendations(state: state);
    });
    _maybeAdvanceToOptional();
  }

  int _parsePart(TextEditingController controller, {required int max}) {
    final text = controller.text.trim();
    if (text.isEmpty) return 0;
    final parsed = int.tryParse(text);
    if (parsed == null) return 0;
    return parsed.clamp(0, max);
  }

  void _onLengthPartsChanged() {
    if (_syncingLengthFields) return;
    final rawMeters = int.tryParse(_lengthMetersController.text.trim()) ?? 0;
    final rawCentimeters =
        int.tryParse(_lengthCentimetersController.text.trim()) ?? 0;

    var totalCm = rawMeters * 100 + rawCentimeters;
    totalCm = totalCm.clamp(0, 300);

    final normalizedMeters = totalCm ~/ 100;
    final normalizedCentimeters = totalCm % 100;

    _syncingLengthFields = true;
    _lengthMetersController.value = TextEditingValue(
      text: normalizedMeters == 0 ? '' : '$normalizedMeters',
      selection: TextSelection.collapsed(
        offset: normalizedMeters == 0 ? 0 : '$normalizedMeters'.length,
      ),
    );
    _lengthCentimetersController.value = TextEditingValue(
      text: normalizedCentimeters == 0 ? '' : '$normalizedCentimeters',
      selection: TextSelection.collapsed(
        offset: normalizedCentimeters == 0
            ? 0
            : '$normalizedCentimeters'.length,
      ),
    );
    _syncingLengthFields = false;

    setState(() => _lengthCmValue = totalCm.toDouble());
  }

  void _onWeightPartsChanged() {
    final kilograms = _parsePart(_weightKilogramsController, max: 110);
    final grams = _parsePart(_weightGramsController, max: 999);
    final kg = (kilograms + grams / 1000).clamp(0, 110).toDouble();
    setState(() => _weightKgValue = kg);
  }

  String _resolvedMethod(AppState state) {
    if (_catchMethod.trim().isNotEmpty) return _catchMethod;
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

  Future<T?> _showPickerSheet<T>({
    required String title,
    required List<T> options,
    required String Function(T) labelBuilder,
    String? Function(T)? subtitleBuilder,
    T? selected,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: context.chrome.cardBackgroundAlt,
      showDragHandle: true,
      builder: (sheetContext) {
        final chrome = sheetContext.chrome;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final option = options[index];
                      final isSelected = selected != null && option == selected;
                      final subtitle = subtitleBuilder?.call(option);
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.of(sheetContext).pop(option),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? chrome.primaryAccentStrong.withValues(alpha: 0.16)
                                  : chrome.cardBackground,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isSelected
                                    ? chrome.primaryAccentStrong
                                    : Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        labelBuilder(option),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (subtitle != null && subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.chevron_right_rounded,
                                  color: isSelected
                                      ? chrome.primaryAccentStrong
                                      : Colors.white.withValues(alpha: 0.6),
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
            ),
          ),
        );
      },
    );
  }

  Future<String> _persistPickedImage(XFile photo) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = () {
      final path = photo.path;
      final dot = path.lastIndexOf('.');
      if (dot < 0 || dot == path.length - 1) return '.jpg';
      return path.substring(dot);
    }();
    final fileName = 'catch_${DateTime.now().millisecondsSinceEpoch}$ext';
    final targetPath = '${dir.path}/$fileName';
    final copied = await File(photo.path).copy(targetPath);
    return copied.path;
  }

  Future<void> _takePhoto() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (photo == null) return;
      final path = await _persistPickedImage(photo);
      if (!mounted) return;
      _photoUrl.text = path;
      _photoSource = 'CAMERA';
      _capturedAt = DateTime.now();
      _sharePublic = false;
      setState(() {});
      _maybeAdvanceToOptional();
    } on PlatformException catch (_) {
      _showPhotoPickerError();
    } catch (_) {
      _showPhotoPickerError();
    }
  }

  Future<void> _pickGallery() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (photo == null) return;
      final path = await _persistPickedImage(photo);
      if (!mounted) return;
      _photoUrl.text = path;
      _photoSource = 'GALLERY';
      _capturedAt = null;
      _sharePublic = false;
      setState(() {});
      _maybeAdvanceToOptional();
    } on PlatformException catch (_) {
      _showPhotoPickerError();
    } catch (_) {
      _showPhotoPickerError();
    }
  }

  void _showPhotoPickerError() {
    if (!mounted) return;
    showAppToast(
      context,
      message: 'Aparat lub galeria nie są gotowe. Uruchom aplikację od nowa.',
      icon: AppToastIcon.error,
    );
  }

  bool _requiredReady(AppState state) =>
      _photoUrl.text.trim().isNotEmpty &&
      _fishPicked &&
      (state.activeSession != null || _spot != null);

  Future<void> _scrollToKey(GlobalKey key) async {
    final context = key.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      alignment: 0.12,
    );
  }

  void _maybeAdvanceToOptional() {
    if (_didAutoAdvanceToOptional ||
        !_requiredReady(AppStateScope.of(context))) {
      return;
    }
    _didAutoAdvanceToOptional = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToKey(_optionalSectionKey);
    });
  }

  List<String> _missingRequiredFields(AppState state) {
    final missing = <String>[];
    if (_photoUrl.text.trim().isEmpty) missing.add('zdjęcie ryby');
    if (!_fishPicked) missing.add('gatunek');
    if (state.activeSession == null && _spot == null) missing.add('miejscówkę');
    return missing;
  }

  String _missingRequiredMessage(List<String> missing) {
    if (missing.isEmpty) return '';
    if (missing.length == 1) {
      return 'Uzupełnij ${missing.first}.';
    }
    if (missing.length == 2) {
      return 'Uzupełnij ${missing.first} i ${missing.last}.';
    }
    return 'Uzupełnij ${missing[0]}, ${missing[1]} i ${missing[2]}.';
  }

  Future<void> _showRequiredFieldsToast(AppState state) async {
    final missing = _missingRequiredFields(state);
    if (missing.isEmpty) return;
    showAppToast(
      context,
      icon: AppToastIcon.error,
      message: _missingRequiredMessage(missing),
    );
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final state = AppStateScope.of(context);
    final session = state.activeSession;

    final missing = _missingRequiredFields(state);
    if (missing.isNotEmpty) {
      await _showRequiredFieldsToast(state);
      return;
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;
    final resolvedSpot = session?.spot ?? _spot;
    if (resolvedSpot == null) {
      await _showRequiredFieldsToast(state);
      return;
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
      final safeBaitColorSecondary = isSpinningBait &&
              _spinningLureColorOptions.contains(_baitColorSecondary)
          ? _baitColorSecondary
          : null;
      final safeGroundbait = !isSpinningBait &&
              _groundbaitOptions.contains(_groundbait)
          ? _groundbait
          : null;
      final baitDetailsCombined = _composeBaitDetails(
        detail: safeBaitDetail,
        color: safeBaitColor,
        colorSecondary: safeBaitColorSecondary,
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
    final chrome = context.chrome;
    final session = state.activeSession;

    final previewUrl = _photoUrl.text.trim();
    final baitTypeOptions = _baitDefinitions.map((b) => b.code).toSet();
    final selectedBaitType = baitTypeOptions.contains(_baitType)
        ? _baitType
        : null;
    final selectedBait = _baitByCode(selectedBaitType);
    final methodBaits = _baitDefinitions
        .where((b) => b.method == _catchMethod)
        .toList(growable: false);
    final validMethodCodes = methodBaits.map((b) => b.code).toSet();
    final selectedMethodBaitType = validMethodCodes.contains(_baitType)
        ? _baitType
        : null;
    final isSpinningBait = _catchMethod == 'Spinning';
    final baitDetailOptions = _uniqueOptions(selectedBait?.variants ?? const []);
    final selectedBaitDetail = baitDetailOptions.contains(_baitDetail)
        ? _baitDetail
        : null;
    final baitPickerOptions = _baitPickerOptionsForMethod(_catchMethod);
    final selectedBaitLabel = _selectedBaitLabel(
      method: _catchMethod,
      baitType: selectedMethodBaitType,
      baitDetail: selectedBaitDetail,
    );
    final spinningColorOptions = _uniqueOptions(_spinningLureColorOptions);
    final selectedBaitColor = isSpinningBait &&
            spinningColorOptions.contains(_baitColor)
        ? _baitColor
        : null;
    final selectedBaitColorSecondary = isSpinningBait &&
            spinningColorOptions.contains(_baitColorSecondary)
        ? _baitColorSecondary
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
    final requiredComplete =
        previewUrl.isNotEmpty && _fishPicked && resolvedSpot != null;

    return Scaffold(
      backgroundColor: chrome.pageBackground,
      appBar: AppBar(
        title: const Text('Dodaj zdobycz'),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: chrome.cardBackground.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 56,
                width: double.infinity,
                child: AppGradientButton(
                  onPressed: _saving ? null : _save,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _saving
                            ? Icons.hourglass_top_rounded
                            : Icons.check_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(_saving ? 'Zapisywanie...' : 'Zapisz zdobycz'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                requiredComplete
                    ? 'Możesz zapisać teraz albo uzupełnić dodatki.'
                    : 'Najpierw dodaj zdjęcie, gatunek i miejscówkę.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
          children: [
            AppGradientCard(
              gradient: LinearGradient(
                colors: [
                  chrome.favoriteSpotOuterStart.withValues(alpha: 0.72),
                  chrome.cardBackground,
                  chrome.cardBackgroundAlt,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderColor: Colors.white.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: chrome.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: chrome.favoriteSpotShadow.withValues(alpha: 0.28),
                              blurRadius: 14,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dodaj rybę',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 24,
                                height: 1.05,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: previewUrl.isEmpty
                        ? Container(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: chrome.cardBackgroundAlt.withValues(
                                alpha: 0.96,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.1),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: chrome.primaryGradient,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.add_a_photo_outlined,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    'Zrób zdjęcie teraz, żeby móc je udostępnić.',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      height: 1.35,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ClipRRect(
                            key: const ValueKey('preview'),
                            borderRadius: BorderRadius.circular(18),
                            child: AspectRatio(
                              aspectRatio: 4 / 5,
                              child: Image(
                                image: appImageProvider(previewUrl),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: chrome.cardBackgroundAlt,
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
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 360;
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
                              Text('Galeria'),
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
                  const SizedBox(height: 12),
                  _SelectionField(
                    label: 'Gatunek',
                    value: _fishPicked ? _fish : 'Wybierz rybę',
                    onTap: () async {
                      final picked = await _showPickerSheet<String>(
                        title: 'Wybierz rybę',
                        options: _fishOptions,
                        selected: _fish,
                        labelBuilder: (fish) => fish,
                      );
                      if (!mounted || picked == null) return;
                      _setFish(picked);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (session != null)
                    _InfoStrip(
                      icon: Icons.location_on_outlined,
                      title: session.spot.name,
                      subtitle: 'Aktywna sesja.',
                    )
                  else if (_spotsLoading)
                    const LinearProgressIndicator(minHeight: 2)
                  else if (_spots.isEmpty)
                    const _InfoStrip(
                      icon: Icons.map_outlined,
                      title: 'Brak zapisanych miejscówek',
                      subtitle: 'Dodaj łowisko na mapie.',
                    )
                  else
                    _SelectionField(
                      label: 'Miejscówka',
                      value: _spot?.name ?? 'Wybierz miejscówkę',
                      onTap: () async {
                        final picked = await _showPickerSheet<FishingSpot>(
                          title: 'Wybierz miejscówkę',
                          options: _spots,
                          selected: _spot,
                          labelBuilder: (spot) => spot.name,
                        );
                        if (!mounted || picked == null) return;
                        setState(() => _spot = picked);
                        _maybeAdvanceToOptional();
                      },
                    ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              ),
              child: !requiredComplete
                  ? const SizedBox.shrink()
                  : Padding(
                      key: _optionalSectionKey,
                      padding: const EdgeInsets.only(top: 14),
                      child: _FormSectionCard(
                          icon: Icons.tune_rounded,
                          eyebrow: 'Dodatkowe',
                          title: 'Opcjonalnie',
                          subtitle: 'Wymiary, przynęta i sposób zapisu.',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SplitMetricCard(
                                title: 'Długość',
                                subtitle: null,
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
                                    ? 'Brak długości'
                                    : '${_lengthCmValue.round()} cm',
                              ),
                              const SizedBox(height: 10),
                              _SplitMetricCard(
                                title: 'Waga',
                                subtitle: null,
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
                                    ? 'Brak wagi'
                                    : '${_weightKgValue.toStringAsFixed(2)} kg',
                              ),
                              const SizedBox(height: 12),
                              _SelectionField(
                                label: 'Metoda połowu',
                                value: _catchMethod,
                                onTap: () async {
                                  final picked = await _showPickerSheet<String>(
                                    title: 'Metoda połowu',
                                    options: const ['Spinning', 'Spławik', 'Grunt'],
                                    selected: _catchMethod,
                                    labelBuilder: (method) => method,
                                  );
                                  if (!mounted || picked == null) return;
                                  setState(() {
                                    _catchMethod = picked;
                                    _baitType = null;
                                    _baitDetail = null;
                                    _baitColor = null;
                                    _baitColorSecondary = null;
                                    _groundbait = null;
                                  });
                                },
                              ),
                              const SizedBox(height: 10),
                              _SelectionField(
                                label: 'Przynęta',
                                value: selectedBaitLabel ?? 'Wybierz przynętę',
                                leadingIcon: Icons.category_outlined,
                                helper: isSpinningBait
                                    ? 'Wybierz przynętę, potem ustaw jej dwa kolory.'
                                    : 'W jednym wyborze dostajesz od razu konkretną wersję przynęty.',
                                onTap: baitPickerOptions.isEmpty
                                    ? null
                                    : () async {
                                        final currentOption =
                                            _selectedBaitPickerOption(
                                          options: baitPickerOptions,
                                          baitType: selectedMethodBaitType,
                                          baitDetail: selectedBaitDetail,
                                        );
                                        final picked = await _showPickerSheet<
                                            _BaitPickerOption>(
                                          title: 'Przynęta',
                                          options: baitPickerOptions,
                                          selected: currentOption,
                                          labelBuilder: (option) => option.label,
                                          subtitleBuilder: (option) =>
                                              option.subtitle,
                                        );
                                        if (!mounted || picked == null) return;
                                        setState(() {
                                          _baitType = picked.code;
                                          _baitDetail = picked.detail;
                                          _baitColor = null;
                                          _baitColorSecondary = null;
                                          _groundbait = null;
                                        });
                                      },
                              ),
                              if (isSpinningBait)
                                Column(
                                  children: [
                                    const SizedBox(height: 10),
                                    _SelectionField(
                                      label: 'Kolor główny',
                                      value: selectedBaitColor ??
                                          'Wybierz pierwszy kolor',
                                      leadingIcon: Icons.palette_outlined,
                                      helper: 'Najlepiej podaj kolor bazowy przynęty.',
                                      onTap: () async {
                                        final picked = await _showPickerSheet<String>(
                                          title: 'Kolor główny',
                                          options: spinningColorOptions,
                                          selected: selectedBaitColor,
                                          labelBuilder: (item) => item,
                                        );
                                        if (!mounted || picked == null) return;
                                        setState(() => _baitColor = picked);
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    _SelectionField(
                                      label: 'Kolor dodatkowy',
                                      value: selectedBaitColorSecondary ??
                                          'Opcjonalnie wybierz drugi kolor',
                                      leadingIcon: Icons.auto_awesome_outlined,
                                      helper: 'Drugi kolor pomoże lepiej opisać przynętę.',
                                      onTap: () async {
                                        final picked = await _showPickerSheet<String>(
                                          title: 'Kolor dodatkowy',
                                          options: spinningColorOptions,
                                          selected: selectedBaitColorSecondary,
                                          labelBuilder: (item) => item,
                                        );
                                        if (!mounted || picked == null) return;
                                        setState(
                                          () => _baitColorSecondary = picked,
                                        );
                                      },
                                    ),
                                  ],
                                )
                              else
                                Column(
                                  children: [
                                    const SizedBox(height: 10),
                                    _SelectionField(
                                      label: 'Zapach / zanęta',
                                      value: selectedGroundbait ??
                                          'Wybierz zapach lub zanętę',
                                      leadingIcon: Icons.spa_outlined,
                                      helper: 'Opcjonalnie dodaj aromat albo typ zanęty.',
                                      onTap: () async {
                                        final picked = await _showPickerSheet<String>(
                                          title: 'Zapach / zanęta',
                                          options: groundbaitOptions,
                                          selected: selectedGroundbait,
                                          labelBuilder: (item) => item,
                                        );
                                        if (!mounted || picked == null) return;
                                        setState(() => _groundbait = picked);
                                      },
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _VisibilityChoiceChip(
                                      selected: !_sharePublic,
                                      enabled: true,
                                      label: 'Prywatnie',
                                      icon: Icons.lock_outline_rounded,
                                      onTap: () => setState(() => _sharePublic = false),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _VisibilityChoiceChip(
                                      selected: _sharePublic,
                                      enabled: canTogglePublic,
                                      label: 'Publicznie',
                                      icon: Icons.public_rounded,
                                      onTap: !canTogglePublic
                                          ? null
                                          : () => setState(() => _sharePublic = true),
                                    ),
                                  ),
                                ],
                              ),
                              if (!canTogglePublic && _photoSource == 'GALLERY')
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Publicznie działa tylko dla zdjęcia zrobionego w aplikacji.',
                                    style: TextStyle(color: AppColors.textSecondary),
                                  ),
                                ),
                              if (!canTogglePublic &&
                                  _photoSource == 'CAMERA' &&
                                  (session == null && _spot == null))
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Żeby dodać publicznie, wybierz miejscówkę.',
                                    style: TextStyle(color: AppColors.textSecondary),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
            ),
          ]
              .animate(interval: 55.ms)
              .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
              .slideY(begin: 0.03, end: 0, curve: Curves.easeOutCubic),
        ),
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

class _BaitPickerOption {
  final String code;
  final String label;
  final String? detail;
  final String? subtitle;

  const _BaitPickerOption({
    required this.code,
    required this.label,
    this.detail,
    this.subtitle,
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
  final savedTitle = switch (catchEntry?.publishStatus) {
    'PUBLISHED' => 'Dodano publicznie',
    'PRIVATE' => 'Zapisano zdobycz',
    _ => 'Dodano rybę',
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
                  ? [_XpGain('nowy gatunek w FishDex', gained)]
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
        message: fishName,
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
        title: savedTitle,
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
          gains: gained > 0 ? [_XpGain('ten połów', gained)] : const [],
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

class _FormSectionCard extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;

  const _FormSectionCard({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return AppGradientCard(
      padding: const EdgeInsets.all(18),
      backgroundColor: chrome.cardBackground,
      borderColor: chrome.cardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: chrome.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Icon(icon, color: chrome.primaryAccentStrong, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: chrome.primaryAccentStrong,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoStrip extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoStrip({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: chrome.primaryAccent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: chrome.primaryAccentStrong, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionField extends StatelessWidget {
  final String label;
  final String value;
  final String? helper;
  final IconData? leadingIcon;
  final VoidCallback? onTap;

  const _SelectionField({
    required this.label,
    required this.value,
    this.helper,
    this.leadingIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final enabled = onTap != null;
    final fieldColor = Color.lerp(
          chrome.cardBackgroundAlt,
          chrome.primaryAccentStrong,
          0.06,
        ) ??
        chrome.cardBackgroundAlt;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: fieldColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: enabled
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.04),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leadingIcon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: chrome.primaryAccentStrong.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Icon(
                    leadingIcon,
                    color: chrome.primaryAccentStrong,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value,
                      style: TextStyle(
                        color: enabled
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.38),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (helper != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        helper!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                enabled ? Icons.unfold_more_rounded : Icons.remove_rounded,
                color: enabled
                    ? chrome.primaryAccentStrong
                    : Colors.white.withValues(alpha: 0.24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisibilityChoiceChip extends StatelessWidget {
  final bool selected;
  final bool enabled;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _VisibilityChoiceChip({
    required this.selected,
    required this.enabled,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final background = selected
        ? chrome.primaryAccentStrong.withValues(alpha: enabled ? 0.18 : 0.10)
        : chrome.cardBackgroundAlt;
    final border = selected
        ? chrome.primaryAccentStrong
        : Colors.white.withValues(alpha: 0.08);
    final fg = enabled
        ? (selected ? Colors.white : AppColors.textSecondary)
        : Colors.white.withValues(alpha: 0.42);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 48,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    final chrome = context.chrome;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: chrome.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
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
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  gradient: chrome.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  trailingHint,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
  static const Color _xpTrack = Color(0xFF16213C);
  static const Color _xpBarBlueStart = Color(0xFF7AA4FF);
  static const Color _xpBarBlueEnd = Color(0xFF6B95FF);
  static const Color _xpBarGreen = Color(0xFF4ADE80);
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
                      decoration: BoxDecoration(
                        color: _xpTrack,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_xpBarBlueStart, _xpBarBlueEnd],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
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
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _xpBarGreen,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _xpBarGreen.withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 0),
                                    ),
                                  ],
                                ),
                              ),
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

_BaitDefinition? _baitByCode(String? code) {
  if (code == null || code.trim().isEmpty) return null;
  for (final bait in _baitDefinitions) {
    if (bait.code == code) return bait;
  }
  return null;
}

String? _methodForBaitCode(String? code) => _baitByCode(code)?.method;

List<_BaitPickerOption> _baitPickerOptionsForMethod(String method) {
  final source = _baitDefinitions.where((bait) => bait.method == method);
  if (method == 'Spinning') {
    return source
        .map(
          (bait) => _BaitPickerOption(
            code: bait.code,
            label: bait.name,
            subtitle: bait.group,
          ),
        )
        .toList(growable: false);
  }

  final options = <_BaitPickerOption>[];
  for (final bait in source) {
    final variants = _uniqueOptions(bait.variants);
    if (variants.isEmpty) {
      options.add(
        _BaitPickerOption(
          code: bait.code,
          label: bait.name,
          subtitle: bait.group,
        ),
      );
      continue;
    }
    for (final variant in variants) {
      options.add(
        _BaitPickerOption(
          code: bait.code,
          label: '${bait.name} • $variant',
          detail: variant,
          subtitle: bait.group,
        ),
      );
    }
  }
  return options;
}

_BaitPickerOption? _selectedBaitPickerOption({
  required List<_BaitPickerOption> options,
  required String? baitType,
  required String? baitDetail,
}) {
  for (final option in options) {
    if (option.code != baitType) continue;
    if ((option.detail ?? '') == (baitDetail ?? '')) return option;
  }
  return null;
}

String? _selectedBaitLabel({
  required String method,
  required String? baitType,
  required String? baitDetail,
}) {
  final bait = _baitByCode(baitType);
  if (bait == null) return null;
  if (method == 'Spinning') return bait.name;
  final detail = baitDetail?.trim();
  if (detail == null || detail.isEmpty) return bait.name;
  return '${bait.name} • $detail';
}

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

String? _composeBaitDetails({
  String? detail,
  String? color,
  String? colorSecondary,
  String? groundbait,
}) {
  final detailText = detail?.trim();
  final colorText = color?.trim();
  final colorSecondaryText = colorSecondary?.trim();
  final groundbaitText = groundbait?.trim();
  final normalizedGroundbait =
      (groundbaitText == null ||
          groundbaitText.isEmpty ||
          groundbaitText == 'Brak zanęty')
      ? null
      : groundbaitText;
  final hasDetail = detailText != null && detailText.isNotEmpty;
  final hasColor = colorText != null && colorText.isNotEmpty;
  final hasSecondaryColor =
      colorSecondaryText != null &&
      colorSecondaryText.isNotEmpty &&
      colorSecondaryText != colorText;
  if (!hasDetail && !hasColor && !hasSecondaryColor && normalizedGroundbait == null) {
    return null;
  }
  final parts = <String>[];
  if (hasDetail) parts.add(detailText);
  if (hasColor && hasSecondaryColor) {
    parts.add('Kolory: $colorText + $colorSecondaryText');
  } else if (hasColor) {
    parts.add('Kolor: $colorText');
  } else if (hasSecondaryColor) {
    parts.add('Kolor: $colorSecondaryText');
  }
  if (normalizedGroundbait != null) parts.add('Zanęta: $normalizedGroundbait');
  if (parts.isEmpty) {
    return null;
  }
  return parts.join(' • ');
}
