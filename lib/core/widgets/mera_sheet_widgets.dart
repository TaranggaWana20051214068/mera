import 'package:flutter/material.dart';

import '../../features/insight/domain/symptom_catalog.dart';

IconData symptomIcon(String id) => switch (id) {
      SymptomIds.cramps => Icons.waves_rounded,
      SymptomIds.severeCramps => Icons.bolt_rounded,
      SymptomIds.breastTenderness => Icons.favorite_border_rounded,
      SymptomIds.fatigue => Icons.battery_2_bar_rounded,
      SymptomIds.headache => Icons.psychology_alt_rounded,
      SymptomIds.moodSwing => Icons.contrast_rounded,
      SymptomIds.bloating => Icons.air_rounded,
      SymptomIds.spotting => Icons.water_drop_outlined,
      SymptomIds.nausea => Icons.sick_outlined,
      SymptomIds.acne => Icons.blur_on_rounded,
      _ => Icons.circle_outlined,
    };

IconData moodIcon(String mood) => switch (mood) {
      'Senang' => Icons.sentiment_very_satisfied_rounded,
      'Tenang' => Icons.self_improvement_rounded,
      'Sedih' => Icons.sentiment_dissatisfied_rounded,
      'Mudah marah' => Icons.local_fire_department_rounded,
      'Cemas' => Icons.cloud_outlined,
      _ => Icons.mood_rounded,
    };

/// Kerangka standar modal bottom sheet Mera:
/// drag handle tengah atas, header rapi + tombol tutup, konten scrollable
/// aman keyboard, dan sticky footer tombol Simpan full-width.
class MeraModalShell extends StatelessWidget {
  const MeraModalShell({
    super.key,
    required this.title,
    this.subtitle,
    this.headerAction,
    required this.child,
    required this.onSave,
    this.saveLabel = 'Simpan',
  });

  final String title;
  final String? subtitle;
  final Widget? headerAction;
  final Widget child;
  final VoidCallback onSave;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (headerAction != null) ...[
                    headerAction!,
                    const SizedBox(width: 4),
                  ],
                  IconButton(
                    tooltip: 'Tutup',
                    style: IconButton.styleFrom(
                      backgroundColor:
                          scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                      foregroundColor: scheme.onSurfaceVariant,
                      minimumSize: const Size(36, 36),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: child,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: onSave,
                      child: Text(
                        saveLabel,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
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
    );
  }
}

class MeraSectionTitle extends StatelessWidget {
  const MeraSectionTitle(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
    );
  }
}

/// Pill chip lembut dengan ikon kecil di sebelah kiri teks.
class MeraPillChip extends StatelessWidget {
  const MeraPillChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: selected
            ? BorderSide(color: scheme.primary, width: 1.2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kolom catatan bergaya filled lembut tanpa border kotak kaku.
class MeraNotesField extends StatelessWidget {
  const MeraNotesField({super.key, required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      maxLines: 3,
      minLines: 2,
      textInputAction: TextInputAction.newline,
      decoration: InputDecoration(
        hintText: 'Tulis catatan tambahan di sini...',
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        contentPadding: const EdgeInsets.all(14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
