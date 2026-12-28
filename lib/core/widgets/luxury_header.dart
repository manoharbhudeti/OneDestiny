import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/location_service.dart';
import '../state/app_state_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../../features/notifications/views/notification_center_screen.dart';
import 'location_picker_sheet.dart';

class LuxuryHeader extends StatefulWidget {
  final String greeting;
  final String location;
  final String avatarUrl;
  final VoidCallback? onThemeToggle;
  final VoidCallback? onProfileTap;
  final ValueChanged<int>? onNavigateToTab;
  final ValueChanged<LocationResult>? onLocationChanged;
  final int bookingCount;
  final int savedVendorCount;

  const LuxuryHeader({
    super.key,
    this.greeting = 'OneDestiny',
    this.location = 'Select location',
    this.avatarUrl = '',
    this.onThemeToggle,
    this.onProfileTap,
    this.onNavigateToTab,
    this.onLocationChanged,
    this.bookingCount = 0,
    this.savedVendorCount = 0,
  });

  @override
  State<LuxuryHeader> createState() => _LuxuryHeaderState();
}

class _LuxuryHeaderState extends State<LuxuryHeader> with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  bool _isAvatarPressed = false;
  late String _activeLocation;

  late final AnimationController _expandController;
  late final Animation<double> _iconTurns;

  @override
  void initState() {
    super.initState();
    _activeLocation = widget.location;
    _expandController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _iconTurns = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(
        parent: _expandController,
        curve: Curves.fastOutSlowIn,
      ),
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LuxuryHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      _activeLocation = widget.location;
    }
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _expandController.forward();
      } else {
        _expandController.reverse();
      }
    });
  }

  void _openLocationPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => LocationPickerBottomSheet(
        currentSelection: _activeLocation,
        onLocationSelected: (locationResult) {
          setState(() {
            _activeLocation = locationResult.formattedAddress;
          });
          widget.onLocationChanged?.call(locationResult);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardBg = isDark ? AppColors.darkSurface : primaryColor;
    final mediaQuery = MediaQuery.of(context);
    final topInset = mediaQuery.padding.top;
    final screenWidth = mediaQuery.size.width;

    // Responsive breakpoints
    final isSmallScreen = screenWidth < 360;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;
    final isDesktop = screenWidth >= 1024;

    final horizontalPadding = isSmallScreen
        ? 12.0
        : (isDesktop
            ? 32.0
            : (isTablet ? 24.0 : 16.0));
    final topPadding = topInset + (isSmallScreen ? 4.0 : 8.0);
    final bottomPadding = isSmallScreen ? 8.0 : 12.0;

    final logoHeight = isSmallScreen
        ? 38.0
        : (isDesktop ? 48.0 : (isTablet ? 46.0 : 44.0));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.fastOutSlowIn,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Background Gold Line Art Graphic Pattern
          Positioned(
            right: -20,
            top: -20,
            child: Opacity(
              opacity: isDark ? 0.16 : 0.10,
              child: CustomPaint(
                size: const Size(140, 140),
                painter: GoldLineArtPainter(color: AppColors.accentGold),
              ),
            ),
          ),
          // Matching Curved Gold Border Line along bottom contour (like footer)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HeaderBottomGoldBorderPainter(
                  color: AppColors.accentGold.withValues(alpha: isDark ? 0.45 : 0.4),
                  radius: 20.0,
                ),
              ),
            ),
          ),

          SafeArea(
            top: false,
            bottom: false,
            left: false,
            right: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    topPadding,
                    horizontalPadding,
                    bottomPadding,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Fixed Compact Row: Logo + Greeting + Location on Left, Actions on Right
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Brand Logo + Greeting & Location side by side
                          Expanded(
                            child: Row(
                              children: [
                                // Sharp Brand Logo
                                Image.asset(
                                  'assets/images/onedestiny_header_logo.png',
                                  height: logoHeight,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (context, error, stackTrace) => Image.asset(
                                    'assets/images/one_destiny_logo_transparent.png',
                                    height: logoHeight,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.high,
                                  ),
                                ),
                                SizedBox(width: isSmallScreen ? 6 : 10),

                                // Hello Manohar & Location dropdown right beside logo
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: _toggleExpansion,
                                        borderRadius: BorderRadius.circular(6),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                widget.greeting,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.heading(context, customColor: Colors.white).copyWith(
                                                  fontSize: isSmallScreen ? 14 : (isDesktop ? 18 : 16),
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.1,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            RotationTransition(
                                              turns: _iconTurns,
                                              child: Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                color: AppColors.accentGold,
                                                size: isSmallScreen ? 16 : 18,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      InkWell(
                                        onTap: _openLocationPicker,
                                        borderRadius: BorderRadius.circular(6),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.location_on_rounded,
                                              size: isSmallScreen ? 11 : 12,
                                              color: AppColors.accentGold,
                                            ),
                                            const SizedBox(width: 3),
                                            Flexible(
                                              child: Text(
                                                _activeLocation,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.description(
                                                  context,
                                                  customColor: Colors.white.withValues(alpha: 0.85),
                                                ).copyWith(
                                                  fontSize: isSmallScreen ? 11 : 12,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.arrow_drop_down_rounded,
                                              color: AppColors.accentGold,
                                              size: isSmallScreen ? 14 : 16,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(width: isSmallScreen ? 4 : 8),

                          // Actions Capsule: Theme Mode • Notifications • Profile Avatar
                          Builder(
                            builder: (context) {
                              final unreadCount = AppStateScope.of(context).unreadNotificationCount;
                              final actionBtnSize = isSmallScreen ? 26.0 : (isDesktop ? 32.0 : 30.0);
                              final capsuleAvatarSize = isSmallScreen ? 28.0 : (isDesktop ? 34.0 : 32.0);

                              return Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isSmallScreen ? 4 : 5,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(9999),
                                  border: Border.all(
                                    color: AppColors.accentGold.withValues(alpha: 0.35),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // 1. Dynamic Animated Theme Switcher
                                    _HeaderActionButton(
                                      size: actionBtnSize,
                                      tooltip: 'Toggle Theme',
                                      onTap: widget.onThemeToggle,
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 380),
                                        transitionBuilder: (Widget child, Animation<double> animation) {
                                          return RotationTransition(
                                            turns: Tween<double>(begin: 0.25, end: 1.0).animate(animation),
                                            child: ScaleTransition(scale: animation, child: child),
                                          );
                                        },
                                        child: Icon(
                                          isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                                          key: ValueKey<bool>(isDark),
                                          color: AppColors.accentGoldLight,
                                          size: isSmallScreen ? 15 : 17,
                                        ),
                                      ),
                                    ),

                                    Container(
                                      width: 1,
                                      height: 16,
                                      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 3 : 5),
                                      color: AppColors.accentGold.withValues(alpha: 0.22),
                                    ),

                                    // 2. Notification Bell with Crisp Unread Badge
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        _HeaderActionButton(
                                          size: actionBtnSize,
                                          tooltip: 'Notifications',
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => const NotificationCenterScreen(),
                                              ),
                                            );
                                          },
                                          child: Icon(
                                            Icons.notifications_none_rounded,
                                            color: AppColors.accentGoldLight,
                                            size: isSmallScreen ? 16 : 18,
                                          ),
                                        ),
                                        if (unreadCount > 0)
                                          Positioned(
                                            right: 1,
                                            top: 1,
                                            child: Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: AppColors.error,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: isDark ? AppColors.darkSurface : primaryColor,
                                                  width: 1.2,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),

                                    SizedBox(width: isSmallScreen ? 4 : 6),

                                    // 3. Interactive Gold-Rimmed Profile Avatar
                                    GestureDetector(
                                      onTapDown: (_) => setState(() => _isAvatarPressed = true),
                                      onTapUp: (_) => setState(() => _isAvatarPressed = false),
                                      onTapCancel: () => setState(() => _isAvatarPressed = false),
                                      child: AnimatedScale(
                                        scale: _isAvatarPressed ? 0.92 : 1.0,
                                        duration: const Duration(milliseconds: 150),
                                        child: Material(
                                          color: Colors.transparent,
                                          shape: const CircleBorder(),
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            onTap: widget.onProfileTap,
                                            customBorder: const CircleBorder(),
                                            child: Container(
                                              width: capsuleAvatarSize,
                                              height: capsuleAvatarSize,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: AppColors.accentGold,
                                                  width: 1.6,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: AppColors.accentGold.withValues(alpha: 0.25),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 1),
                                                  ),
                                                ],
                                              ),
                                              child: ClipOval(
                                                child: _buildHeaderAvatarImage(widget.avatarUrl),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),

                      // EXPANDABLE USER SUMMARY & STATS PANEL
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.fastOutSlowIn,
                        child: _isExpanded
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  Divider(
                                    color: AppColors.accentGold.withValues(alpha: 0.3),
                                    height: 1,
                                  ),
                                  const SizedBox(height: 10),

                                  Text(
                                    'Quick Summary',
                                    style: AppTypography.subtitle(context, customColor: Colors.white).copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // Stats Counter Cards
                                  Row(
                                    children: [
                                      _buildHeaderStatCard(
                                        context,
                                        title: 'Bookings',
                                        value: '${widget.bookingCount}',
                                        icon: Icons.calendar_month_rounded,
                                        isSmallScreen: isSmallScreen,
                                        onTap: () {
                                          _toggleExpansion();
                                          widget.onNavigateToTab?.call(2);
                                        },
                                      ),
                                      SizedBox(width: isSmallScreen ? 4 : 8),
                                      _buildHeaderStatCard(
                                        context,
                                        title: 'Saved Vendors',
                                        value: '${widget.savedVendorCount}',
                                        icon: Icons.favorite_rounded,
                                        isSmallScreen: isSmallScreen,
                                        onTap: () {
                                          _toggleExpansion();
                                          widget.onNavigateToTab?.call(1);
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    bool isSmallScreen = false,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              vertical: isSmallScreen ? 6 : 8,
              horizontal: isSmallScreen ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: isSmallScreen ? 12 : 14, color: AppColors.accentGold),
                    const SizedBox(width: 4),
                    Text(
                      value,
                      style: AppTypography.heading(context, customColor: Colors.white).copyWith(
                        fontSize: isSmallScreen ? 13 : 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.description(context, customColor: Colors.white.withValues(alpha: 0.85)).copyWith(
                    fontSize: isSmallScreen ? 10 : 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderAvatarImage(String url) {
    if (url.trim().isEmpty) {
      return const CircleAvatar(
        backgroundColor: Colors.white24,
        child: Icon(Icons.person_outline, color: Colors.white, size: 18),
      );
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const CircleAvatar(
          backgroundColor: Colors.white24,
          child: Icon(Icons.person_outline, color: Colors.white, size: 18),
        ),
      );
    } else if (url.startsWith('data:image/')) {
      try {
        final base64Str = url.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const CircleAvatar(
            backgroundColor: Colors.white24,
            child: Icon(Icons.person_outline, color: Colors.white, size: 18),
          ),
        );
      } catch (_) {
        return const CircleAvatar(
          backgroundColor: Colors.white24,
          child: Icon(Icons.person_outline, color: Colors.white, size: 18),
        );
      }
    } else if (kIsWeb) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const CircleAvatar(
          backgroundColor: Colors.white24,
          child: Icon(Icons.person_outline, color: Colors.white, size: 18),
        ),
      );
    } else {
      return Image.file(
        File(url),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const CircleAvatar(
          backgroundColor: Colors.white24,
          child: Icon(Icons.person_outline, color: Colors.white, size: 18),
        ),
      );
    }
  }
}


/// Subtle Gold Vector Line Art Painter (Rings, Vines, Mandalas)
class GoldLineArtPainter extends CustomPainter {
  final Color color;

  GoldLineArtPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final center = Offset(size.width * 0.7, size.height * 0.3);
    canvas.drawCircle(center, 40, paint);
    canvas.drawCircle(center, 65, paint);
    canvas.drawCircle(center, 90, paint);

    final path = Path();
    path.moveTo(0, size.height);
    path.cubicTo(
      size.width * 0.3,
      size.height * 0.7,
      size.width * 0.6,
      size.height * 0.9,
      size.width,
      size.height * 0.2,
    );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeaderActionButton extends StatelessWidget {
  final double size;
  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;

  const _HeaderActionButton({
    required this.size,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _HeaderBottomGoldBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _HeaderBottomGoldBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = 0.6;
    final left = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final r = radius.clamp(0.0, size.height / 2);

    final path = Path()
      ..moveTo(left, bottom - r)
      ..arcToPoint(
        Offset(left + r, bottom),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(right - r, bottom)
      ..arcToPoint(
        Offset(right, bottom - r),
        radius: Radius.circular(r),
        clockwise: false,
      );

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeaderBottomGoldBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
