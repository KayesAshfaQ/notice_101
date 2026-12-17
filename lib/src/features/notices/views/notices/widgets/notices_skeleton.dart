import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_colors.dart';

/// Five pulsing placeholder rows, shown while notices load.
class NoticesSkeleton extends StatefulWidget {
  const NoticesSkeleton({super.key});

  @override
  State<NoticesSkeleton> createState() => _NoticesSkeletonState();
}

class _NoticesSkeletonState extends State<NoticesSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final color = context.appColors.skeleton;

    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(spacing.sm),
        ),
      ),
    );

    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
        child: ListView(
          key: const ValueKey('notices-skeleton'),
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(spacing.lg),
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: EdgeInsets.only(bottom: spacing.lg),
                child: Row(
                  children: [
                    Container(
                      width: spacing.tileSize,
                      height: spacing.tileSize,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(spacing.tileRadius),
                      ),
                    ),
                    SizedBox(width: spacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(1, spacing.md),
                          SizedBox(height: spacing.sm),
                          bar(0.55, spacing.md),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
