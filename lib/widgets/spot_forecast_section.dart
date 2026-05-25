import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/forecast.dart';
import '../utils/constants.dart';

const _bg = Color(0xFF0B1121);
const _accentGreen = Color(0xFF10B981);
const _accentPurple = Color(0xFF8B5CF6);
const _accentAmber = Color(0xFFF59E0B);

class SpotForecastSection extends StatefulWidget {
  final ForecastData data;
  final int selectedDayIndex;
  final ValueChanged<int> onDayChanged;

  const SpotForecastSection({
    super.key,
    required this.data,
    required this.selectedDayIndex,
    required this.onDayChanged,
  });

  @override
  State<SpotForecastSection> createState() => _SpotForecastSectionState();
}

class _SpotForecastSectionState extends State<SpotForecastSection>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 12;
  String? _selectedFishId;
  bool _fishUnlocked = false;
  late final AnimationController _chartController;
  late final Animation<double> _chartAnim;

  @override
  void initState() {
    super.initState();
    _selectedIndex = _initialIndex();
    _chartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _chartAnim = CurvedAnimation(
      parent: _chartController,
      curve: Curves.easeOutCubic,
    );
    _chartController.forward();
  }

  @override
  void didUpdateWidget(covariant SpotForecastSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.dateIso != widget.data.dateIso ||
        oldWidget.selectedDayIndex != widget.selectedDayIndex) {
      _selectedIndex = _initialIndex();
      _selectedFishId = null;
      _fishUnlocked = false;
      _chartController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _chartController.dispose();
    super.dispose();
  }

  int _initialIndex() {
    if (widget.selectedDayIndex == 0) {
      return DateTime.now().hour.clamp(0, 23);
    }
    return 12;
  }

  void _updateSelection(double localX, double width) {
    if (width <= 0) return;
    const edgePadding = 0.0;
    final usable = (width - edgePadding * 2).clamp(1.0, width);
    final adjusted = (localX - edgePadding).clamp(0.0, usable);
    final pct = (adjusted / usable).clamp(0.0, 1.0);
    const maxIndex = 24;
    final nextIndex = (pct * maxIndex).round();
    if (nextIndex != _selectedIndex) {
      setState(() => _selectedIndex = nextIndex);
      HapticFeedback.selectionClick();
    }
  }

  void _selectFish(String id) {
    setState(() {
      if (_selectedFishId == id) {
        _selectedFishId = null;
        _fishUnlocked = false;
      } else {
        _selectedFishId = id;
        _fishUnlocked = false;
      }
      _chartController.forward(from: 0);
    });
  }

  void _unlockFish() {
    if (_selectedFishId == null) return;
    setState(() => _fishUnlocked = true);
    _chartController.forward(from: 0);
  }

  List<_HourPoint> get _points {
    final hours = widget.data.hourly;
    if (hours.isEmpty) {
      return List.generate(
        25,
        (i) => _HourPoint(
          hour: i.toDouble(),
          temp: widget.data.weatherNow.tempC.toDouble(),
          wind: widget.data.weatherNow.windKmh,
          rain: widget.data.weatherNow.rainProb.toDouble(),
          rainMm: 0,
          pressure: widget.data.weatherNow.pressureHpa.toDouble(),
          humidity: widget.data.weatherNow.humidity.toDouble(),
          activity: _activityScore(
            temp: widget.data.weatherNow.tempC.toDouble(),
            wind: widget.data.weatherNow.windKmh,
            pressure: widget.data.weatherNow.pressureHpa.toDouble(),
            humidity: widget.data.weatherNow.humidity.toDouble(),
            rainProb: widget.data.weatherNow.rainProb.toDouble(),
            rainMm: 0,
            hour: i.toDouble(),
          ).toDouble(),
          windDirDeg: widget.data.weatherNow.windDirDeg.toDouble(),
        ),
      );
    }
    final base = hours
        .map((h) {
          final hour = _parseHour(h.hour);
          return _HourPoint(
            hour: hour,
            temp: h.tempC,
            wind: h.windKmh,
            rain: h.rainProb.toDouble(),
            rainMm: h.rainMm,
            pressure: h.pressureHpa.toDouble(),
            humidity: h.humidity.toDouble(),
            activity: _activityScore(
              temp: h.tempC,
              wind: h.windKmh,
              pressure: h.pressureHpa.toDouble(),
              humidity: h.humidity.toDouble(),
              rainProb: h.rainProb.toDouble(),
              rainMm: h.rainMm,
              hour: hour,
            ).toDouble(),
            windDirDeg: h.windDirDeg.toDouble(),
          );
        })
        .toList(growable: true);
    if (base.length < 25 && base.isNotEmpty) {
      final last = base.last;
      base.add(
        _HourPoint(
          hour: 24.0,
          temp: last.temp,
          wind: last.wind,
          rain: last.rain,
          rainMm: last.rainMm,
          pressure: last.pressure,
          humidity: last.humidity,
          activity: last.activity,
          windDirDeg: last.windDirDeg,
        ),
      );
    }
    return base;
  }

  int _activityScore({
    required double temp,
    required double wind,
    required double pressure,
    required double humidity,
    required double rainProb,
    required double rainMm,
    required double hour,
  }) {
    final dawn = _parseHour(widget.data.sun.dawn);
    final dusk = _parseHour(widget.data.sun.dusk);
    final timeScore = math.max(
      _normalizedRangeScore(hour, dawn, dawn + 2),
      _normalizedRangeScore(hour, dusk - 2, dusk),
    );
    final timeOfDayScore = timeScore > 0
        ? timeScore
        : hour >= 10 && hour <= 16
        ? 0.18
        : hour >= 7 && hour <= 21
        ? 0.42
        : 0.10;
    final tempScore = _normalizedRangeScore(temp, 12, 22);
    final pressureScore = _normalizedRangeScore(pressure, 1008, 1018);
    final windScore = _normalizedRangeScore(wind, 1.2, 5.5);
    final humidityScore = _normalizedRangeScore(humidity, 55, 88);
    final lightRainBonus = rainMm > 0 && rainMm <= 1.8 ? 0.04 : 0.0;
    final rainPenalty = rainMm > 4 || rainProb > 75 ? 0.28 : 0.0;

    final weatherScore =
        tempScore * 0.28 +
        pressureScore * 0.30 +
        windScore * 0.12 +
        humidityScore * 0.06 +
        timeOfDayScore * 0.24;
    final weakFactorPenalty =
        [tempScore, pressureScore].where((s) => s < 0.35).length * 0.13 +
        (windScore < 0.25 ? 0.04 : 0.0);
    final raw = weatherScore + lightRainBonus - rainPenalty - weakFactorPenalty;
    return (8 + raw.clamp(0.0, 1.0) * 88).round().clamp(6, 96);
  }

  double _normalizedRangeScore(double value, double min, double max) {
    if (min > max) return _normalizedRangeScore(value, max, min);
    if (value >= min && value <= max) return 1.0;
    final edge = value < min ? min : max;
    final spread = math.max(1.0, (max - min) * 0.75);
    return (1.0 - ((value - edge).abs() / spread)).clamp(0.0, 1.0);
  }

  List<_ActivityFactor> _activityFactors(_HourPoint p) {
    final dawn = _parseHour(widget.data.sun.dawn);
    final dusk = _parseHour(widget.data.sun.dusk);
    final timeScore = math.max(
      _normalizedRangeScore(p.hour, dawn, dawn + 2),
      _normalizedRangeScore(p.hour, dusk - 2, dusk),
    );
    final timeOfDayScore = timeScore > 0
        ? timeScore
        : p.hour >= 10 && p.hour <= 16
        ? 0.18
        : p.hour >= 7 && p.hour <= 21
        ? 0.42
        : 0.10;
    final tempScore = _normalizedRangeScore(p.temp, 12, 22);
    final windScore = _normalizedRangeScore(p.wind, 1.2, 5.5);
    final pressureScore = _normalizedRangeScore(p.pressure, 1008, 1018);
    final rainScore = p.rainMm > 4 || p.rain > 75
        ? 0.18
        : p.rainMm > 0 && p.rainMm <= 1.8
        ? 0.82
        : 0.62;

    return [
      _ActivityFactor(
        label: 'Pora',
        value: _timeOfDayLabel(p.hour),
        score: timeOfDayScore,
      ),
      _ActivityFactor(
        label: 'Temp.',
        value: '${p.temp.round()}°',
        score: tempScore,
      ),
      _ActivityFactor(
        label: 'Wiatr',
        value: '${p.wind.toStringAsFixed(1)} m/s',
        score: windScore,
      ),
      _ActivityFactor(
        label: 'Ciśn.',
        value: '${p.pressure.round()} hPa',
        score: pressureScore,
      ),
      _ActivityFactor(
        label: 'Opad',
        value: p.rainMm > 0
            ? '${p.rainMm.toStringAsFixed(1)} mm'
            : '${p.rain.round()}%',
        score: rainScore,
      ),
    ];
  }

  String _timeOfDayLabel(double hour) {
    if (hour >= 5 && hour < 10) return 'rano';
    if (hour >= 10 && hour < 17) return 'dzień';
    if (hour >= 17 && hour < 22) return 'wieczór';
    return 'noc';
  }

  int? get _nowIndex {
    if (widget.selectedDayIndex != 0) return null;
    return DateTime.now().hour.clamp(0, 24).toInt();
  }

  _FishProfile? get _selectedFish =>
      _selectedFishId == null ? null : _fishProfiles[_selectedFishId!];

  _HourPoint get _current {
    final maxIndex = math.max(0, _points.length - 1);
    final idx = _selectedIndex.clamp(0, maxIndex).toInt();
    return _points[idx];
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final fish = _selectedFish;
    final fishSelected = fish != null;
    final fishUnlocked = fishSelected && _fishUnlocked;
    final primary = fish?.color ?? AppColors.primary;

    final conditionLabel = _conditionLabel(current);
    final dayLabel = _dayLabel(widget.selectedDayIndex);
    final timeLabel = _timeLabel(_selectedIndex);

    final activitySeries = _points.map((p) => p.activity).toList();
    final tempSeries = _points.map((p) => p.temp).toList();
    final windSeries = _points.map((p) => p.wind).toList();
    final rainSeries = _points.map((p) => p.rain).toList();
    final pressureSeries = _points.map((p) => p.pressure).toList();

    final fishSeries = fishSelected
        ? _points.map((p) => _fishScore(fish, p)).toList(growable: false)
        : null;
    final tempInfluenceSeries = fishUnlocked
        ? _points.map((p) => _tempInfluence(fish, p)).toList(growable: false)
        : null;
    final windInfluenceSeries = fishUnlocked
        ? _points.map((p) => _windInfluence(fish, p)).toList(growable: false)
        : null;
    final rainInfluenceSeries = fishUnlocked
        ? _points.map((p) => _rainInfluence(fish, p)).toList(growable: false)
        : null;
    final pressureInfluenceSeries = fishUnlocked
        ? _points
              .map((p) => _pressureInfluence(fish, p))
              .toList(growable: false)
        : null;
    final astroInfluenceSeries = fishUnlocked
        ? _points
              .map((p) => _astroInfluence(fish, p.hour))
              .toList(growable: false)
        : null;

    final tempInfluence = fishUnlocked ? _tempInfluence(fish, current) : null;
    final windInfluence = fishUnlocked ? _windInfluence(fish, current) : null;
    final rainInfluence = fishUnlocked ? _rainInfluence(fish, current) : null;
    final pressureInfluence = fishUnlocked
        ? _pressureInfluence(fish, current)
        : null;
    final astroInfluence = fishUnlocked
        ? _astroInfluence(fish, _selectedIndex.toDouble())
        : null;

    final nowIndex = _nowIndex;
    final days = _buildDays();

    return LayoutBuilder(
      builder: (context, constraints) {
        final gestureWidth = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (details) {
            _updateSelection(details.localPosition.dx, gestureWidth);
          },
          onTapUp: (details) {
            _updateSelection(details.localPosition.dx, gestureWidth);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeaderCard(
                timeLabel: timeLabel,
                dayLabel: dayLabel,
                tempC: current.temp.round(),
                condition: conditionLabel,
                humidity: current.humidity.round(),
                pressure: current.pressure.round(),
                icon: _conditionIcon(conditionLabel, _selectedIndex),
              ),
              const SizedBox(height: 12),
              _DaySelector(
                days: days,
                selectedIndex: widget.selectedDayIndex,
                onTap: widget.onDayChanged,
              ),
              const SizedBox(height: 12),
              _FishSelector(selectedId: _selectedFishId, onSelect: _selectFish),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _ActivityCard(
                  series: activitySeries,
                  fishSeries: fishUnlocked ? fishSeries : null,
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  fishSelected: fishSelected,
                  fishUnlocked: fishUnlocked,
                  fishLabel: fish?.label,
                  fishColor: primary,
                  score: current.activity.round(),
                  fishScore: fishSelected
                      ? _fishScore(fish, current).round()
                      : null,
                  factors: _activityFactors(current),
                  onUnlock: _unlockFish,
                  progress: _chartAnim.value,
                ),
              ),
              if (fishUnlocked) ...[
                const SizedBox(height: 12),
                _StrategyCard(
                  fishLabel: fish.label,
                  fishColor: fish.color,
                  text: fish.description,
                ),
              ],
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _MetricCard(
                  title: 'Temperatura',
                  value: '${current.temp.round()}°C',
                  icon: Icons.thermostat,
                  accent: _accentAmber,
                  series: tempSeries,
                  overlaySeries: tempInfluenceSeries,
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  fishInfluence: tempInfluence,
                  fishColor: primary,
                  fishSelected: fishUnlocked,
                  footer: fishUnlocked ? fish.advice['temp'] : null,
                  progress: _chartAnim.value,
                ),
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _MetricCard(
                  title: 'Wiatr',
                  value: '${current.wind.round()} m/s',
                  icon: Icons.air,
                  accent: AppColors.accentBlue,
                  series: windSeries,
                  overlaySeries: windInfluenceSeries,
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  fishInfluence: windInfluence,
                  fishColor: primary,
                  fishSelected: fishUnlocked,
                  extra: _windDirectionPill(current.windDirDeg),
                  footer: fishUnlocked ? fish.advice['wind'] : null,
                  progress: _chartAnim.value,
                ),
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _MetricCard(
                  title: 'Szansa opadu',
                  value: '${current.rain.round()}%',
                  icon: Icons.water_drop,
                  accent: AppColors.primary,
                  series: rainSeries,
                  overlaySeries: rainInfluenceSeries,
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  fishInfluence: rainInfluence,
                  fishColor: primary,
                  fishSelected: fishUnlocked,
                  seriesMin: 0,
                  seriesMax: 100,
                  forcePercentAxis: true,
                  extra: Text(
                    _rainAmountLabel(current.rainMm),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  footer: fishUnlocked ? fish.advice['rain'] : null,
                  progress: _chartAnim.value,
                ),
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _MetricCard(
                  title: 'Ciśnienie',
                  value: '${current.pressure.round()} hPa',
                  icon: Icons.speed,
                  accent: _accentGreen,
                  series: pressureSeries,
                  overlaySeries: pressureInfluenceSeries,
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  fishInfluence: pressureInfluence,
                  fishColor: primary,
                  fishSelected: fishUnlocked,
                  footer: fishUnlocked ? fish.advice['pressure'] : null,
                  progress: _chartAnim.value,
                ),
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _chartAnim,
                builder: (context, _) => _CelestialCard(
                  selectedIndex: _selectedIndex,
                  nowIndex: nowIndex,
                  sun: widget.data.sun,
                  moon: widget.data.moon,
                  fishInfluence: astroInfluence,
                  fishInfluenceSeries: astroInfluenceSeries,
                  fishColor: primary,
                  fishSelected: fishUnlocked,
                  footer: fishUnlocked ? fish.advice['astro'] : null,
                  progress: _chartAnim.value,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  String _dayLabel(int index) {
    final date = DateTime.now().add(Duration(days: index));
    final months = [
      'Sty',
      'Lut',
      'Mar',
      'Kwi',
      'Maj',
      'Cze',
      'Lip',
      'Sie',
      'Wrz',
      'Paź',
      'Lis',
      'Gru',
    ];
    final month = months[date.month - 1];
    return '${date.day} $month';
  }

  List<_DayChip> _buildDays() {
    return List.generate(6, (i) {
      final date = DateTime.now().add(Duration(days: i));
      return _DayChip(
        i == 0
            ? 'DZI'
            : i == 1
            ? 'JUT'
            : _weekdayShort(date.weekday),
        '${date.day}',
      );
    });
  }

  String _weekdayShort(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'PON';
      case DateTime.tuesday:
        return 'WT';
      case DateTime.wednesday:
        return 'ŚRO';
      case DateTime.thursday:
        return 'CZW';
      case DateTime.friday:
        return 'PIĄ';
      case DateTime.saturday:
        return 'SOB';
      case DateTime.sunday:
        return 'NIE';
    }
    return 'DZI';
  }

  String _timeLabel(int hour) => hour < 10 ? '0$hour:00' : '$hour:00';

  double _parseHour(String value) {
    final parts = value.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return hour + minute / 60.0;
  }

  String _conditionLabel(_HourPoint p) {
    if (p.rain >= 30) return 'Deszcz';
    if (p.rain >= 10) return 'Przelotne opady';
    if (p.isDay) return 'Słonecznie';
    return 'Bezchmurnie';
  }

  String _rainAmountLabel(double mm) {
    if (mm <= 0) return 'brak mm';
    if (mm < 0.1) return 'śladowo';
    return '${mm.toStringAsFixed(1)} mm';
  }

  IconData _conditionIcon(String label, int hour) {
    if (label.contains('Deszcz')) return Icons.cloudy_snowing;
    if (label.contains('opady')) return Icons.cloud;
    if (hour >= 6 && hour <= 20) return Icons.wb_sunny_rounded;
    return Icons.nightlight_round;
  }

  double _windToDeg(double fromDeg) => (fromDeg + 180) % 360;

  Widget _windDirectionPill(double degFrom) {
    final degTo = _windToDeg(degFrom);
    final dir = _windDirLabel(degTo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.rotate(
            angle: (degTo % 360) * math.pi / 180,
            child: const Icon(
              Icons.navigation,
              size: 12,
              color: Colors.white70,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            dir,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _windDirLabel(double deg) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[((deg / 45).round()) % 8];
  }

  double _fishScore(_FishProfile fish, _HourPoint p) {
    final temp = _rangeScore(p.temp, fish.tempMin, fish.tempMax);
    final wind = _rangeScore(p.wind, fish.windMin, fish.windMax);
    final pressure = _rangeScore(
      p.pressure,
      fish.pressureMin,
      fish.pressureMax,
    );
    final rainPenalty = p.rain > fish.rainMax ? (p.rain - fish.rainMax) * 2 : 0;
    final base = (temp + wind + pressure) / 3;
    return (base - rainPenalty).clamp(0, 100);
  }

  double _tempInfluence(_FishProfile fish, _HourPoint p) =>
      _rangeScore(p.temp, fish.tempMin, fish.tempMax);
  double _windInfluence(_FishProfile fish, _HourPoint p) =>
      _rangeScore(p.wind, fish.windMin, fish.windMax);
  double _pressureInfluence(_FishProfile fish, _HourPoint p) =>
      _rangeScore(p.pressure, fish.pressureMin, fish.pressureMax);
  double _rainInfluence(_FishProfile fish, _HourPoint p) =>
      (100 - (p.rain * 6)).clamp(0, 100);
  double _astroInfluence(_FishProfile fish, double hour) {
    final isNight = hour < 6 || hour > 20;
    if (fish.prefersNight) return isNight ? 90 : 40;
    return isNight ? 50 : 75;
  }

  double _rangeScore(double value, double min, double max) {
    if (value >= min && value <= max) return 95;
    if (value < min) return (95 - (min - value) * 5).clamp(0, 95);
    return (95 - (value - max) * 5).clamp(0, 95);
  }
}

class _HeaderCard extends StatelessWidget {
  final String timeLabel;
  final String dayLabel;
  final int tempC;
  final String condition;
  final int humidity;
  final int pressure;
  final IconData icon;

  const _HeaderCard({
    required this.timeLabel,
    required this.dayLabel,
    required this.tempC,
    required this.condition,
    required this.humidity,
    required this.pressure,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1121),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      timeLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Dzisiaj, $dayLabel',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD1D5DB),
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '$tempC°',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(width: 1, height: 20, color: Colors.white10),
                  const SizedBox(width: 12),
                  Text(
                    condition,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD1D5DB),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _StatTiny(icon: Icons.water_drop, value: '$humidity%'),
                  const SizedBox(width: 10),
                  _StatTiny(icon: Icons.speed, value: '$pressure hPa'),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Icon(icon, size: 28, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _StatTiny extends StatelessWidget {
  final IconData icon;
  final String value;

  const _StatTiny({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: const Color(0xFF94A3B8)),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFFE5E7EB),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _DayChip {
  final String label;
  final String day;
  const _DayChip(this.label, this.day);
}

class _DaySelector extends StatelessWidget {
  final List<_DayChip> days;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _DaySelector({
    required this.days,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final day = days[index];
          final selected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onTap(index),
            child: Container(
              width: 56,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF1F2B48) : Colors.white10,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.5)
                      : Colors.white10,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    day.label,
                    style: TextStyle(
                      fontSize: 10,
                      color: selected
                          ? AppColors.primary
                          : const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.day,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected ? Colors.white : Colors.white38,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: days.length,
      ),
    );
  }
}

class _FishSelector extends StatelessWidget {
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const _FishSelector({required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final fishes = _fishProfiles.values.toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'WYBIERZ GATUNEK',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: fishes
              .map((fish) {
                final selected = fish.id == selectedId;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onSelect(fish.id),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF1F2B48)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? fish.color.withValues(alpha: 0.7)
                              : Colors.white10,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: fish.color.withValues(alpha: 0.2),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        fish.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? fish.color
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ),
                );
              })
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final List<double> series;
  final List<double>? fishSeries;
  final int selectedIndex;
  final int? nowIndex;
  final bool fishSelected;
  final bool fishUnlocked;
  final String? fishLabel;
  final Color fishColor;
  final int score;
  final int? fishScore;
  final List<_ActivityFactor> factors;
  final VoidCallback onUnlock;
  final double progress;

  const _ActivityCard({
    required this.series,
    required this.fishSeries,
    required this.selectedIndex,
    required this.nowIndex,
    required this.fishSelected,
    required this.fishUnlocked,
    required this.fishLabel,
    required this.fishColor,
    required this.score,
    required this.fishScore,
    required this.factors,
    required this.onUnlock,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.ssid_chart,
                        color: _accentGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Aktywność brań',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  _ForecastChanceRing(score: score),
                ],
              ),
              const SizedBox(height: 12),
              _ActivityFactorsStrip(factors: factors),
              if (fishSelected && fishUnlocked && fishScore != null) ...[
                const SizedBox(height: 8),
                _Badge(value: '$fishLabel: $fishScore%', color: fishColor),
              ],
              const SizedBox(height: 14),
              _ChartFrame(
                height: 120,
                series: series,
                overlaySeries: fishUnlocked ? fishSeries : null,
                lineColor: _accentGreen,
                overlayColor: fishColor,
                selectedIndex: selectedIndex,
                nowIndex: nowIndex,
                seriesMin: 0,
                seriesMax: 100,
                overlayMin: 0,
                overlayMax: 100,
                showPercentAxis: true,
                progress: progress,
              ),
              const SizedBox(height: 4),
              _TimeAxis(selectedIndex: selectedIndex),
            ],
          ),
          if (fishSelected && !fishUnlocked)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.35),
                    child: Center(
                      child: ElevatedButton.icon(
                        onPressed: onUnlock,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.lock, size: 14),
                        label: Text(
                          'Odblokuj dla: $fishLabel',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ForecastChanceRing extends StatelessWidget {
  final int score;

  const _ForecastChanceRing({required this.score});

  @override
  Widget build(BuildContext context) {
    final value = score.clamp(0, 100) / 100.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        final animatedScore = (animated * 100).round().clamp(0, 100);
        return SizedBox(
          width: 82,
          height: 82,
          child: CustomPaint(
            painter: _ForecastChanceRingPainter(value: animated),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$animatedScore%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'Szansa',
                    style: TextStyle(
                      color: Color(0xFFDBEAFE),
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ForecastChanceRingPainter extends CustomPainter {
  final double value;

  const _ForecastChanceRingPainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final progress = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFD8E6FF), Color(0xFFFFFFFF)],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0.0, 1.0),
      false,
      progress,
    );
    canvas.drawCircle(
      center,
      radius - 13,
      Paint()..color = Colors.white.withValues(alpha: 0.07),
    );
  }

  @override
  bool shouldRepaint(covariant _ForecastChanceRingPainter oldDelegate) =>
      oldDelegate.value != value;
}

class _ActivityFactorsStrip extends StatelessWidget {
  final List<_ActivityFactor> factors;

  const _ActivityFactorsStrip({required this.factors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1121).withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < factors.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: _ActivityFactorPill(factor: factors[i])),
                if (i + 1 < factors.length) ...[
                  const SizedBox(width: 8),
                  Expanded(child: _ActivityFactorPill(factor: factors[i + 1])),
                ] else
                  const Spacer(),
              ],
            ),
            if (i + 2 < factors.length) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ActivityFactorPill extends StatelessWidget {
  final _ActivityFactor factor;

  const _ActivityFactorPill({required this.factor});

  @override
  Widget build(BuildContext context) {
    final score = factor.score.clamp(0.0, 1.0);
    final color = score >= 0.72
        ? _accentGreen
        : score >= 0.45
        ? _accentAmber
        : const Color(0xFFEF4444);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                factor.label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.66),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  factor.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${(score * 100).round()}',
                style: TextStyle(
                  color: color.withValues(alpha: 0.95),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: score),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.10),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StrategyCard extends StatelessWidget {
  final String fishLabel;
  final Color fishColor;
  final String text;

  const _StrategyCard({
    required this.fishLabel,
    required this.fishColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [fishColor.withValues(alpha: 0.18), const Color(0xFF0B1121)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.star, size: 16, color: fishColor),
              const SizedBox(width: 6),
              Text(
                'Strategia: $fishLabel',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final List<double> series;
  final List<double>? overlaySeries;
  final int selectedIndex;
  final int? nowIndex;
  final double? fishInfluence;
  final Color fishColor;
  final bool fishSelected;
  final Widget? extra;
  final String? footer;
  final double progress;
  final double? seriesMin;
  final double? seriesMax;
  final bool forcePercentAxis;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    required this.series,
    required this.overlaySeries,
    required this.selectedIndex,
    required this.nowIndex,
    required this.fishInfluence,
    required this.fishColor,
    required this.fishSelected,
    this.extra,
    this.footer,
    required this.progress,
    this.seriesMin,
    this.seriesMax,
    this.forcePercentAxis = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(24),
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
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          color: Color(0xFFD1D5DB),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            value,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (extra != null) ...[
                            const SizedBox(width: 8),
                            extra!,
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              if (fishSelected)
                _Badge(
                  value: 'WPŁYW ${fishInfluence?.round() ?? 0}%',
                  color: fishColor,
                )
              else
                const _Badge(
                  value: 'WYBIERZ GATUNEK',
                  color: Color(0xFF64748B),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _ChartFrame(
            height: 110,
            series: series,
            overlaySeries: fishSelected ? overlaySeries : null,
            lineColor: accent,
            overlayColor: fishColor,
            selectedIndex: selectedIndex,
            nowIndex: nowIndex,
            overlayDashed: true,
            seriesMin: seriesMin,
            seriesMax: seriesMax,
            overlayMin: 0,
            overlayMax: 100,
            showPercentAxis: forcePercentAxis || fishSelected,
            progress: progress,
          ),
          const SizedBox(height: 4),
          _TimeAxis(selectedIndex: selectedIndex),
          if (footer != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1121).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Text(
                footer!,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CelestialCard extends StatelessWidget {
  final int selectedIndex;
  final int? nowIndex;
  final SunInfo sun;
  final MoonInfo moon;
  final double? fishInfluence;
  final List<double>? fishInfluenceSeries;
  final Color fishColor;
  final bool fishSelected;
  final String? footer;
  final double progress;

  const _CelestialCard({
    required this.selectedIndex,
    required this.nowIndex,
    required this.sun,
    required this.moon,
    required this.fishInfluence,
    required this.fishInfluenceSeries,
    required this.fishColor,
    required this.fishSelected,
    this.footer,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2B48),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.wb_sunny, size: 18, color: _accentAmber),
                  SizedBox(width: 8),
                  Text(
                    'CYKL DOBOWY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              if (fishSelected)
                _Badge(
                  value: 'WPŁYW ${fishInfluence?.round() ?? 0}%',
                  color: fishColor,
                )
              else
                const _Badge(
                  value: 'WYBIERZ GATUNEK',
                  color: Color(0xFF64748B),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AstroInfo(
                  title: 'Słońce',
                  color: _accentAmber,
                  sunrise: sun.sunrise,
                  sunset: sun.sunset,
                  dawn: sun.dawn,
                  dusk: sun.dusk,
                  length: '${sun.dayLengthHours.toStringAsFixed(1)} h',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AstroInfo(
                  title: 'Księżyc',
                  color: AppColors.primary,
                  sunrise: moon.rise,
                  sunset: moon.set,
                  dawn: '${moon.illuminationPct.toStringAsFixed(0)}%',
                  dusk: '${moon.ageDays.toStringAsFixed(1)} dni',
                  length: '${moon.phase.toStringAsFixed(0)}°',
                  isMoon: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final cursorX = (selectedIndex.clamp(0, 24) / 24) * width;
                return Stack(
                  children: [
                    CustomPaint(
                      size: Size(width, 140),
                      painter: _CelestialPainter(
                        selectedIndex: selectedIndex,
                        nowIndex: nowIndex,
                        sun: sun,
                        moon: moon,
                        fishSelected: fishSelected,
                        fishColor: fishColor,
                        influenceSeries: fishInfluenceSeries,
                        progress: progress,
                      ),
                    ),
                    Positioned(
                      left: cursorX - 18,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _timeLabelStatic(selectedIndex),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: _bg,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          _TimeAxis(selectedIndex: selectedIndex),
          if (footer != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1121).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Text(
                footer!,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AstroInfo extends StatelessWidget {
  final String title;
  final Color color;
  final String sunrise;
  final String sunset;
  final String dawn;
  final String dusk;
  final String length;
  final bool isMoon;

  const _AstroInfo({
    required this.title,
    required this.color,
    required this.sunrise,
    required this.sunset,
    required this.dawn,
    required this.dusk,
    required this.length,
    this.isMoon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1121).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: color),
              const SizedBox(width: 6),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const Spacer(),
              Text(
                length,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!isMoon) ...[
            _AstroRow(label: 'ŚWIT', value: dawn),
            _AstroRow(label: 'WSCHÓD', value: sunrise),
            _AstroRow(label: 'ZACHÓD', value: sunset),
            _AstroRow(label: 'ZM.ERZCH', value: dusk),
          ] else ...[
            _AstroRow(label: 'WSCHÓD', value: sunrise),
            _AstroRow(label: 'ZACHÓD', value: sunset),
            _AstroRow(label: 'OŚW.', value: dawn),
            _AstroRow(label: 'WIEK', value: dusk),
          ],
        ],
      ),
    );
  }
}

class _AstroRow extends StatelessWidget {
  final String label;
  final String value;

  const _AstroRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

String _timeLabelStatic(int hour) => hour < 10 ? '0$hour:00' : '$hour:00';

class _ChartFrame extends StatelessWidget {
  final double height;
  final List<double> series;
  final List<double>? overlaySeries;
  final Color lineColor;
  final Color overlayColor;
  final int selectedIndex;
  final int? nowIndex;
  final bool overlayDashed;
  final double? seriesMin;
  final double? seriesMax;
  final double? overlayMin;
  final double? overlayMax;
  final bool showPercentAxis;
  final double progress;

  const _ChartFrame({
    required this.height,
    required this.series,
    required this.overlaySeries,
    required this.lineColor,
    required this.overlayColor,
    required this.selectedIndex,
    required this.nowIndex,
    this.overlayDashed = false,
    this.seriesMin,
    this.seriesMax,
    this.overlayMin,
    this.overlayMax,
    this.showPercentAxis = false,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxIndex = math.max(0, series.length - 1);
        final cursorX = maxIndex == 0
            ? 0.0
            : (selectedIndex / maxIndex) * width;
        final showAxis = showPercentAxis;

        return Stack(
          children: [
            SizedBox(
              height: height,
              width: width,
              child: CustomPaint(
                painter: _LineSeriesPainter(
                  series: series,
                  overlay: overlaySeries,
                  lineColor: lineColor,
                  overlayColor: overlayColor,
                  selectedIndex: selectedIndex,
                  nowIndex: nowIndex,
                  overlayDashed: overlayDashed,
                  seriesMin: seriesMin,
                  seriesMax: seriesMax,
                  overlayMin: overlayMin,
                  overlayMax: overlayMax,
                  progress: progress,
                ),
              ),
            ),
            Positioned(
              left: cursorX - 18,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _timeLabelStatic(selectedIndex),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: _bg,
                  ),
                ),
              ),
            ),
            if (showAxis) ...[
              const Positioned(
                left: 4,
                top: 2,
                child: Text(
                  '100',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white54,
                  ),
                ),
              ),
              Positioned(
                left: 4,
                bottom: 2,
                child: Text(
                  '0',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TimeAxis extends StatelessWidget {
  final int selectedIndex;

  const _TimeAxis({required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    const hours = [0, 6, 12, 18, 24];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: hours
          .map((h) {
            final active = selectedIndex == h;
            return AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? Colors.white : Colors.white30,
              ),
              child: Text(h < 10 ? '0$h:00' : '$h:00'),
            );
          })
          .toList(growable: false),
    );
  }
}

class _Badge extends StatelessWidget {
  final String value;
  final Color color;

  const _Badge({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 10),
        ],
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _LineSeriesPainter extends CustomPainter {
  final List<double> series;
  final List<double>? overlay;
  final Color lineColor;
  final Color overlayColor;
  final int selectedIndex;
  final int? nowIndex;
  final bool overlayDashed;
  final double? seriesMin;
  final double? seriesMax;
  final double? overlayMin;
  final double? overlayMax;
  final double progress;

  _LineSeriesPainter({
    required this.series,
    required this.overlay,
    required this.lineColor,
    required this.overlayColor,
    required this.selectedIndex,
    required this.nowIndex,
    required this.overlayDashed,
    required this.seriesMin,
    required this.seriesMax,
    required this.overlayMin,
    required this.overlayMax,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;
    final maxIndex = math.max(1, series.length - 1);
    final width = size.width;
    final height = size.height;
    final min = seriesMin ?? series.reduce(math.min);
    final max = seriesMax ?? series.reduce(math.max);
    final span = (max - min).abs() < 0.01 ? 1.0 : max - min;

    final step = width / maxIndex;
    final path = _smoothPath(series, step, height, min, span, progress);

    final fillPath = Path.from(path)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.35),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, width, height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, linePaint);

    if (overlay != null && overlay!.isNotEmpty) {
      final overlayMinVal = overlayMin ?? overlay!.reduce(math.min);
      final overlayMaxVal = overlayMax ?? overlay!.reduce(math.max);
      final overlaySpan = (overlayMaxVal - overlayMinVal).abs() < 0.01
          ? 1.0
          : overlayMaxVal - overlayMinVal;
      final overlayPath = _smoothPath(
        overlay!,
        step,
        height,
        overlayMinVal,
        overlaySpan,
        progress,
      );
      final overlayPaint = Paint()
        ..color = overlayColor.withValues(alpha: 0.9)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke;

      if (overlayDashed) {
        for (final metric in overlayPath.computeMetrics()) {
          for (double i = 0; i < metric.length; i += 8) {
            final extract = metric.extractPath(i, i + 4);
            canvas.drawPath(extract, overlayPaint);
          }
        }
      } else {
        canvas.drawPath(overlayPath, overlayPaint);
      }
    }

    final cursorX = (selectedIndex.clamp(0, maxIndex) / maxIndex) * width;
    final cursorPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(cursorX, 0), Offset(cursorX, height), cursorPaint);
    canvas.drawCircle(
      Offset(cursorX, height - 4),
      3,
      Paint()..color = Colors.white,
    );

    if (nowIndex != null) {
      final nowX = (nowIndex!.clamp(0, maxIndex) / maxIndex) * width;
      final nowPaint = Paint()
        ..color = _accentGreen
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(nowX, 0), Offset(nowX, height), nowPaint);
    }
  }

  double _mapY(double value, double min, double span, double height) {
    final normalized = (value - min) / span;
    final target = height - (normalized * (height - 10)) - 6;
    final base = height - 6;
    return base - (base - target) * progress;
  }

  Path _smoothPath(
    List<double> values,
    double step,
    double height,
    double min,
    double span,
    double progress,
  ) {
    final path = Path();
    if (values.isEmpty) return path;
    double prevX = 0;
    double prevY = _mapY(values.first, min, span, height);
    path.moveTo(prevX, prevY);
    for (int i = 1; i < values.length; i++) {
      final x = i * step;
      final y = _mapY(values[i], min, span, height);
      final controlX = (prevX + x) / 2;
      path.quadraticBezierTo(controlX, prevY, x, y);
      prevX = x;
      prevY = y;
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _LineSeriesPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.overlay != overlay ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.nowIndex != nowIndex ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.overlayColor != overlayColor ||
        oldDelegate.seriesMin != seriesMin ||
        oldDelegate.seriesMax != seriesMax ||
        oldDelegate.overlayMin != overlayMin ||
        oldDelegate.overlayMax != overlayMax ||
        oldDelegate.progress != progress;
  }
}

class _CelestialPainter extends CustomPainter {
  final int selectedIndex;
  final int? nowIndex;
  final SunInfo sun;
  final MoonInfo moon;
  final bool fishSelected;
  final Color fishColor;
  final List<double>? influenceSeries;
  final double progress;

  _CelestialPainter({
    required this.selectedIndex,
    required this.nowIndex,
    required this.sun,
    required this.moon,
    required this.fishSelected,
    required this.fishColor,
    required this.influenceSeries,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final horizon = height - 26;

    final axisPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, horizon), Offset(width, horizon), axisPaint);

    final sunrise = _parseHour(sun.sunrise);
    final sunset = _parseHour(sun.sunset);

    final sunStartX = (sunrise / 24) * width;
    final sunEndX = (sunset / 24) * width;

    final sunPath = Path();
    sunPath.moveTo(sunStartX, horizon);
    sunPath.quadraticBezierTo(
      (sunStartX + sunEndX) / 2,
      height * 0.05,
      sunEndX,
      horizon,
    );
    _drawDashed(
      canvas,
      sunPath,
      Paint()
        ..color = _accentAmber.withValues(alpha: 0.5 * progress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
      dash: 6,
      gap: 6,
    );

    final moonRise = _parseHour(moon.rise);
    final moonSet = _parseHour(moon.set);
    final crossesMidnight = moonSet <= moonRise;
    final moonStartX = (moonRise / 24) * width;
    final moonEndXRaw = (moonSet / 24) * width;
    final moonArcHeight = height * 0.2;

    if (crossesMidnight) {
      final pathLate = Path()
        ..moveTo(moonStartX, horizon)
        ..quadraticBezierTo(
          (moonStartX + width) / 2,
          moonArcHeight,
          width,
          horizon,
        );
      _drawDashed(
        canvas,
        pathLate,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.45 * progress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        dash: 4,
        gap: 6,
      );

      final pathEarly = Path()
        ..moveTo(0, horizon)
        ..quadraticBezierTo(
          moonEndXRaw / 2,
          moonArcHeight,
          moonEndXRaw,
          horizon,
        );
      _drawDashed(
        canvas,
        pathEarly,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.45 * progress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        dash: 4,
        gap: 6,
      );
    } else {
      final moonPath = Path()
        ..moveTo(moonStartX, horizon)
        ..quadraticBezierTo(
          (moonStartX + moonEndXRaw) / 2,
          moonArcHeight,
          moonEndXRaw,
          horizon,
        );
      _drawDashed(
        canvas,
        moonPath,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.45 * progress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        dash: 4,
        gap: 6,
      );
    }

    if (selectedIndex >= sunrise && selectedIndex <= sunset) {
      final t = (selectedIndex - sunrise) / (sunset - sunrise);
      final sunPos = _quadBezierPos(
        t,
        Offset(sunStartX, horizon),
        Offset((sunStartX + sunEndX) / 2, height * 0.05),
        Offset(sunEndX, horizon),
      );
      final animPos = Offset(
        sunPos.dx,
        horizon - (horizon - sunPos.dy) * progress,
      );
      canvas.drawCircle(
        animPos,
        12,
        Paint()..color = _accentAmber.withValues(alpha: 0.25),
      );
      canvas.drawCircle(animPos, 6, Paint()..color = _accentAmber);
    }

    if (selectedIndex <= moonSet || selectedIndex >= moonRise) {
      final span = crossesMidnight
          ? (24 - moonRise) + moonSet
          : (moonSet - moonRise).abs();
      final adjusted = crossesMidnight
          ? (selectedIndex < moonRise
                ? selectedIndex + 24
                : selectedIndex.toDouble())
          : selectedIndex.toDouble();
      final t = span == 0
          ? 0.0
          : ((adjusted - moonRise) / span).clamp(0.0, 1.0);
      final moonEndX = crossesMidnight ? moonEndXRaw + width : moonEndXRaw;
      final moonPos = _quadBezierPos(
        t,
        Offset(moonStartX, horizon),
        Offset((moonStartX + moonEndX) / 2, moonArcHeight),
        Offset(moonEndX, horizon),
      );
      final animPos = Offset(
        moonPos.dx % width,
        horizon - (horizon - moonPos.dy) * progress,
      );
      canvas.drawCircle(
        animPos,
        11,
        Paint()..color = AppColors.primary.withValues(alpha: 0.28),
      );
      canvas.drawCircle(animPos, 5, Paint()..color = AppColors.primary);
    }

    final cursorX = (selectedIndex.clamp(0, 24) / 24) * width;
    canvas.drawLine(
      Offset(cursorX, 0),
      Offset(cursorX, horizon),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = 1,
    );

    if (nowIndex != null) {
      final nowX = (nowIndex!.clamp(0, 24) / 24) * width;
      canvas.drawLine(
        Offset(nowX, 0),
        Offset(nowX, horizon),
        Paint()
          ..color = _accentGreen
          ..strokeWidth = 1,
      );
    }

    if (fishSelected && influenceSeries != null) {
      final wavePaint = Paint()
        ..color = fishColor.withValues(alpha: 0.6)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;
      final wavePath = Path();
      final step = width / 24;
      final minVal = influenceSeries!.reduce(math.min);
      final maxVal = influenceSeries!.reduce(math.max);
      final span = (maxVal - minVal).abs() < 0.01 ? 1.0 : maxVal - minVal;
      for (int i = 0; i < influenceSeries!.length; i++) {
        final x = i * step;
        final yRaw = horizon - ((influenceSeries![i] - minVal) / span) * 60;
        final y = horizon - (horizon - yRaw) * progress;
        if (i == 0) {
          wavePath.moveTo(x, y);
        } else {
          wavePath.lineTo(x, y);
        }
      }
      for (final metric in wavePath.computeMetrics()) {
        for (double i = 0; i < metric.length; i += 8) {
          canvas.drawPath(metric.extractPath(i, i + 4), wavePaint);
        }
      }
    }
  }

  Offset _quadBezierPos(double t, Offset p0, Offset p1, Offset p2) {
    final x =
        (1 - t) * (1 - t) * p0.dx + 2 * (1 - t) * t * p1.dx + t * t * p2.dx;
    final y =
        (1 - t) * (1 - t) * p0.dy + 2 * (1 - t) * t * p1.dy + t * t * p2.dy;
    return Offset(x, y);
  }

  void _drawDashed(
    Canvas canvas,
    Path path,
    Paint paint, {
    double dash = 6,
    double gap = 6,
  }) {
    for (final metric in path.computeMetrics()) {
      for (double i = 0; i < metric.length; i += dash + gap) {
        final extract = metric.extractPath(i, i + dash);
        canvas.drawPath(extract, paint);
      }
    }
  }

  double _parseHour(String value) {
    final parts = value.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return hour + minute / 60.0;
  }

  @override
  bool shouldRepaint(covariant _CelestialPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.nowIndex != nowIndex ||
        oldDelegate.sun != sun ||
        oldDelegate.moon != moon ||
        oldDelegate.fishSelected != fishSelected ||
        oldDelegate.influenceSeries != influenceSeries ||
        oldDelegate.progress != progress;
  }
}

class _HourPoint {
  final double hour;
  final double temp;
  final double wind;
  final double rain;
  final double rainMm;
  final double pressure;
  final double humidity;
  final double activity;
  final double windDirDeg;

  const _HourPoint({
    required this.hour,
    required this.temp,
    required this.wind,
    required this.rain,
    required this.rainMm,
    required this.pressure,
    required this.humidity,
    required this.activity,
    required this.windDirDeg,
  });

  bool get isDay => hour >= 6 && hour <= 20;
}

class _ActivityFactor {
  final String label;
  final String value;
  final double score;

  const _ActivityFactor({
    required this.label,
    required this.value,
    required this.score,
  });
}

class _FishProfile {
  final String id;
  final String label;
  final Color color;
  final String description;
  final Map<String, String> advice;
  final double tempMin;
  final double tempMax;
  final double windMin;
  final double windMax;
  final double pressureMin;
  final double pressureMax;
  final double rainMax;
  final bool prefersNight;

  const _FishProfile({
    required this.id,
    required this.label,
    required this.color,
    required this.description,
    required this.advice,
    required this.tempMin,
    required this.tempMax,
    required this.windMin,
    required this.windMax,
    required this.pressureMin,
    required this.pressureMax,
    required this.rainMax,
    required this.prefersNight,
  });
}

const _fishProfiles = <String, _FishProfile>{
  'pike': _FishProfile(
    id: 'pike',
    label: 'Szczupak',
    color: _accentGreen,
    description:
        'Szczupak lubi umiarkowane warunki: pochmurne dni i lekki wiatr.',
    advice: {
      'temp': 'Optimum 10–14°C. Przy wyższych temperaturach schodzi głębiej.',
      'wind': 'Lekka fala maskuje obecność drapieżnika.',
      'pressure': 'Stabilne ciśnienie sprzyja braniom.',
      'rain': 'Deszcz natlenia wodę i pobudza aktywność.',
      'astro': 'Najlepszy świt i zmierzch, unika ostrego słońca.',
    },
    tempMin: 10,
    tempMax: 18,
    windMin: 4,
    windMax: 18,
    pressureMin: 1006,
    pressureMax: 1016,
    rainMax: 30,
    prefersNight: false,
  ),
  'zander': _FishProfile(
    id: 'zander',
    label: 'Sandacz',
    color: _accentPurple,
    description: 'Sandacz to drapieżnik zmierzchowy, lubi mętną wodę i noc.',
    advice: {
      'temp': 'Lubi umiarkowane ciepło i natlenioną wodę.',
      'wind': 'Silniejszy wiatr natlenia wodę i pobudza żer.',
      'pressure': 'Wymaga stabilizacji ciśnienia.',
      'rain': 'Burze i ulewy często wywołują aktywność.',
      'astro': 'Król nocy – najlepiej po zmierzchu.',
    },
    tempMin: 12,
    tempMax: 20,
    windMin: 6,
    windMax: 20,
    pressureMin: 1008,
    pressureMax: 1016,
    rainMax: 40,
    prefersNight: true,
  ),
  'carp': _FishProfile(
    id: 'carp',
    label: 'Karp',
    color: _accentAmber,
    description: 'Karp jest ciepłolubny i żeruje intensywnie w cieple.',
    advice: {
      'temp': 'Im cieplej (do 25°C), tym lepiej żeruje.',
      'wind': 'Ciepły wiatr spychający pokarm to pewniak.',
      'pressure': 'Lubi powolne spadki przed burzą.',
      'rain': 'Ciepły letni deszcz poprawia żer.',
      'astro': 'Fazy księżyca mają mniejszy wpływ.',
    },
    tempMin: 16,
    tempMax: 26,
    windMin: 2,
    windMax: 12,
    pressureMin: 1004,
    pressureMax: 1014,
    rainMax: 25,
    prefersNight: false,
  ),
};
