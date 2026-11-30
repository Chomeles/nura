import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/presentation/nura_hub_screen.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/generated/l10n.dart';

class HomeAppbar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateText = DateFormat('EEE, d. MMM', locale).format(DateTime.now());
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      toolbarHeight: 68,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            S.of(context).homeLabel,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.textStrong,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dateText,
            style: textTheme.bodySmall?.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: const [NuraProfileButton()],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(68);
}
