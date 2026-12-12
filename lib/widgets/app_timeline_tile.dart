import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_card.dart';

/// One entry of a vertical timeline.
class AppTimelineTile extends StatelessWidget {
  final String overline;
  final String title;
  final String? body;

  /// Optional badge on the right of the title.
  final Widget? trailing;
  final bool isLast;

  const AppTimelineTile({
    super.key,
    required this.overline,
    required this.title,
    this.body,
    this.trailing,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (!isLast)
          const Positioned(
            left: 7,
            top: 20,
            bottom: 0,
            child: SizedBox(
              width: 2,
              child: ColoredBox(color: AppColors.border),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.avatar, width: 3),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppOverline(overline),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                    if (body != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        body!,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.body,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
