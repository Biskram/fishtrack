import 'package:flutter/material.dart';

import '../models/forecast.dart';
import '../models/saved_water.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/spot_forecast_section.dart';
import '../widgets/spot_header.dart';
import '../widgets/spot_tabs.dart';
import 'spot_community_page.dart';

class ForecastPage extends StatefulWidget {
  final String spotId;
  final String spotName;

  const ForecastPage({super.key, required this.spotId, required this.spotName});

  @override
  State<ForecastPage> createState() => _ForecastPageState();
}

class _ForecastPageState extends State<ForecastPage> {
  final ApiService _api = ApiService();
  final Map<int, ForecastData> _cache = {};
  final Set<int> _loading = {};
  Object? _error;

  int _selectedDayIndex = 0;
  SavedWater? _savedWater;

  @override
  void initState() {
    super.initState();
    _ensureDayLoaded(0);
    _loadSavedWater();
  }

  Future<void> _loadSavedWater() async {
    try {
      final waters = await _api.getMyWaters();
      if (!mounted) return;
      SavedWater? resolved;
      for (final w in waters) {
        if (w.spotId == widget.spotId || sameNameKey(w.nameKey, widget.spotName)) {
          resolved = w;
          break;
        }
      }
      setState(() => _savedWater = resolved);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _ensureDayLoaded(int offset) async {
    if (_cache.containsKey(offset) || _loading.contains(offset)) return;
    setState(() {
      _loading.add(offset);
      _error = null;
    });
    try {
      final day = DateTime.now().add(Duration(days: offset));
      final data = await _api.getForecast(widget.spotId, day: day);
      if (!mounted) return;
      setState(() => _cache[offset] = data);
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err);
    } finally {
      if (mounted) {
        setState(() => _loading.remove(offset));
      } else {
        _loading.remove(offset);
      }
    }
  }

  void _onTabSelected(SpotPrimaryTab tab) {
    if (tab == SpotPrimaryTab.forecast) return;
    if (tab == SpotPrimaryTab.community) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          pageBuilder: (_, animation, __) => FadeTransition(
            opacity: animation,
            child: SpotCommunityPage(
              spotId: widget.spotId,
              spotName: widget.spotName,
              hydroFeatureId: _savedWater?.hydroFeatureId,
            ),
          ),
        ),
      );
      return;
    }

    // Statystyki dostępne z kafelków miejscówki.
  }

  @override
  Widget build(BuildContext context) {
    final data = _cache[_selectedDayIndex];
    final isLoading = _loading.contains(_selectedDayIndex) && data == null;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            SpotHeader(title: widget.spotName),
            SpotTabs(
              active: SpotPrimaryTab.forecast,
              onChanged: _onTabSelected,
            ),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : data == null
                      ? Center(
                          child: Text(
                            _error == null
                                ? 'Brak danych prognozy.'
                                : 'Nie udało się pobrać prognozy.',
                            style:
                                const TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: SpotForecastSection(
                            data: data,
                            selectedDayIndex: _selectedDayIndex,
                            onDayChanged: (index) {
                              setState(() => _selectedDayIndex = index);
                              _ensureDayLoaded(index);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
