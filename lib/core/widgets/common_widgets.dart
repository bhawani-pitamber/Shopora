import 'package:flutter/material.dart';
import 'dart:convert';

import '../../app/theme/app_colors.dart';

/// Network image with loading + error placeholders.
class NetImage extends StatelessWidget {
  const NetImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.radius = 14,
    this.fit = BoxFit.cover,
    this.icon = Icons.image_outlined,
  });

  final String url;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      child: Icon(icon, color: AppColors.primary.withValues(alpha: 0.5), size: 30),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : url.startsWith('data:image/')
          ? Image.memory(
              base64Decode(url.substring(url.indexOf(',') + 1)),
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => placeholder,
            )
          : Image.network(
              url,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : placeholder,
            ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: AppColors.primary));
}

/// Filled button that shows a spinner while [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: color == null ? null : ElevatedButton.styleFrom(backgroundColor: color),
        child: loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppColors.primary,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Text(label, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// 2-column grid of [StatCard]s that sizes itself to its content.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.cards});
  final List<StatCard> cards;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.45,
      children: cards,
    );
  }
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.compact = false,
  });

  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 30.0 : 36.0;
    Widget btn(IconData icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              color: onTap == null ? AppColors.divider : AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: onTap == null ? AppColors.grey : AppColors.primary),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(Icons.remove_rounded, onMinus),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('$value', style: Theme.of(context).textTheme.titleMedium),
        ),
        btn(Icons.add_rounded, onPlus),
      ],
    );
  }
}

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 15, this.count});
  final double rating;
  final double size;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: size + 2, color: AppColors.rating),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(1),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        if (count != null)
          Text(' ($count)', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class RatingPicker extends StatelessWidget {
  const RatingPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < value;
        return IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(i + 1),
          icon: Icon(filled ? Icons.star_rounded : Icons.star_outline_rounded,
              color: AppColors.rating, size: 34),
        );
      }),
    );
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

/// Horizontal scroll of selectable chips.
class ChipFilter extends StatelessWidget {
  const ChipFilter({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final o = options[i];
          final isSel = o == selected;
          return ChoiceChip(
            label: Text(o[0].toUpperCase() + o.substring(1)),
            selected: isSel,
            showCheckmark: false,
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.white,
            labelStyle: TextStyle(
              color: isSel ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(color: isSel ? AppColors.primary : AppColors.border),
            onSelected: (_) => onSelected(o),
          );
        },
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Label : value row used in detail cards.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.bold = false, this.valueColor});
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: bold ? t.titleSmall : t.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: (bold ? t.titleMedium : t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))
                  ?.copyWith(color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plain white rounded container.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
        boxShadow: AppColors.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Simple horizontal bar chart (no chart package needed).
class BarList extends StatelessWidget {
  const BarList({super.key, required this.entries, this.formatter, this.color = AppColors.primary});
  final List<MapEntry<String, double>> entries;
  final String Function(double)? formatter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxV = entries.fold<double>(0, (m, e) => e.value > m ? e.value : m);
    final t = Theme.of(context).textTheme;
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Text('No data yet.', style: t.bodySmall),
      );
    }
    return Column(
      children: entries.map((e) {
        final frac = maxV == 0 ? 0.0 : e.value / maxV;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.key, style: t.bodyMedium, overflow: TextOverflow.ellipsis)),
                  Text(formatter?.call(e.value) ?? e.value.toStringAsFixed(0),
                      style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: frac,
                  minHeight: 8,
                  backgroundColor: AppColors.primaryLight,
                  color: color,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Vertical column chart for time series.
class ColumnChart extends StatelessWidget {
  const ColumnChart({super.key, required this.labels, required this.values, this.height = 140});
  final List<String> labels;
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, (m, v) => v > m ? v : m);
    final t = Theme.of(context).textTheme;
    return SizedBox(
      height: height + 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final frac = maxV == 0 ? 0.02 : (values[i] / maxV).clamp(0.02, 1.0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (values[i] > 0)
                    FittedBox(
                      child: Text(values[i].round().toString(),
                          style: t.bodySmall?.copyWith(fontSize: 10)),
                    ),
                  const SizedBox(height: 3),
                  Container(
                    height: height * frac,
                    decoration: BoxDecoration(
                      color: values[i] > 0 ? AppColors.primary : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(labels[i], style: t.bodySmall?.copyWith(fontSize: 10)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
