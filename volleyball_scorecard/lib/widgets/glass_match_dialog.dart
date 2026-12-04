import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'frosted_popup_surface.dart';

class GlassMatchDialog extends StatelessWidget {
  final Widget title, content;
  final List<Widget> actions;
  final String? subtitle;

  const GlassMatchDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetAnimationDuration: Duration.zero,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: MediaQuery.viewInsetsOf(context).bottom > 0 ? 12 : 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: FrostedPopupSurface(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                  child: title,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
                const SizedBox(height: 20),
                DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    height: 1.45,
                  ),
                  child: content,
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 10,
                      children: actions,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
