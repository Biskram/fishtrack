import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/forecast.dart';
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
  final VoidCallback onOpenStats;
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
    required this.onOpenStats,
    this.onRemove,
  });

  @override
  State<FavoriteSpotCard> createState() => _FavoriteSpotCardState();
}

class _FavoriteSpotCardState extends State<FavoriteSpotCard> {
  int _dayOffset = 0;
  final Map<int, ForecastData> _cache = {};
  int _selectedHour = _clampHomeHour(DateTime.now().hour);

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
    final f = _cache[_dayOffset] ?? widget.forecast;
    final filtered = f.hourly
        .where((h) {
          final hour = _hourInt(h.hour);
          return hour >= 8 && hour <= 20;
        })
        .toList(growable: false);
    final hourValues = filtered.map((h) => h.score).toList(growable: false);
    final hourLabels = filtered.map((h) => h.hour).toList(growable: false);
    final selectedHourValue = _clampHomeHour(_selectedHour);
    final selectedIndex = filtered.isEmpty
        ? 0
        : math.max(
            0,
            filtered.indexWhere(
              (h) => _hourInt(h.hour) == selectedHourValue,
            ),
          );
    final selectedHour = filtered.isEmpty ? null : filtered[selectedIndex];
    final selectedHourLabel = selectedHour?.hour ??
        '${selectedHourValue.toString().padLeft(2, '0')}:00';
    final actualHour = DateTime.now().hour;
    final isNow = _dayOffset == 0 && selectedHourValue == actualHour;
    final temp = selectedHour?.tempC ?? f.weatherNow.tempC.toDouble();
    final wind = selectedHour?.windKmh ?? f.weatherNow.windKmh;
    final pressure =
        selectedHour?.pressureHpa ?? f.weatherNow.pressureHpa.toDouble();
    final conditionKey =
        _conditionFor(f.weatherNow.description, selectedHour?.rainProb ?? 0,
            selectedHourValue);
    final avgScore = hourValues.isEmpty
        ? 0
        : (hourValues.reduce((a, b) => a + b) / hourValues.length).round();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onOpenForecast,
        onLongPress: widget.onOpenStats,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF5B8DEF),
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E3A8A).withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Column(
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
                                  Row(
                                    children: [
                                      _MiniMetric(
                                        asset: 'wiatr.png',
                                        value:
                                            '${wind.toStringAsFixed(0)} m/s',
                                      ),
                                      const SizedBox(width: 12),
                                      _MiniMetric(
                                        asset: 'barometr.png',
                                        value:
                                            '${pressure.toStringAsFixed(0)} hPa',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ChanceRing(score: avgScore),
                                const SizedBox(height: 6),
                                const Text(
                                  'Średnia aktywność brań',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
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
                          tooltipBorderColor:
                              Colors.white.withValues(alpha: 0.12),
                          tooltipTextColor: Colors.white,
                          markerColor: Colors.white,
                          markerBorderColor:
                              Colors.black.withValues(alpha: 0.35),
                          markerRadius: 5,
                          markerBorderWidth: 1,
                          showLabels: false,
                          onSelect: (index) {
                            if (filtered.isEmpty) return;
                            setState(
                              () => _selectedHour =
                                  _hourInt(filtered[index].hour),
                            );
                          },
                          onRelease: () {
                            final now = _clampHomeHour(DateTime.now().hour);
                            if (_selectedHour != now) {
                              setState(() => _selectedHour = now);
                            }
                          },
                          tooltipBuilder: (index) =>
                              hourLabels.isEmpty ? '' : hourLabels[index],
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
            ],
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

  const _SquareActionButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF1F2B48),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String asset;
  final String value;

  const _MiniMetric({
    required this.asset,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          asset,
          width: 14,
          height: 14,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HomeHourAxis extends StatelessWidget {
  final List<String> hours;
  final int selectedHour;

  const _HomeHourAxis({
    required this.hours,
    required this.selectedHour,
  });

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: hours.map((h) {
        final hourInt = int.tryParse(h) ?? 0;
        final active = hourInt == selectedHour;
        return AnimatedScale(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          scale: active ? 1.12 : 1.0,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            style: TextStyle(
              color: Colors.white.withValues(alpha: active ? 0.98 : 0.7),
              fontSize: active ? 11 : 9,
              fontWeight: active ? FontWeight.w800 : FontWeight.w700,
            ),
            child: Text(h),
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _ChanceRing extends StatelessWidget {
  final int score;

  const _ChanceRing({required this.score});

  @override
  Widget build(BuildContext context) {
    final value = (score.clamp(0, 100)) / 100.0;
    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${score.clamp(0, 100)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const Text(
                'Szansa',
                style: TextStyle(
                  color: Color(0xFFDBEAFE),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
