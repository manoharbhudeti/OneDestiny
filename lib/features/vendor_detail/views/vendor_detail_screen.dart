import '../widgets/vendor_portfolio_section.dart';
import '../../../core/models/vendor_detail_models.dart';
import 'package:flutter/material.dart';

import '../../../core/models/vendor_model.dart';
import '../../../core/state/app_state_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/services/vendor_whatsapp.dart';

import '../../reviews/views/vendor_reviews_screen.dart';
import '../../../core/ui_states/ui_states.dart';
import '../../../core/widgets/booking_request_dialog.dart';

class VendorDetailScreen extends StatelessWidget {
  final VendorModel vendor;

  const VendorDetailScreen({
    super.key,
    required this.vendor,
  });

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final currentVendor = appState.vendorById(vendor.id) ?? vendor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = isDark ? AppColors.darkCardBg : AppColors.warmIvory;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final reviews = appState.reviewsForVendor(currentVendor.id);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    currentVendor.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                      child: const Icon(Icons.image_not_supported_outlined, color: AppColors.accentGold, size: 42),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.1),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            currentVendor.category.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          currentVendor.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.heading(context, customColor: Colors.white).copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: currentVendor.isFavorite ? 'Remove favorite' : 'Save vendor',
                onPressed: () => AppStateScope.read(context).toggleFavorite(currentVendor.id),
                icon: Icon(
                  currentVendor.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: currentVendor.isFavorite ? AppColors.accentGold : Colors.white,
                ),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  if (currentVendor.hasActiveBooking || appState.hasActiveBookingForVendor(currentVendor.id)) ...[
                    Builder(builder: (context) {
                      final activeBooking = appState.getActiveBookingForVendor(currentVendor.id);
                      final status = currentVendor.bookingStatus ?? activeBooking?.status;
                      final isConfirmed = status?.toUpperCase() == 'CONFIRMED';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2C2415) : const Color(0xFFFFF9E6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isConfirmed ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                              color: AppColors.accentGold,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isConfirmed ? 'Booking Confirmed' : 'Booking Request Pending',
                                    style: AppTypography.subtitle(context).copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppColors.accentGold : const Color(0xFF8A6D05),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isConfirmed
                                        ? 'You have a confirmed booking with this vendor.'
                                        : 'You have already submitted a booking request. Waiting for vendor response.',
                                    style: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => VendorReviewsScreen(vendor: currentVendor),
                            ),
                          );
                        },
                        child: _InfoPill(
                          icon: Icons.star_rounded,
                          label: '${currentVendor.rating.toStringAsFixed(1)} (${reviews.length})',
                        ),
                      ),
                      const SizedBox(width: 10),
                      _InfoPill(icon: Icons.location_on_outlined, label: '${currentVendor.distanceKm} km'),
                      const SizedBox(width: 10),
                      Expanded(child: _InfoPill(icon: Icons.currency_rupee_rounded, label: currentVendor.formattedPrice)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text('Overview', style: AppTypography.subtitle(context).copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    '${currentVendor.name} offers premium ${currentVendor.category.toLowerCase()} services for weddings, birthdays, corporate events, and private celebrations around ${currentVendor.location}.',
                    style: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Customer Reviews', style: AppTypography.subtitle(context).copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => VendorReviewsScreen(vendor: currentVendor),
                            ),
                          );
                        },
                        child: const Text('View All ›', style: TextStyle(color: AppColors.accentGold, fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VendorReviewsScreen(vendor: currentVendor),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.rate_review_rounded, color: AppColors.accentGold, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${currentVendor.rating.toStringAsFixed(1)} out of 5.0 Star Rating',
                                  style: AppTypography.subtitle(context).copyWith(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Based on ${reviews.isEmpty ? 'verified customer' : '${reviews.length} verified'} reviews',
                                  style: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.accentGold),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _VendorOfferings(
                    key: ValueKey(currentVendor.id),
                    vendor: currentVendor,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            border: Border(top: BorderSide(color: borderColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openVendorWhatsApp(context, currentVendor.id),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('WhatsApp'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: BorderSide(color: AppColors.accentGold.withValues(alpha: 0.8)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Builder(builder: (context) {
                final hasActiveBooking = currentVendor.hasActiveBooking ||
                    appState.hasActiveBookingForVendor(currentVendor.id);
                final activeBooking = appState.getActiveBookingForVendor(currentVendor.id);
                final status = currentVendor.bookingStatus ?? activeBooking?.status;
                final isConfirmed = status?.toUpperCase() == 'CONFIRMED';

                return Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (hasActiveBooking) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'A booking request already exists with ${currentVendor.name} (${status ?? "Pending"}).',
                              style: AppTypography.description(context),
                            ),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                        return;
                      }

                      final booked = await showBookingRequestDialog(context, currentVendor);
                      if (!context.mounted || !booked) return;
                      SuccessStateWidget.showSheet(
                        context,
                        title: 'Booking Request Sent!',
                        description:
                            'Your booking request has been submitted to ${currentVendor.name}.\n\n⚠️ Safety Note: Do not pay advance amounts upfront without vendor confirmation.',
                        primaryActionLabel: 'Done',
                        onPrimaryAction: () {
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                      );
                    },
                    icon: Icon(
                      hasActiveBooking
                          ? (isConfirmed ? Icons.check_circle_rounded : Icons.hourglass_top_rounded)
                          : Icons.event_available_rounded,
                    ),
                    label: Text(
                      hasActiveBooking
                          ? (isConfirmed ? 'Booked' : 'Booking Requested')
                          : 'Book Now',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasActiveBooking
                          ? (isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE2DDD8))
                          : primaryColor,
                      foregroundColor: hasActiveBooking
                          ? (isDark ? AppColors.accentGold : AppColors.primaryBurgundy)
                          : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBg : AppColors.warmIvory,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.accentGold),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.description(context).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final Color surfaceColor;
  final Color borderColor;

  const _PackageTile({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.surfaceColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium_rounded, color: AppColors.accentGold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.subtitle(context).copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(price, style: AppTypography.subtitle(context, customColor: Theme.of(context).colorScheme.primary).copyWith(fontSize: 13)),
        ],
      ),
    );
  }
}

class _VendorOfferings extends StatefulWidget {
  final VendorModel vendor;
  final Color surfaceColor;
  final Color borderColor;

  const _VendorOfferings({
    super.key,
    required this.vendor,
    required this.surfaceColor,
    required this.borderColor,
  });

  @override
  State<_VendorOfferings> createState() => _VendorOfferingsState();
}

class _VendorOfferingsState extends State<_VendorOfferings> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late Future<List<VendorServiceItem>> services;
  late Future<List<VendorPortfolioItem>> albums;

  @override
  void initState() {
    super.initState();
    final state = AppStateScope.read(context);
    services = state.vendorServices(widget.vendor.id);
    albums = state.getVendorPortfolio(widget.vendor);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = AppStateScope.read(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<List<VendorPortfolioItem>>(
          future: albums,
          builder: (context, snapshot) => VendorPortfolioSection(
            albums: snapshot.data ?? const [],
            isLoading: snapshot.connectionState == ConnectionState.waiting,
            errorMessage: snapshot.hasError ? 'Unable to load portfolio.' : null,
            onRetry: () => setState(() => albums = state.getVendorPortfolio(widget.vendor)),
          ),
        ),
        const SizedBox(height: 24),
        Text('Plans', style: AppTypography.subtitle(context).copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        FutureBuilder<List<VendorServiceItem>>(
          future: services,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton.icon(
                onPressed: () => setState(() => services = state.vendorServices(widget.vendor.id)),
                icon: const Icon(Icons.refresh),
                label: const Text('Unable to load plans. Retry'),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data!.isEmpty) return const Text('No plans published yet.');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final service in snapshot.data!) ...[
                  Text(service.name, style: AppTypography.subtitle(context)),
                  if (service.description.isNotEmpty) Text(service.description),
                  if (service.packages.isEmpty) const Text('No plans published yet.'),
                  for (final plan in service.packages) ...[
                    const SizedBox(height: 10),
                    _PackageTile(
                      title: {plan.name, plan.tier}.where((s) => s.isNotEmpty).join(' · '),
                      subtitle: [
                        if (plan.description.isNotEmpty) plan.description,
                        for (final item in plan.includedItems) '• $item',
                      ].join('\n'),
                      price: plan.formattedPrice,
                      surfaceColor: widget.surfaceColor,
                      borderColor: widget.borderColor,
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
