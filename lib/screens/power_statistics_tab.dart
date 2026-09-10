import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/database_helper.dart';

class PowerStatisticsTab extends StatefulWidget {
  const PowerStatisticsTab({super.key});

  @override
  State<PowerStatisticsTab> createState() => _PowerStatisticsTabState();
}

class _PowerStatisticsTabState extends State<PowerStatisticsTab> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _dbHelper.updateNotifier.addListener(_loadData);
  }

  @override
  void dispose() {
    _dbHelper.updateNotifier.removeListener(_loadData);
    super.dispose();
  }

  Future<void> _loadData() async {
    final history = await _dbHelper.getPlayerPowerHistory();
    if (mounted) {
      setState(() {
        _history = history;
        _isLoading = false;
      });
    }
  }

  /// One point per calendar day (the last recorded value that day), for
  /// days within the last [_windowDays] days that actually have data.
  static const int _windowDays = 30;

  List<Map<String, dynamic>> _dailySeries() {
    final cutoff = DateTime.now().subtract(const Duration(days: _windowDays));
    final byDay = <DateTime, Map<String, dynamic>>{};
    for (final row in _history) {
      final date = DateTime.tryParse(row['date'] as String? ?? '');
      if (date == null || date.isBefore(cutoff)) continue;
      final day = DateTime(date.year, date.month, date.day);
      byDay[day] = row; // _history is date-ascending, so this keeps the last
    }
    final days = byDay.keys.toList()..sort();
    return [
      for (final day in days)
        {'day': day, 'power': byDay[day]!['power'], 'result': byDay[day]!['result']},
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_history.length < 2) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Недостаточно данных для графика.\nНужно хотя бы пару матчей, где это поле есть в файле истории.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final daily = _dailySeries();
    if (daily.length < 2) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'За последний месяц недостаточно дней с данными для графика.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final values = daily
        .map((r) => (r['power'] as int).toDouble())
        .toList(growable: false);
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final current = values.last;
    final delta = current - values.first;
    final pad = (maxY - minY) * 0.1 + 1;
    final firstDay = daily.first['day'] as DateTime;
    final spanDays = (DateTime.now().difference(firstDay).inDays + 1).clamp(
      1,
      _windowDays,
    );

    final spots = <FlSpot>[
      for (int i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];

    return Column(
      children: [
        const SizedBox(height: 20),
        const Text(
          'Скрытая сила',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
          child: Text(
            'Неофициальное значение из бинарного файла истории игры — точный смысл '
            'не подтверждён разработчиками MLBB. Растёт или падает после каждого '
            'матча в зависимости от медали за игру. По дням за последние '
            '$spanDays ${_daysWord(spanDays)}.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _statTile('Сейчас', current.toInt().toString(), Colors.cyanAccent),
            _statTile(
              'Изменение',
              '${delta >= 0 ? '+' : ''}${delta.toInt()}',
              delta >= 0 ? Colors.greenAccent : Colors.redAccent,
            ),
            _statTile(
              'Мин / Макс',
              '${minY.toInt()} / ${maxY.toInt()}',
              Colors.white70,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 20, 20),
            child: LineChart(
              LineChartData(
                minY: minY - pad,
                maxY: maxY + pad,
                gridData: const FlGridData(drawVerticalLine: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
                      final idx = s.x.toInt();
                      final day = daily[idx]['day'] as DateTime;
                      final result = daily[idx]['result'] as String?;
                      final dateStr =
                          '${day.day.toString().padLeft(2, '0')}.${day.month.toString().padLeft(2, '0')}.${day.year}';
                      final resultStr = result == 'VICTORY'
                          ? 'победа'
                          : result == 'DEFEAT'
                              ? 'поражение'
                              : '';
                      return LineTooltipItem(
                        '${s.y.toInt()}\n$dateStr · $resultStr',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    color: Colors.cyanAccent,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.cyanAccent.withOpacity(0.15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _daysWord(int n) {
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 14) return 'дней';
    switch (n % 10) {
      case 1:
        return 'день';
      case 2:
      case 3:
      case 4:
        return 'дня';
      default:
        return 'дней';
    }
  }

  Widget _statTile(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
