import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:praktikum_mobile/shared/utils/rupiah_format.dart';
import 'package:praktikum_mobile/shared/utils/trip_date_format.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

class ExpenseChart extends StatefulWidget {
  const ExpenseChart({super.key, required this.days});
  final Map<DateTime, ({int amount, int missing})> days;

  @override
  State<ExpenseChart> createState() => _ExpenseChartState();
}

String _date(DateTime value) => formatTripDate(value).split(', ').last;

class _ExpenseChartState extends State<ExpenseChart> {
  DateTimeRange? range;
  DateTime? selected;

  Future<void> _filter() async {
    final dates = widget.days.keys.toList()..sort();
    final choice = await showDateRangePicker(
      context: context,
      firstDate: DateTime(dates.first.year),
      lastDate: DateTime(dates.last.year, 12, 31),
      initialDateRange: range,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Ketuk tanggal yang sama dua kali untuk satu hari',
      saveText: 'Terapkan',
    );
    if (!mounted || choice == null) return;
    setState(() {
      range = choice;
      selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filter = range;
    final dates =
        widget.days.keys
            .where(
              (d) =>
                  filter == null ||
                  (!d.isBefore(filter.start) && !d.isAfter(filter.end)),
            )
            .toList()
          ..sort();
    final points = <DateTime, int>{};
    int missing = 0;
    for (final d in dates) {
      final day = widget.days[d]!;
      missing += day.missing;
      if (day.amount > 0) points[d] = day.amount;
    }
    final total = points.values.fold<int>(0, (a, b) => a + b);
    final current = points.containsKey(selected)
        ? selected
        : points.keys.lastOrNull;
    final peak = points.values.fold<int>(1, math.max);
    final step = peak <= 2000 ? 500 : 1000;
    final top = (peak / (2 * step)).ceil() * 2 * step;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Total pengeluaran', style: AppTextStyles.labelLarge),
              if (widget.days.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _filter,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    iconColor: AppColors.textSecondary,
                    textStyle: AppTextStyles.caption,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  icon: const Icon(Icons.calendar_month_outlined, size: 14),
                  label: const Text('Tanggal'),
                ),
            ],
          ),
          Text(
            total == 0 && missing > 0 ? 'Belum diatur' : formatRupiah(total),
            style: AppTextStyles.headingLarge,
          ),
          if (filter != null)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  filter.start == filter.end
                      ? _date(filter.start)
                      : '${_date(filter.start)} – ${_date(filter.end)}',
                  style: AppTextStyles.caption,
                ),
                TextButton(
                  onPressed: () => setState(() {
                    range = null;
                    selected = null;
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
          if (dates.isEmpty)
            const Text(
              'Tidak ada perjalanan selesai pada periode ini.',
              style: AppTextStyles.caption,
            ),
          if (current != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(_date(current), style: AppTextStyles.caption),
                Text(
                  formatRupiah(points[current]!),
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.brandStrong,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.ms),
            Row(
              children: [
                SizedBox(
                  height: 136,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final tick in [top, top ~/ 2, 0])
                        Text(
                          formatThousands(tick),
                          style: AppTextStyles.caption,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.ms),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final chart = _ExpenseLine(points, top, current);
                      void select(double x) {
                        final closest = points.keys.reduce(
                          (a, b) =>
                              (chart.x(a, box.maxWidth) - x).abs() <
                                  (chart.x(b, box.maxWidth) - x).abs()
                              ? a
                              : b,
                        );
                        if (closest != selected) {
                          setState(() => selected = closest);
                        }
                      }

                      return Semantics(
                        label: points.entries
                            .map(
                              (e) => '${_date(e.key)} ${formatRupiah(e.value)}',
                            )
                            .join(', '),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (e) => select(e.localPosition.dx),
                          onHorizontalDragUpdate: (e) =>
                              select(e.localPosition.dx),
                          child: CustomPaint(
                            size: Size(box.maxWidth, 116),
                            painter: chart,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: points.length == 1
                  ? WrapAlignment.center
                  : WrapAlignment.spaceBetween,
              children: [
                Text(_date(points.keys.first), style: AppTextStyles.caption),
                if (points.length > 1)
                  Text(_date(points.keys.last), style: AppTextStyles.caption),
              ],
            ),
          ],
          if (missing > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Ongkos $missing perjalanan belum diatur dan belum masuk total.',
                style: AppTextStyles.caption,
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpenseLine extends CustomPainter {
  _ExpenseLine(this.points, this.top, this.selected);
  final Map<DateTime, int> points;
  final int top;
  final DateTime selected;

  double x(DateTime date, double width) {
    final first = points.keys.first;
    final span = points.keys.last.difference(first).inDays;
    return span == 0
        ? width / 2
        : 7 + (width - 14) * date.difference(first).inDays / span;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = AppColors.border;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final offsets = {
      for (final e in points.entries)
        e.key: Offset(x(e.key, size.width), size.height * (1 - e.value / top)),
    };
    final line = Path()..addPolygon(offsets.values.toList(), false);
    final area = Path.from(line)
      ..lineTo(offsets.values.last.dx, size.height)
      ..lineTo(offsets.values.first.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.brand.withValues(alpha: 0.24),
            AppColors.brand.withValues(alpha: 0.01),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in offsets.entries) {
      final active = point.key == selected;
      canvas.drawCircle(
        point.value,
        active ? 7 : 4.5,
        Paint()..color = AppColors.brand,
      );
      canvas.drawCircle(
        point.value,
        active ? 3.5 : 2,
        Paint()..color = AppColors.surface,
      );
    }
  }

  @override
  bool shouldRepaint(_ExpenseLine oldDelegate) =>
      oldDelegate.points != points || oldDelegate.selected != selected;
}
