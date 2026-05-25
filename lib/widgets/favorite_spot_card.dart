import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/forecast.dart';
import '../ui/app_theme.dart';
import '../widgets/line_chart_simple.dart';

class FavoriteSpotCard extends StatefulWidget {
  final ForecastData forecast;
  final String spotName;
  final double spotLat;
  final double spotLng;
  final int fishCaught;

  final VoidCallback onOpenMap;
  final VoidCallback onOpenForecast;
  final VoidCallback onOpenCommunity;
  final VoidCallback? onRemove;

  const FavoriteSpotCard({
    super.key,
    required this.forecast,
    required this.spotName,
    required this.spotLat,
    required this.spotLng,
    required this.fishCaught,
    required this.onOpenMap,
    required this.onOpenForecast,
    required this.onOpenCommunity,
    this.onRemove,
  });

  @override
  State<FavoriteSpotCard> createState() => _FavoriteSpotCardState();
}

class _FavoriteSpotCardState extends State<FavoriteSpotCard> {
  int _dayOffset = 0;
  final Map<int, ForecastData> _cache = {};
  int _selectedHour = _clampHomeHour(DateTime.now().hour);
  bool _pressed = false;

  static int _clampHomeHour(int hour) => hour.clamp(8, 20).toInt();

  static int _hourInt(String hourLabel) {
    final parts = hourLabel.split(':');
    return int.tryParse(parts.first) ?? 0;
  }

  static String _hourShort(String hourLabel) {
    final hour = _hourInt(hourLabel);
    return hour < 10 ? '0$hour' : '$hour';
  }

  @override
  void initState() {
    super.initState();
    _cache[0] = widget.forecast;
  }

  @override
  void didUpdateWidget(covariant FavoriteSpotCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.forecast.spotId != widget.forecast.spotId ||
        oldWidget.forecast.dateIso != widget.forecast.dateIso) {
      _dayOffset = 0;
      _cache
        ..clear()
        ..[0] = widget.forecast;
    } else {
      _cache[0] = widget.forecast;
    }
  }

  @override
  Widget build(BuildContext context) {
    final chrome = context.chrome;
    final f = _cache[_dayOffset] ?? widget.forecast;
    final filtered = f.hourly
        .where((h) {
          final hour = _hourInt(h.hour);
          return hour >= 8 && hour <= 20;
        })
        .toList(growable: false);
    final hourValues = filtered
        .map((h) => _homeActivityScore(h, f.sun))
        .toList(growable: false);
    final hourLabels = filtered.map((h) => h.hour).toList(growable: false);
    final selectedHourValue = _clampHomeHour(_selectedHour);
    final selectedIndex = filtered.isEmpty
        ? 0
        : math.max(
            0,
            filtered.indexWhere((h) => _hourInt(h.hour) == selectedHourValue),
          );
    final selectedHour = filtered.isEmpty ? null : filtered[selectedIndex];
    final selectedHourLabel =
        selectedHour?.hour ??
        '${selectedHourValue.toString().padLeft(2, '0')}:00';
    final actualHour = DateTime.now().hour;
    final isNow = _dayOffset == 0 && selectedHourValue == actualHour;
    final temp = selectedHour?.tempC ?? f.weatherNow.tempC.toDouble();
    final conditionKey = _conditionFor(
      f.weatherNow.description,
      selectedHour?.rainProb ?? 0,
      selectedHourValue,
    );
    final selectedScore = selectedHour == null
        ? f.dayScore
        : _homeActivityScore(selectedHour, f.sun);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onOpenForecast,
        onHighlightChanged: (value) {
          if (_pressed == value) return;
          setState(() => _pressed = value);
        },
        borderRadius: BorderRadius.circular(40),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          scale: _pressed ? 1.018 : 1,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  chrome.favoriteSpotOuterStart.withValues(alpha: 0.72),
                  chrome.favoriteSpotOuterEnd.withValues(alpha: 0.64),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: chrome.favoriteSpotShadow.withValues(
                    alpha: _pressed ? 0.42 : 0.35,
                  ),
                  blurRadius: _pressed ? 30 : 24,
                  offset: Offset(0, _pressed ? 16 : 12),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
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
                            widget.spotName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isNow
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white.withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isNow
                                    ? 'Aktualna godzina'
                                    : 'Prognoza na $selectedHourLabel',
                                style: const TextStyle(
                                  color: Color(0xFFE0EAFF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.onRemove != null)
                      _SquareActionButton(
                        icon: Icons.delete_outline,
                        onTap: widget.onRemove!,
                      ),
                    const SizedBox(width: 8),
                    _SquareActionButton(
                      icon: Icons.map_outlined,
                      onTap: widget.onOpenMap,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7AA4FF), Color(0xFF6B95FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _weatherIcon(conditionKey),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${temp.toStringAsFixed(0)}°',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _weatherLabel(conditionKey),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const SizedBox(height: 18),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ChanceRing(score: selectedScore),
                              const SizedBox(height: 17),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'Przesuń, by sprawdzić',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SimpleLineChart(
                        values: hourValues,
                        labels: hourLabels,
                        selectedIndex: selectedIndex,
                        height: 110,
                        maxValueOverride: 100,
                        lineColor: Colors.white.withValues(alpha: 0.9),
                        fillColor: Colors.white.withValues(alpha: 0.35),
                        tooltipBackground: const Color(0xFF0B1121),
                        tooltipBorderColor: Colors.white.withValues(
                          alpha: 0.12,
                        ),
                        tooltipTextColor: Colors.white,
                        markerColor: Colors.white,
                        markerBorderColor: Colors.black.withValues(alpha: 0.35),
                        markerRadius: 5,
                        markerBorderWidth: 1,
                        showLabels: false,
                        onSelect: (index) {
                          if (filtered.isEmpty) return;
                          setState(
                            () =>
                                _selectedHour = _hourInt(filtered[index].hour),
                          );
                        },
                        tooltipBuilder: (index) => hourLabels.isEmpty
                            ? ''
                            : '${_hourShort(hourLabels[index])}:00  ${hourValues[index]}%',
                      ),
                      const SizedBox(height: 6),
                      _HomeHourAxis(
                        hours: filtered.map((h) => _hourShort(h.hour)).toList(),
                        selectedHour: selectedHourValue,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _conditionFor(String description, int rainProb, int hourIndex) {
    final lower = description.toLowerCase();
    if (hourIndex < 6 || hourIndex >= 20) return 'moon';
    if (lower.contains('burz') || lower.contains('storm')) return 'storm';
    if (rainProb >= 50 || lower.contains('deszcz')) return 'rain';
    if (lower.contains('pochm') || lower.contains('chmur')) return 'cloud';
    return 'sun';
  }

  String _weatherLabel(String key) {
    switch (key) {
      case 'sun':
        return 'Słonecznie';
      case 'cloud':
        return 'Pochmurno';
      case 'rain':
        return 'Deszczowo';
      case 'storm':
        return 'Burza';
      case 'moon':
        return 'Bezchmurna noc';
      default:
        return 'Pogodnie';
    }
  }

  int _homeActivityScore(ForecastHour hour, SunInfo sun) {
    final h = _hourInt(hour.hour);
    final dawn = _hourInt(sun.dawn);
    final dusk = _hourInt(sun.dusk);

    final timeScore = math.max(
      _rangeScore(h.toDouble(), dawn.toDouble(), (dawn + 2).toDouble()),
      _rangeScore(h.toDouble(), (dusk - 2).toDouble(), dusk.toDouble()),
    );
    final timeOfDayScore = timeScore > 0
        ? timeScore
        : h >= 10 && h <= 16
        ? 0.18
        : h >= 7 && h <= 21
        ? 0.42
        : 0.10;
    final tempScore = _rangeScore(hour.tempC, 12, 22);
    final pressureScore = _rangeScore(hour.pressureHpa.toDouble(), 1008, 1018);
    final windMs = hour.windKmh;
    final windScore = _rangeScore(windMs, 1.2, 5.5);
    final lightRainBonus = hour.rainMm > 0 && hour.rainMm <= 1.8 ? 0.04 : 0.0;
    final rainPenalty = hour.rainMm > 4 || hour.rainProb > 75 ? 0.28 : 0.0;
    final humidityScore = _rangeScore(hour.humidity.toDouble(), 55, 88);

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

  double _rangeScore(double value, double min, double max) {
    if (min > max) return _rangeScore(value, max, min);
    if (value >= min && value <= max) return 1.0;
    final edge = value < min ? min : max;
    final spread = math.max(1.0, (max - min) * 0.75);
    return (1.0 - ((value - edge).abs() / spread)).clamp(0.0, 1.0);
  }

  Widget _weatherIcon(String key) {
    IconData icon;
    Color color;
    switch (key) {
      case 'sun':
        icon = Icons.wb_sunny_rounded;
        color = const Color(0xFFFBBF24);
        break;
      case 'cloud':
        icon = Icons.cloud_rounded;
        color = const Color(0xFFE2E8F0);
        break;
      case 'rain':
        icon = Icons.cloudy_snowing;
        color = const Color(0xFFBFDBFE);
        break;
      case 'storm':
        icon = Icons.thunderstorm_rounded;
        color = const Color(0xFFC4B5FD);
        break;
      case 'moon':
        icon = Icons.nights_stay_rounded;
        color = const Color(0xFFE2E8F0);
        break;
      default:
        icon = Icons.wb_sunny_rounded;
        color = const Color(0xFFFBBF24);
    }
    return Icon(icon, size: 46, color: color);
  }
}

class _SquareActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SquareActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.chrome.favoriteSpotActionBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.chrome.favoriteSpotActionBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

class _HomeHourAxis extends StatelessWidget {
  final List<String> hours;
  final int selectedHour;

  const _HomeHourAxis({required this.hours, required this.selectedHour});

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: hours
          .map((h) {
            final hourInt = int.tryParse(h) ?? 0;
            final active = hourInt == selectedHour;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: active ? 25 : 18,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: active
                      ? Colors.white.withValues(alpha: 0.24)
                      : Colors.transparent,
                ),
              ),
              child: Text(
                h,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: active ? 1 : 0.58),
                  fontSize: active ? 9 : 8,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}

class _ChanceRing extends StatelessWidget {
  final int score;

  const _ChanceRing({required this.score});

  @override
  Widget build(BuildContext context) {
    final value = (score.clamp(0, 100)) / 100.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        final animatedScore = (animated * 100).round().clamp(0, 100);
        return SizedBox(
          width: 92,
          height: 92,
          child: CustomPaint(
            painter: _ChanceRingPainter(value: animated),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$animatedScore%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                    ),
                  ),
                  const Text(
                    'Szansa',
                    style: TextStyle(
                      color: Color(0xFFDBEAFE),
                      fontSize: 9,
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

class _ChanceRingPainter extends CustomPainter {
  final double value;

  const _ChanceRingPainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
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
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
  }

  @override
  bool shouldRepaint(covariant _ChanceRingPainter oldDelegate) =>
      oldDelegate.value != value;
}
