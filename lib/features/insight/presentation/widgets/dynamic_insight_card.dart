import 'package:flutter/material.dart';

import '../../domain/insight_models.dart';

/// Menampilkan insight dalam bentuk kartu tunggal atau carousel horizontal
/// (`PageView` dengan `viewportFraction: 0.92`) disertai dot indicator
/// dan satu footer disclaimer medis di bagian bawah.
class DynamicInsightCard extends StatefulWidget {
  const DynamicInsightCard({super.key, required this.insights});

  final List<InsightResult> insights;

  @override
  State<DynamicInsightCard> createState() => _DynamicInsightCardState();
}

class _DynamicInsightCardState extends State<DynamicInsightCard> {
  late final PageController _controller;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.92);
  }

  @override
  void didUpdateWidget(covariant DynamicInsightCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentPage >= widget.insights.length && widget.insights.isNotEmpty) {
      _currentPage = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.insights.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final multi = widget.insights.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!multi)
          _InsightTile(insight: widget.insights.first, scrollable: false)
        else ...[
          SizedBox(
            height: 276,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: widget.insights.length,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.only(
                  right: index == widget.insights.length - 1 ? 0 : 12,
                ),
                child: _InsightTile(
                  insight: widget.insights[index],
                  scrollable: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.insights.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == i ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _currentPage == i
                        ? scheme.primary
                        : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Informasi ini bersifat edukatif, bukan diagnosis medis.',
          textAlign: multi ? TextAlign.center : TextAlign.start,
          style: text.labelSmall?.copyWith(
            fontStyle: FontStyle.italic,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.insight, required this.scrollable});
  final InsightResult insight;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final (Color bg, Color accent, IconData icon, String badge) =
        switch (insight.severity) {
      InsightSeverity.redFlag => (
          dark ? const Color(0xFF3E191E) : const Color(0xFFFFEDEB),
          const Color(0xFFE5484D),
          Icons.warning_amber_rounded,
          'Perlu Perhatian',
        ),
      InsightSeverity.attention => (
          dark ? const Color(0xFF382C11) : const Color(0xFFFFF6DC),
          const Color(0xFFD99400),
          Icons.info_outline_rounded,
          'Catatan Penting',
        ),
      InsightSeverity.info => (
          scheme.surfaceContainerLow,
          scheme.primary,
          Icons.auto_awesome_rounded,
          'Insight Hari Ini',
        ),
    };

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: dark ? 0.22 : 0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: accent, size: 15),
              const SizedBox(width: 6),
              Text(
                badge,
                style: text.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          insight.title,
          style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          insight.explanation,
          style: text.bodyMedium?.copyWith(
            color: scheme.onSurface.withValues(alpha: 0.88),
            height: 1.4,
          ),
        ),
        if (insight.actionableTips.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: dark ? 0.45 : 0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var idx = 0; idx < insight.actionableTips.length; idx++)
                  Padding(
                    padding: EdgeInsets.only(top: idx == 0 ? 0 : 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            insight.actionableTips[idx],
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (insight.sourceReference != null) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Referensi: ${insight.sourceReference}',
                  style: text.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withValues(alpha: dark ? 0.35 : 0.28),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: scrollable ? SingleChildScrollView(child: body) : body,
    );
  }
}
