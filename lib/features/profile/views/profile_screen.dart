import 'dart:convert';
import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/booking_model.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/state/app_state_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui_states/ui_states.dart';
import '../../../core/widgets/image_editor_screen.dart';
import '../../../core/widgets/location_feedback.dart';
import '../../../core/widgets/location_picker_sheet.dart';
import '../../auth/views/login_screen.dart';
import '../../help_policies/views/help_policies_screen.dart';
import 'about_onedestiny_screen.dart';
import 'sessions_screen.dart';

class ProfileScreen extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeModeNotifier;

  const ProfileScreen({
    super.key,
    required this.themeModeNotifier,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appState = AppStateScope.of(context);
    final profile = appState.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _SettingsPalette.of(isDark);

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
                // Profile Identity & Contact Card
                _SettingsCard(
                  palette: palette,
                  child: Column(
                    children: [
                      // Top Centered Identity Block
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Column(
                            children: [
                              const SizedBox(height: 4),
                              // Avatar with Camera Badge
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openImageEditor(context),
                                    child: Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: palette.surfaceContainer,
                                        border: Border.all(color: palette.secondary, width: 2),
                                      ),
                                      child: ClipOval(
                                        child: _buildProfileAvatarImage(
                                          profile.avatarUrl,
                                          palette: palette,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: Material(
                                      color: palette.primaryContainer,
                                      shape: CircleBorder(
                                        side: BorderSide(
                                          color: isDark
                                              ? AppColors.accentGold
                                              : palette.surfaceContainerLowest,
                                          width: isDark ? 1.5 : 2,
                                        ),
                                      ),
                                      child: InkWell(
                                        onTap: () => _openImageEditor(context),
                                        customBorder: const CircleBorder(),
                                        child: SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: Icon(
                                            Icons.photo_camera_outlined,
                                            size: 14,
                                            color: isDark
                                                ? AppColors.accentGoldLight
                                                : palette.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                profile.name.trim().isNotEmpty ? profile.name : 'OneDestiny Member',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.instrumentSans(
                                  fontSize: 16,
                                  height: 22 / 16,
                                  fontWeight: FontWeight.w600,
                                  color: palette.onSurface,
                                ),
                              ),
                              if (profile.userId.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      Clipboard.setData(ClipboardData(text: profile.userId));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: AppColors.darkPrimaryBurgundy,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          duration: const Duration(seconds: 2),
                                          content: Text('User ID "${profile.userId}" copied to clipboard!'),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(9999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.accentGold.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(9999),
                                        border: Border.all(
                                          color: AppColors.accentGold.withValues(alpha: 0.55),
                                          width: 1.0,
                                        ),
                                      ),
                                      child: Text(
                                        'ID: ${profile.userId}',
                                        style: GoogleFonts.splineSansMono(
                                          fontSize: 12,
                                          height: 16 / 12,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4,
                                          color: AppColors.accentGold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),

                      // Grouped Phone & Email Rows
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Column(
                          children: [
                            _ContactInfoRow(
                              palette: palette,
                              icon: Icons.call_outlined,
                              text: profile.mobile.trim().isNotEmpty ? profile.mobile : 'Not provided',
                              isMuted: profile.mobile.trim().isEmpty,
                            ),
                            const SizedBox(height: 8),
                            _ContactInfoRow(
                              palette: palette,
                              icon: Icons.mail_outline_rounded,
                              text: profile.email.trim().isNotEmpty ? profile.email : 'Not provided',
                              isMuted: profile.email.trim().isEmpty,
                              trailing: Material(
                                color: palette.secondaryContainer,
                                borderRadius: BorderRadius.circular(9999),
                                child: InkWell(
                                  onTap: () => _showEditProfileModal(context),
                                  borderRadius: BorderRadius.circular(9999),
                                  hoverColor: palette.surfaceContainerHigh,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.edit_outlined,
                                          size: 15,
                                          color: palette.onSecondaryContainer,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Edit',
                                          style: GoogleFonts.instrumentSans(
                                            fontSize: 12,
                                            height: 16 / 12,
                                            letterSpacing: 0.25,
                                            fontWeight: FontWeight.w600,
                                            color: palette.onSecondaryContainer,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),

                      // Location Row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: palette.secondaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 18,
                                color: palette.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Location',
                                    style: GoogleFonts.instrumentSans(
                                      fontSize: 12,
                                      height: 14 / 12,
                                      letterSpacing: 0.3,
                                      fontWeight: FontWeight.w500,
                                      color: palette.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    appState.activeLocation,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.instrumentSans(
                                      fontSize: 14,
                                      height: 20 / 14,
                                      letterSpacing: 0.1,
                                      fontWeight: FontWeight.w600,
                                      color: palette.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(9999),
                              child: InkWell(
                                onTap: () => _openLocationPicker(context, appState.activeLocation),
                                borderRadius: BorderRadius.circular(9999),
                                hoverColor: palette.secondaryContainer,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_location_alt_outlined,
                                        size: 16,
                                        color: palette.secondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Edit Location',
                                        style: GoogleFonts.instrumentSans(
                                          fontSize: 12,
                                          height: 16 / 12,
                                          letterSpacing: 0.25,
                                          fontWeight: FontWeight.w600,
                                          color: palette.secondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // My Account Section
                _SectionLabel(title: 'My Account', palette: palette),
                const SizedBox(height: 8),
                _SettingsCard(
                  palette: palette,
                  child: Column(
                    children: [
                      _SettingsActionRow(
                        palette: palette,
                        icon: Icons.receipt_long_outlined,
                        iconBackground: palette.secondaryContainer,
                        iconColor: palette.onSecondaryContainer,
                        title: 'Booking & Order History',
                        subtitle: 'View past and upcoming reservations',
                        onTap: () => _showBookingHistoryModal(context),
                      ),
                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),
                      _SettingsToggleRow(
                        palette: palette,
                        icon: Icons.notifications_outlined,
                        iconBackground: palette.surfaceContainerLow,
                        iconColor: isDark ? palette.primary : palette.primaryContainer,
                        title: 'Push Notifications',
                        subtitle: 'Event reminders & booking alerts',
                        value: profile.notificationsEnabled,
                        onChanged: AppStateScope.read(context).setNotificationsEnabled,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Preferences & Settings Section
                _SectionLabel(title: 'Preferences & Settings', palette: palette),
                const SizedBox(height: 8),
                _SettingsCard(
                  palette: palette,
                  child: Column(
                    children: [
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: widget.themeModeNotifier,
                        builder: (context, currentMode, _) {
                          return _SettingsToggleRow(
                            palette: palette,
                            icon: isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                            iconBackground: palette.surfaceContainerLow,
                            iconColor: isDark ? palette.primary : palette.primaryContainer,
                            title: 'Dark Theme',
                            subtitle: isDark ? 'Dark mode enabled' : 'Light mode enabled',
                            value: isDark,
                            onChanged: (value) {
                              widget.themeModeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                            },
                          );
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),
                      _SettingsActionRow(
                        palette: palette,
                        icon: Icons.devices_outlined,
                        iconBackground: palette.surfaceContainerLow,
                        iconColor: palette.onSurfaceVariant,
                        title: 'Active Sessions & Devices',
                        subtitle: 'Manage signed-in devices & IPs',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SessionsScreen(),
                            ),
                          );
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),
                      _SettingsActionRow(
                        palette: palette,
                        icon: Icons.support_agent_rounded,
                        iconBackground: palette.surfaceContainerLow,
                        iconColor: palette.onSurfaceVariant,
                        title: 'Help & Policies',
                        subtitle: 'Support & Terms',
                        onTap: () async {
                          FocusManager.instance.primaryFocus?.unfocus();
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HelpPoliciesScreen(),
                            ),
                          );
                          FocusManager.instance.primaryFocus?.unfocus();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            FocusManager.instance.primaryFocus?.unfocus();
                          });
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),
                      _SettingsActionRow(
                        palette: palette,
                        icon: Icons.info_outline_rounded,
                        iconBackground: palette.surfaceContainerLow,
                        iconColor: palette.onSurfaceVariant,
                        title: 'About OneDestiny',
                        subtitle: 'App version & release notes',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AboutOneDestinyScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Log Out Action
                _SettingsCard(
                  palette: palette,
                  child: _SettingsActionRow(
                    palette: palette,
                    icon: Icons.logout_rounded,
                    iconBackground: palette.errorContainer,
                    iconColor: palette.onErrorContainer,
                    title: 'Log Out',
                    titleColor: palette.error,
                    subtitle: 'Sign out of your OneDestiny account',
                    trailingColor: palette.error,
                    hoverColor: palette.errorContainer.withValues(alpha: 0.45),
                    onTap: () => _showLogoutDialog(context),
                  ),
                ),

                const SizedBox(height: 12),

                // Delete Account Action (Preserved)
                _SettingsCard(
                  palette: palette,
                  child: _SettingsActionRow(
                    palette: palette,
                    icon: Icons.delete_forever_outlined,
                    iconBackground: palette.errorContainer,
                    iconColor: palette.onErrorContainer,
                    title: 'Delete Account',
                    titleColor: palette.error,
                    subtitle: 'Permanently remove account and all personal data',
                    trailingColor: palette.error,
                    hoverColor: palette.errorContainer.withValues(alpha: 0.45),
                    onTap: () => _showDeleteAccountDialog(context),
                  ),
                ),
                const SizedBox(height: 24),
              ],
        ),
      ),
    );
  }
  Future<String?> _pickImageFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        return image.path;
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
      if (mounted) {
        PermissionDeniedWidget.showSheet(
          context,
          child: PermissionDeniedWidget.photos(
            isCamera: source == ImageSource.camera,
            isPermanentlyDenied: true,
            onDismiss: () => Navigator.of(context).pop(),
          ),
        );
      }
    }
    return null;
  }

  Widget _buildProfileAvatarImage(String url, {required _SettingsPalette palette}) {
    Widget fallback() => Container(
          color: palette.surfaceContainer,
          alignment: Alignment.center,
          child: Icon(
            Icons.person_rounded,
            size: 40,
            color: palette.onSurfaceVariant,
          ),
        );

    if (url.trim().isEmpty) {
      return fallback();
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    } else if (url.startsWith('data:image/')) {
      try {
        final base64Str = url.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => fallback(),
        );
      } catch (_) {
        return fallback();
      }
    } else if (kIsWeb) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    } else {
      return Image.file(
        io.File(url),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    }
  }

  Future<void> _openImageEditor(BuildContext context) async {
    final appState = AppStateScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final selectedSourceUrl = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final palette = _SettingsPalette.of(isDark);

        return Container(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SheetHandle(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Choose Photo',
                        style: GoogleFonts.instrumentSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    Material(
                      color: palette.surfaceContainerLow,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  palette: palette,
                  child: Column(
                    children: [
                      _PhotoSourceRow(
                        palette: palette,
                        icon: Icons.photo_library_outlined,
                        iconBackground: palette.secondaryContainer,
                        iconColor: palette.onSecondaryContainer,
                        label: 'Gallery',
                        onTap: () async {
                          final path = await _pickImageFromSource(ImageSource.gallery);
                          if (path != null && context.mounted) {
                            Navigator.pop(context, path);
                          }
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: palette.outlineVariant),
                      _PhotoSourceRow(
                        palette: palette,
                        icon: Icons.photo_camera_outlined,
                        iconBackground: palette.surfaceContainerLow,
                        iconColor: isDark ? palette.primary : palette.primaryContainer,
                        iconBorder: Border.all(color: palette.outlineVariant, width: 1),
                        label: 'Camera',
                        onTap: () async {
                          final path = await _pickImageFromSource(ImageSource.camera);
                          if (path != null && context.mounted) {
                            Navigator.pop(context, path);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedSourceUrl == null || !mounted) return;

    // Open 1:1 Image Cropper Screen with Selected Image
    final saved = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => ImageEditorScreen(
          currentImageUrl: selectedSourceUrl,
          onSave: appState.updateProfileAvatar,
        ),
      ),
    );

    if (saved == true && mounted) {
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.darkPrimaryBurgundy,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Text('Profile photo updated successfully!'),
        ),
      );
    }
  }

  void _openLocationPicker(BuildContext context, String currentLocation) {
    FocusManager.instance.primaryFocus?.unfocus();
    final parentContext = context;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => LocationPickerBottomSheet(
        currentSelection: currentLocation,
        onLocationSelected: (locationResult) {
          AppStateScope.read(parentContext).updateLocation(locationResult);
          showLocationUpdatedSnackBar(
            parentContext,
            message: 'Location updated to ${locationResult.formattedAddress}',
          );
        },
      ),
    );
  }

  void _showEditProfileModal(BuildContext context) {
    final profile = AppStateScope.read(context).profile;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileModalSheet(
        initialName: profile.name,
        initialEmail: profile.email,
        userId: profile.userId,
      ),
    ).whenComplete(() {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  void _showBookingHistoryModal(BuildContext context) {
    AppStateScope.read(context).refreshBookings();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bookings = AppStateScope.of(context).bookings;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgSurface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

        return Container(
          height: MediaQuery.of(context).size.height * 0.65,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: bgSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHandle(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Booking & Order History',
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading(context).copyWith(fontSize: 19),
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: bookings.isEmpty
                    ? Center(child: Text('No bookings yet', style: AppTypography.subtitle(context)))
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: bookings.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _BookingHistoryTile(booking: bookings[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text('Log Out'),
            ],
          ),
          content: const Text('Are you sure you want to log out of your OneDestiny account?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await AuthService.instance.logout();
                if (!context.mounted) return;
                AppStateScope.read(context).resetAuth();
                Navigator.pop(context);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => LoginScreen(themeModeNotifier: widget.themeModeNotifier),
                  ),
                  (route) => false,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 2),
                    backgroundColor: AppColors.darkPrimaryBurgundy,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    content: const Text('Logged out successfully.'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        bool isDeleting = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: AppColors.error),
                  SizedBox(width: 10),
                  Text('Delete Account'),
                ],
              ),
              content: const Text(
                'Are you sure you want to permanently delete your OneDestiny account?\n\n'
                'This action is irreversible. All your profile information, booking requests, and chat conversations will be permanently deleted.',
                style: TextStyle(fontSize: 14, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);
                          final res = await AuthService.instance.deleteAccount();
                          if (!context.mounted) return;
                          Navigator.pop(context);

                          if (res.success) {
                            AppStateScope.read(context).resetAuth();
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => LoginScreen(themeModeNotifier: widget.themeModeNotifier),
                              ),
                              (route) => false,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 2),
                                backgroundColor: AppColors.darkPrimaryBurgundy,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                content: const Text('Your account has been deleted successfully.'),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 2),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                content: Text(
                                  res.errors.isNotEmpty
                                      ? res.errors.first
                                      : (res.message.isNotEmpty ? res.message : 'Failed to delete account. Please try again.'),
                                ),
                              ),
                            );
                          }
                        },
                  child: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Delete Account', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _EditProfileModalSheet extends StatefulWidget {
  final String initialName;
  final String initialEmail;
  final String userId;

  const _EditProfileModalSheet({
    required this.initialName,
    required this.initialEmail,
    required this.userId,
  });

  @override
  State<_EditProfileModalSheet> createState() => _EditProfileModalSheetState();
}

class _EditProfileModalSheetState extends State<_EditProfileModalSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgSurface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: bgSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHandle(),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Edit Profile Details',
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading(context).copyWith(fontSize: 19),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (widget.userId.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.accentGold),
                          const SizedBox(width: 8),
                          Text(
                            'User ID: ${widget.userId}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: AppColors.accentGold,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: widget.userId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('User ID "${widget.userId}" copied!'),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: const Icon(Icons.copy_rounded, size: 14, color: AppColors.accentGold),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _ProfileTextField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person_outline_rounded,
                borderColor: borderColor,
                validatorText: 'Please enter your name',
              ),
              const SizedBox(height: 14),
              _ProfileTextField(
                controller: _emailController,
                label: 'Email Address',
                icon: Icons.email_outlined,
                borderColor: borderColor,
                keyboardType: TextInputType.emailAddress,
                validatorText: 'Please enter email address',
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      AppStateScope.read(context).updateProfile(
                        name: _nameController.text.trim(),
                        email: _emailController.text.trim(),
                      );
                      FocusManager.instance.primaryFocus?.unfocus();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          backgroundColor: AppColors.darkPrimaryBurgundy,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          content: const Text('Profile details updated successfully!'),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBurgundy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  child: const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final Color borderColor;
  final TextInputType? keyboardType;
  final String validatorText;

  const _ProfileTextField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.borderColor,
    required this.validatorText,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.accentGold),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
      ),
      validator: (value) => value == null || value.trim().isEmpty ? validatorText : null,
    );
  }
}

class _BookingHistoryTile extends StatelessWidget {
  final BookingModel booking;

  const _BookingHistoryTile({
    required this.booking,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = booking.status == 'CONFIRMED' ? AppColors.success : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBg : AppColors.warmIvory,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryBurgundy.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.accentGold),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.title, style: AppTypography.subtitle(context).copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${booking.category} • ${booking.dateLabel}',
                  style: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(booking.amount, style: AppTypography.subtitle(context).copyWith(fontSize: 14, color: AppColors.accentGold)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  booking.status,
                  style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SettingsPalette {
  final bool isDark;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color error;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outlineVariant;
  final Color switchActiveTrack;
  final Color switchActiveThumb;

  const _SettingsPalette({
    required this.isDark,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.error,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outlineVariant,
    required this.switchActiveTrack,
    required this.switchActiveThumb,
  });

  factory _SettingsPalette.of(bool isDark) {
    if (isDark) {
      return _SettingsPalette(
        isDark: true,
        primary: AppColors.accentGold,
        onPrimary: const Color(0xFF0A0A0A),
        primaryContainer: AppColors.primaryBurgundy,
        secondary: AppColors.accentGold,
        secondaryContainer: AppColors.accentGold.withValues(alpha: 0.15),
        onSecondaryContainer: AppColors.accentGold,
        error: AppColors.error,
        errorContainer: AppColors.error.withValues(alpha: 0.15),
        onErrorContainer: AppColors.error,
        surface: AppColors.darkBackground,
        surfaceContainerLowest: AppColors.darkCardBg,
        surfaceContainerLow: AppColors.darkSurface,
        surfaceContainer: AppColors.darkSurface,
        surfaceContainerHigh: const Color(0xFF262626),
        surfaceContainerHighest: const Color(0xFF262626),
        onSurface: AppColors.darkTextPrimary,
        onSurfaceVariant: AppColors.darkTextSecondary,
        outlineVariant: AppColors.darkBorder,
        switchActiveTrack: AppColors.accentGold,
        switchActiveThumb: const Color(0xFF0A0A0A),
      );
    }
    return const _SettingsPalette(
      isDark: false,
      primary: Color(0xFF440011),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFF631424),
      secondary: Color(0xFF765B00),
      secondaryContainer: Color(0xFFFFEFD0),
      onSecondaryContainer: Color(0xFF594400),
      error: Color(0xFFBA1A1A),
      errorContainer: Color(0xFFFFDAD6),
      onErrorContainer: Color(0xFF93000A),
      surface: Color(0xFFFFF8F5),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFFF1E9),
      surfaceContainer: Color(0xFFFAEBE2),
      surfaceContainerHigh: Color(0xFFF4E5DD),
      surfaceContainerHighest: Color(0xFFEEE0D7),
      onSurface: Color(0xFF211A15),
      onSurfaceVariant: Color(0xFF554243),
      outlineVariant: Color(0xFFDBC0C1),
      switchActiveTrack: Color(0xFF631424),
      switchActiveThumb: Color(0xFFFFFFFF),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final _SettingsPalette palette;
  final Widget child;

  const _SettingsCard({
    required this.palette,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.outlineVariant, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: child,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final _SettingsPalette palette;

  const _SectionLabel({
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
          height: 16 / 12,
          letterSpacing: 0.25,
          fontWeight: FontWeight.w600,
          color: palette.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ContactInfoRow extends StatelessWidget {
  final _SettingsPalette palette;
  final IconData icon;
  final String text;
  final bool isMuted;
  final Widget? trailing;

  const _ContactInfoRow({
    required this.palette,
    required this.icon,
    required this.text,
    this.isMuted = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: palette.secondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.instrumentSans(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w400,
              color: isMuted ? palette.onSurfaceVariant : palette.onSurface,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

class _SettingsActionRow extends StatelessWidget {
  final _SettingsPalette palette;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final Color? trailingColor;
  final Color? hoverColor;
  final VoidCallback onTap;

  const _SettingsActionRow({
    required this.palette,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
    this.trailingColor,
    this.hoverColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: hoverColor ?? palette.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.instrumentSans(
                        fontSize: 14,
                        height: 20 / 14,
                        letterSpacing: 0.1,
                        fontWeight: FontWeight.w600,
                        color: titleColor ?? palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: GoogleFonts.instrumentSans(
                        fontSize: 12,
                        height: 16 / 12,
                        letterSpacing: 0.1,
                        fontWeight: FontWeight.w400,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: trailingColor ?? palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  final _SettingsPalette palette;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleRow({
    required this.palette,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.instrumentSans(
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0.1,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: GoogleFonts.instrumentSans(
                    fontSize: 12,
                    height: 16 / 12,
                    letterSpacing: 0.1,
                    fontWeight: FontWeight.w400,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _SettingsSwitch(
            palette: palette,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SettingsSwitch extends StatelessWidget {
  final _SettingsPalette palette;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitch({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? palette.switchActiveTrack : palette.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(9999),
            border: value
                ? null
                : Border.all(color: palette.outlineVariant, width: 1),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? palette.switchActiveThumb : palette.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoSourceRow extends StatelessWidget {
  final _SettingsPalette palette;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final BoxBorder? iconBorder;
  final String label;
  final VoidCallback onTap;

  const _PhotoSourceRow({
    required this.palette,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.iconBorder,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: palette.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: iconBorder,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.instrumentSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
