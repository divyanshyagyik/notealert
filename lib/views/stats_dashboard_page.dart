import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/note_controller.dart';
import '../models/note_entry.dart';

class StatsDashboardPage extends StatelessWidget {
  const StatsDashboardPage({Key? key}) : super(key: key);

  static const _bgGradient = LinearGradient(
    colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NoteController>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F0C29),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          '📊 Your Stats',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: _bgGradient),
        child: Obx(() {
          final stats = controller.getStats();
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStreakAndMilestone(stats),
                const SizedBox(height: 20),
                _buildSummaryRow(stats),
                const SizedBox(height: 24),
                _sectionTitle('📈 Weekly Completion Rate'),
                const SizedBox(height: 12),
                _buildWeeklyLineChart(stats),
                const SizedBox(height: 24),
                _sectionTitle('🥧 Notes by Category'),
                const SizedBox(height: 12),
                _buildCategoryPieChart(stats),
                const SizedBox(height: 24),
                _sectionTitle('⚡ Response Speed by Category'),
                const SizedBox(height: 12),
                _buildResponseSpeedBar(stats, controller),
                const SizedBox(height: 32),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStreakAndMilestone(NoteStats stats) {
    final milestones = [10, 50, 100, 500];
    final nextMilestone = milestones.firstWhere(
      (m) => m > stats.completedNotes,
      orElse: () => 0,
    );

    return Row(
      children: [
        Expanded(
          child: _glassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 6),
                  Text(
                    '${stats.currentStreak}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Day Streak',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _glassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 6),
                  Text(
                    '${stats.completedNotes}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    nextMilestone > 0
                        ? 'Next: $nextMilestone'
                        : 'All milestones! 🎉',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(NoteStats stats) {
    final rate = (stats.completionRate * 100).toStringAsFixed(1);
    final speed =
        stats.avgResponseSpeedMinutes > 0
            ? '${stats.avgResponseSpeedMinutes.toStringAsFixed(0)} min'
            : '—';

    return Row(
      children: [
        _summaryChip(
          '✅',
          '${stats.completedNotes}',
          'Completed',
          const Color(0xFF10B981),
        ),
        const SizedBox(width: 8),
        _summaryChip(
          '⏳',
          '${stats.pendingNotes}',
          'Pending',
          const Color(0xFFF59E0B),
        ),
        const SizedBox(width: 8),
        _summaryChip('📊', '$rate%', 'Rate', const Color(0xFF7C3AED)),
        const SizedBox(width: 8),
        _summaryChip('⚡', speed, 'Avg Speed', const Color(0xFF3B82F6)),
      ],
    );
  }

  Widget _summaryChip(String emoji, String value, String label, Color color) {
    return Expanded(
      child: _glassCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeeklyLineChart(NoteStats stats) {
    final rates = stats.weeklyCompletionRates;
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final dayLabels = List.generate(
      7,
      (i) => days[(now.weekday - 1 - (6 - i)).abs() % 7],
    );

    return _glassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
        child: SizedBox(
          height: 160,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                getDrawingHorizontalLine:
                    (_) => FlLine(color: Colors.white10, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= dayLabels.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          dayLabels[i],
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
                    reservedSize: 24,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 0.5,
                    getTitlesWidget:
                        (v, _) => Text(
                          '${(v * 100).toInt()}%',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 9,
                          ),
                        ),
                    reservedSize: 32,
                  ),
                ),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              minY: 0,
              maxY: 1,
              lineBarsData: [
                LineChartBarData(
                  spots:
                      rates.asMap().entries.map((e) {
                        return FlSpot(e.key.toDouble(), e.value);
                      }).toList(),
                  isCurved: true,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF3B82F6)],
                  ),
                  barWidth: 3,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter:
                        (spot, _, __, ___) => FlDotCirclePainter(
                          radius: 4,
                          color: const Color(0xFF7C3AED),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF7C3AED).withOpacity(0.3),
                        const Color(0xFF7C3AED).withOpacity(0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryPieChart(NoteStats stats) {
    final catColors = [
      const Color(0xFF7C3AED),
      const Color(0xFF3B82F6),
      const Color(0xFF10B981),
      const Color(0xFFF59E0B),
      const Color(0xFFEF4444),
      const Color(0xFFEC4899),
    ];

    final sections = <PieChartSectionData>[];
    final categories = NoteCategory.values.toList();

    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      final count = stats.categoryBreakdown[cat] ?? 0;
      if (count > 0) {
        sections.add(
          PieChartSectionData(
            value: count.toDouble(),
            color: catColors[i % catColors.length],
            title: '${cat.emoji}\n${cat.label}',
            titleStyle: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
            radius: 70,
          ),
        );
      }
    }

    if (sections.isEmpty) {
      return _glassCard(
        child: const SizedBox(
          height: 160,
          child: Center(
            child: Text('No data yet', style: TextStyle(color: Colors.white38)),
          ),
        ),
      );
    }

    return _glassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 30,
              sectionsSpace: 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResponseSpeedBar(NoteStats stats, NoteController controller) {
    final catColors = [
      const Color(0xFF7C3AED),
      const Color(0xFF3B82F6),
      const Color(0xFF10B981),
      const Color(0xFFF59E0B),
      const Color(0xFFEF4444),
      const Color(0xFFEC4899),
    ];

    final categories = NoteCategory.values.toList();
    final speeds = <BarChartGroupData>[];
    double maxSpeed = 1;

    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      final catNotes =
          controller.notes
              .where((n) => n.category == cat && n.isCompleted)
              .toList();
      final catSpeeds =
          catNotes
              .map((n) => n.responseSpeedMinutes)
              .whereType<double>()
              .toList();
      final avgSpeed =
          catSpeeds.isNotEmpty
              ? catSpeeds.reduce((a, b) => a + b) / catSpeeds.length
              : 0.0;
      if (avgSpeed > maxSpeed) maxSpeed = avgSpeed;

      speeds.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: avgSpeed,
              color: catColors[i % catColors.length],
              width: 16,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
          ],
        ),
      );
    }

    return _glassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
        child: SizedBox(
          height: 160,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxSpeed * 1.2,
              barGroups: speeds,
              gridData: FlGridData(
                show: true,
                getDrawingHorizontalLine:
                    (_) => FlLine(color: Colors.white10, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= categories.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          categories[i].emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                      );
                    },
                    reservedSize: 28,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget:
                        (v, _) => Text(
                          '${v.toInt()}m',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 9,
                          ),
                        ),
                    reservedSize: 28,
                  ),
                ),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.07),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
