import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../auth/domain/app_user.dart';

class ProfileHeaderDelegate extends SliverPersistentHeaderDelegate {
  const ProfileHeaderDelegate({
    required this.user,
    required this.topPadding,
    required this.scheme,
    required this.scaffoldColor,
    required this.onOpenSettings,
  });

  final AppUser? user;
  final double topPadding;
  final ColorScheme scheme;
  final Color scaffoldColor;
  final VoidCallback onOpenSettings;

  @override
  double get minExtent => topPadding + 56;

  @override
  double get maxExtent => topPadding + 196;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final infoOpacity = (1.0 - t * 2.2).clamp(0.0, 1.0);
    final avatarSize = lerpDouble(76, 34, t) ?? 34;
    final avatarTop = lerpDouble(topPadding + 10, topPadding + 11, t) ?? 11;
    final nameFontSize = lerpDouble(22, 16, t) ?? 16;
    final nameTop = lerpDouble(topPadding + 94, topPadding + 11, t) ?? 11;
    final nameHeight = lerpDouble(28, 34, t) ?? 34;
    final nameLeft = lerpDouble(20, 62, t) ?? 62;
    final nameRight = lerpDouble(20, 56, t) ?? 56;
    final headerColor = Color.lerp(scaffoldColor, scheme.surface, t);

    final initial =
        (user?.name.trim().isNotEmpty ?? false)
            ? user!.name.trim().substring(0, 1).toUpperCase()
            : 'Q';
    final hasPhoto = !kIsWeb && user?.photo != null;

    return ColoredBox(
      color: headerColor ?? scaffoldColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final expandedAvatarLeft = (width - 76) / 2;
          final avatarLeft = lerpDouble(expandedAvatarLeft, 16, t) ?? 16;

          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: avatarTop,
                left: avatarLeft,
                width: avatarSize,
                height: avatarSize,
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF6840E8),
                  backgroundImage:
                      hasPhoto ? FileImage(File(user?.photo ?? '')) : null,
                  child:
                      hasPhoto
                          ? null
                          : Text(
                            initial,
                            style: TextStyle(
                              fontSize: lerpDouble(28, 14, t),
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                ),
              ),
              Positioned(
                top: nameTop,
                left: nameLeft,
                right: nameRight,
                height: nameHeight,
                child: Align(
                  alignment:
                      Alignment.lerp(
                        Alignment.center,
                        Alignment.centerLeft,
                        t,
                      )!,
                  child: Text(
                    user?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: nameFontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              if (infoOpacity > 0)
                Positioned(
                  top: topPadding + 124,
                  left: 20,
                  right: 20,
                  child: IgnorePointer(
                    ignoring: t > 0.35,
                    child: Opacity(
                      opacity: infoOpacity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            user?.email ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 2,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    user?.verified == true
                                        ? Icons.verified_rounded
                                        : Icons.person_outline_rounded,
                                    size: 14,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    user?.verified == true
                                        ? 'Verified organizer'
                                        : 'Community member',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: onOpenSettings,
                                child: const Text(
                                  'Edit profile',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: topPadding + 4,
                right: 8,
                child: IconButton(
                  tooltip: 'Settings',
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Opacity(
                  opacity: t,
                  child: Divider(
                    height: 0.6,
                    thickness: 0.6,
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ProfileHeaderDelegate oldDelegate) =>
      user != oldDelegate.user ||
      topPadding != oldDelegate.topPadding ||
      scheme != oldDelegate.scheme ||
      scaffoldColor != oldDelegate.scaffoldColor;
}
