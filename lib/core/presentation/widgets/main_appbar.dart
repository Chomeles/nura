import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/nura_hub_screen.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';

class MainAppbar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final IconData iconData;

  const MainAppbar({super.key, required this.title, required this.iconData});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: 20,
      title: Text(
        title,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: palette.textStrong,
            ),
      ),
      actions: const [NuraProfileButton()],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(64);
}
