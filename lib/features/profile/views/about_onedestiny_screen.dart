import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/app_version_info.dart';
import '../../../core/services/app_version_service.dart';
import '../../../core/theme/app_colors.dart';

class AboutOneDestinyScreen extends StatefulWidget {
  final AppVersionService? versionService;

  const AboutOneDestinyScreen({
    super.key,
    this.versionService,
  });

  @override
  State<AboutOneDestinyScreen> createState() => _AboutOneDestinyScreenState();
}

class _AboutOneDestinyScreenState extends State<AboutOneDestinyScreen> {
  late final AppVersionService _service;
  late Future<AppVersionInfo> _versionFuture;

  @override
  void initState() {
    super.initState();
    _service = widget.versionService ?? AppVersionService();
    _loadVersionInfo();
  }

  void _loadVersionInfo() {
    setState(() {
      _versionFuture = _service.loadVersionInfo();
    });
  }

  Future<void> _openDeveloperUrl(String? urlString) async {
    if (urlString == null || urlString.trim().isEmpty) return;
    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('Could not open link: $urlString'),
          backgroundColor: AppColors.darkPrimaryBurgundy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _AboutPalette.of(isDark);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: [
            // Custom Top Bar matching reference
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Material(
                    color: palette.iconSurface,
                    shape: CircleBorder(
                      side: isDark
                          ? BorderSide(color: palette.border, width: 1)
                          : BorderSide.none,
                    ),
                    child: InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 19,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'About OneDestiny',
                      style: GoogleFonts.instrumentSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: FutureBuilder<AppVersionInfo>(
                future: _versionFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildLoadingState(palette);
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return _buildErrorState(palette);
                  }

                  final info = snapshot.data!;

                  return ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      // Hero Identity Card
                      _AboutCard(
                        palette: palette,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.accentGold,
                                  width: 1.5,
                                ),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/about_onedestiny_logo.jpg',
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    color: AppColors.primaryBurgundy,
                                    alignment: Alignment.center,
                                    child: Image.asset(
                                      'assets/images/one_destiny_logo_transparent.png',
                                      height: 46,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'OneDestiny',
                              style: GoogleFonts.instrumentSans(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Make every celebration in one place',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.instrumentSans(
                                fontSize: 13,
                                color: palette.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: palette.goldBadgeBg,
                                borderRadius: BorderRadius.circular(9999),
                                border: Border.all(
                                  color: AppColors.accentGold.withValues(alpha: 0.45),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                info.version,
                                style: GoogleFonts.splineSansMono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: palette.goldBadgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Application Information
                      _AboutSectionLabel(
                        title: 'Application Information',
                        palette: palette,
                      ),
                      const SizedBox(height: 8),
                      _AboutCard(
                        palette: palette,
                        child: Column(
                          children: [
                            _InfoRow(
                              palette: palette,
                              icon: Icons.tag_rounded,
                              iconBg: palette.goldBadgeBg,
                              iconColor: palette.goldBadgeText,
                              label: 'Version',
                              value: info.version,
                              isMonoValue: true,
                            ),
                            Divider(height: 1, thickness: 1, color: palette.border),
                            _InfoRow(
                              palette: palette,
                              icon: Icons.build_circle_outlined,
                              iconBg: palette.iconSurface,
                              iconColor: palette.iconMutedColor,
                              label: 'Build',
                              value: '${info.build}',
                              isMonoValue: true,
                            ),
                            Divider(height: 1, thickness: 1, color: palette.border),
                            _InfoRow(
                              palette: palette,
                              icon: Icons.calendar_today_outlined,
                              iconBg: palette.iconSurface,
                              iconColor: palette.iconMutedColor,
                              label: 'Released on',
                              value: info.formattedReleaseDate,
                              isMonoValue: true,
                            ),
                            Divider(height: 1, thickness: 1, color: palette.border),
                            _InfoRow(
                              palette: palette,
                              icon: Icons.code_rounded,
                              iconBg: palette.iconSurface,
                              iconColor: palette.iconMutedColor,
                              label: 'Developed By',
                              value: info.developedBy,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Development Team
                      _AboutSectionLabel(
                        title: 'Development Team',
                        palette: palette,
                      ),
                      const SizedBox(height: 8),
                      _AboutCard(
                        palette: palette,
                        child: Column(
                          children: info.developers.asMap().entries.map((entry) {
                            final index = entry.key;
                            final dev = entry.value;
                            return Column(
                              children: [
                                if (index > 0)
                                  Divider(height: 1, thickness: 1, color: palette.border),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: dev.hasLink
                                        ? () => _openDeveloperUrl(dev.url)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryBurgundy,
                                              shape: BoxShape.circle,
                                              border: isDark
                                                  ? Border.all(
                                                      color: AppColors.accentGold
                                                          .withValues(alpha: 0.45),
                                                      width: 1,
                                                    )
                                                  : null,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              dev.name.isNotEmpty
                                                  ? dev.name[0].toUpperCase()
                                                  : 'D',
                                              style: GoogleFonts.instrumentSans(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  dev.name,
                                                  style: GoogleFonts.instrumentSans(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: palette.textPrimary,
                                                  ),
                                                ),
                                                if (dev.role != null) ...[
                                                  const SizedBox(height: 1),
                                                  Text(
                                                    dev.role!,
                                                    style: GoogleFonts.instrumentSans(
                                                      fontSize: 12,
                                                      color: palette.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (dev.hasLink)
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0A66C2)
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(9999),
                                                border: Border.all(
                                                  color: const Color(0xFF0A66C2)
                                                      .withValues(alpha: 0.4),
                                                ),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.link_rounded,
                                                    size: 14,
                                                    color: Color(0xFF0A66C2),
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'LinkedIn',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF0A66C2),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // What's New
                      _AboutSectionLabel(
                        title: "What's New",
                        palette: palette,
                      ),
                      const SizedBox(height: 8),
                      _AboutCard(
                        palette: palette,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: palette.goldBadgeBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 19,
                                    color: palette.goldBadgeText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        info.version,
                                        style: GoogleFonts.splineSansMono(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: palette.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Released on ${info.formattedReleaseDate} • You are running the latest version of OneDestiny.',
                                        style: GoogleFonts.instrumentSans(
                                          fontSize: 12,
                                          height: 1.4,
                                          color: palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (info.releaseNotes.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Divider(height: 1, thickness: 1, color: palette.border),
                              const SizedBox(height: 12),
                              ...info.releaseNotes.map(
                                (note) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '•  ',
                                        style: GoogleFonts.instrumentSans(
                                          color: AppColors.accentGold,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          note,
                                          style: GoogleFonts.instrumentSans(
                                            fontSize: 12.5,
                                            height: 1.4,
                                            color: palette.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(_AboutPalette palette) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.accentGold),
          const SizedBox(height: 16),
          Text(
            'Loading...',
            style: GoogleFonts.instrumentSans(
              fontSize: 13,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(_AboutPalette palette) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 52, color: AppColors.error),
            const SizedBox(height: 16),
            Text(
              'Unable to load application information.',
              style: GoogleFonts.instrumentSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Please try again.',
              style: GoogleFonts.instrumentSans(
                fontSize: 13,
                color: palette.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadVersionInfo,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBurgundy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutPalette {
  final Color background;
  final Color card;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color iconSurface;
  final Color iconMutedColor;
  final Color goldBadgeBg;
  final Color goldBadgeText;

  const _AboutPalette({
    required this.background,
    required this.card,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.iconSurface,
    required this.iconMutedColor,
    required this.goldBadgeBg,
    required this.goldBadgeText,
  });

  factory _AboutPalette.of(bool isDark) {
    if (isDark) {
      return _AboutPalette(
        background: AppColors.darkBackground,
        card: AppColors.darkCardBg,
        border: AppColors.darkBorder,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        iconSurface: AppColors.darkSurface,
        iconMutedColor: AppColors.darkTextSecondary,
        goldBadgeBg: AppColors.accentGold.withValues(alpha: 0.15),
        goldBadgeText: AppColors.accentGold,
      );
    }
    return _AboutPalette(
      background: AppColors.lightBackground,
      card: AppColors.warmIvory,
      border: AppColors.lightBorder,
      textPrimary: AppColors.lightTextPrimary,
      textSecondary: AppColors.lightTextSecondary,
      iconSurface: AppColors.lightDivider,
      iconMutedColor: AppColors.primaryBurgundy,
      goldBadgeBg: AppColors.accentGold.withValues(alpha: 0.18),
      goldBadgeText: const Color(0xFF765B00),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final _AboutPalette palette;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _AboutCard({
    required this.palette,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

class _AboutSectionLabel extends StatelessWidget {
  final String title;
  final _AboutPalette palette;

  const _AboutSectionLabel({
    required this.title,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: GoogleFonts.instrumentSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final _AboutPalette palette;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final bool isMonoValue;

  const _InfoRow({
    required this.palette,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    this.isMonoValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.instrumentSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: isMonoValue
                  ? GoogleFonts.splineSansMono(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
                    )
                  : GoogleFonts.instrumentSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
