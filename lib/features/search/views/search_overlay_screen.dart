import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/models/vendor_model.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/app_state_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui_states/ui_states.dart';
import '../../../core/widgets/vendor_filter_bottom_sheet.dart';
import '../../vendor_detail/views/vendor_detail_screen.dart';

enum SearchOverlayMode { home, explore }

class SearchOverlayScreen extends StatefulWidget {
  final SearchOverlayMode mode;
  final Animation<double>? routeAnimation;

  const SearchOverlayScreen({
    super.key,
    this.mode = SearchOverlayMode.home,
    this.routeAnimation,
  });

  static Future<void> show(
    BuildContext context, {
    SearchOverlayMode mode = SearchOverlayMode.home,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: false,
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) =>
            SearchOverlayScreen(
              mode: mode,
              routeAnimation: animation,
            ),
        // Animate blur sigma & foreground slide inside the overlay itself so
        // BackdropFilter never snaps abruptly under an outer FadeTransition.
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            child,
      ),
    );
  }

  @override
  State<SearchOverlayScreen> createState() => _SearchOverlayScreenState();
}

class _SearchOverlayScreenState extends State<SearchOverlayScreen> {
  late final TextEditingController _searchController;
  final FocusNode _focusNode = FocusNode();
  late CurvedAnimation _backdropCurve;
  late CurvedAnimation _contentOpacity;
  late Animation<Offset> _contentSlide;

  void _bindAnimations() {
    final parent = widget.routeAnimation ?? kAlwaysCompleteAnimation;
    _backdropCurve = CurvedAnimation(
      parent: parent,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _contentOpacity = CurvedAnimation(
      parent: parent,
      curve: const Interval(0.08, 1.0, curve: Curves.easeOutCubic),
      reverseCurve: Curves.easeInCubic,
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(_contentOpacity);
  }

  @override
  void initState() {
    super.initState();
    _bindAnimations();
    final appState = AppStateScope.read(context);
    final initialQuery = widget.mode == SearchOverlayMode.home
        ? appState.homeSearchQuery
        : appState.exploreSearchQuery;
    _searchController = TextEditingController(text: initialQuery);

    if (widget.mode == SearchOverlayMode.explore &&
        appState.exploreFeed.page == 0 &&
        !appState.exploreFeed.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          appState.exploreFeed.next();
        }
      });
    }

    // Automatically focus search input and open mobile keyboard on entry.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant SearchOverlayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routeAnimation != widget.routeAnimation) {
      _backdropCurve.dispose();
      _contentOpacity.dispose();
      _bindAnimations();
    }
  }

  @override
  void dispose() {
    _backdropCurve.dispose();
    _contentOpacity.dispose();
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _closeKeyboard() {
    _focusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _closeOverlay() {
    _closeKeyboard();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _onSearchChanged(AppState appState, String value) {
    if (widget.mode == SearchOverlayMode.home) {
      appState.updateHomeSearch(value);
    } else {
      appState.updateExploreSearch(value);
    }
    if (mounted) setState(() {});
  }

  String _sortLabel(String sortBy) {
    switch (sortBy) {
      case 'price_low_high':
        return 'Price: Low to High';
      case 'price_high_low':
        return 'Price: High to Low';
      default:
        return 'Popularity';
    }
  }

  String _formatIndianPrice(double amount) {
    final intVal = amount.round();
    final str = intVal.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final buf = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      final idxFromEnd = rest.length - i;
      buf.write(rest[i]);
      if (idxFromEnd > 1 && idxFromEnd.isOdd) {
        buf.write(',');
      }
    }
    return '${buf.toString()},$lastThree';
  }

  IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('photo') || c.contains('video')) {
      return Icons.camera_alt_outlined;
    }
    if (c.contains('makeup') || c.contains('bridal')) {
      return Icons.face_retouching_natural_outlined;
    }
    if (c.contains('decor') || c.contains('floral')) {
      return Icons.local_florist_outlined;
    }
    if (c.contains('cater') || c.contains('food')) {
      return Icons.restaurant_outlined;
    }
    if (c.contains('venue') || c.contains('hall') || c.contains('lawn')) {
      return Icons.apartment_rounded;
    }
    if (c.contains('music') || c.contains('dj') || c.contains('entertain')) {
      return Icons.music_note_rounded;
    }
    return Icons.storefront_outlined;
  }

  void _openFilterSheet(AppState appState) {
    _closeKeyboard();
    final isHome = widget.mode == SearchOverlayMode.home;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VendorFilterBottomSheet(
        currentMinPrice: isHome ? appState.homeMinPrice : appState.exploreMinPrice,
        currentMaxPrice: isHome ? appState.homeMaxPrice : appState.exploreMaxPrice,
        currentSortBy: isHome ? appState.homeSortBy : appState.exploreSortBy,
        currentSelectedDate:
            isHome ? appState.homeSelectedDate : appState.exploreSelectedDate,
        onApply: ({
          required minPrice,
          required maxPrice,
          required sortBy,
          selectedDate,
        }) {
          if (isHome) {
            appState.applyHomeFilters(
              minPrice: minPrice,
              maxPrice: maxPrice,
              sortBy: sortBy,
              selectedDate: selectedDate,
            );
          } else {
            appState.applyExploreFilters(
              minPrice: minPrice,
              maxPrice: maxPrice,
              sortBy: sortBy,
              selectedDate: selectedDate,
            );
          }
        },
        onReset: () {
          if (isHome) {
            appState.resetHomeFilters();
          } else {
            appState.resetExploreFilters();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isHome = widget.mode == SearchOverlayMode.home;

    final List<VendorModel> results = isHome
        ? appState.filteredTrendingVendors
        : appState.filteredExploreVendors;
    final bool isFilterActive =
        isHome ? appState.isHomeFilterActive : appState.isExploreFilterActive;
    final String sortBy = isHome ? appState.homeSortBy : appState.exploreSortBy;
    final DateTime? selectedDate =
        isHome ? appState.homeSelectedDate : appState.exploreSelectedDate;
    final String query =
        isHome ? appState.homeSearchQuery : appState.exploreSearchQuery;
    final bool isExploreLoading =
        !isHome && appState.exploreFeed.page == 0 && appState.exploreFeed.error == null;

    final categories = appState.categories
        .where((c) => c.title.toLowerCase() != 'more')
        .toList(growable: false);

    final backdropBase =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final targetBackdropAlpha = isDark ? 0.86 : 0.82;
    final circleBg = isDark ? AppColors.darkCardBg : AppColors.warmIvory;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final activePillBorder =
        isDark ? AppColors.accentGold : AppColors.primaryBurgundy;
    final sortLabelColor =
        isDark ? AppColors.accentGold : const Color(0xFF9A7B2C);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        _closeKeyboard();
      },
      child: Stack(
        children: [
          // Progressive Frosted Glass Blur Background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _backdropCurve,
              builder: (context, child) {
                final progress = _backdropCurve.value.clamp(0.0, 1.0);
                final sigma = (14.0 * progress).clamp(0.001, 14.0);
                return ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: ColoredBox(
                      color: backdropBase.withValues(
                        alpha: targetBackdropAlpha * progress,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          FadeTransition(
            opacity: _contentOpacity,
            child: SlideTransition(
              position: _contentSlide,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                resizeToAvoidBottomInset: false,
                body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Back Button + Pill Search Input
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Material(
                          color: circleBg,
                          shape: CircleBorder(
                            side: BorderSide(color: borderColor, width: 1),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _closeOverlay,
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCardBg : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: activePillBorder,
                                width: 1.3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: isDark ? 0.28 : 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 14),
                                Icon(
                                  Icons.search_rounded,
                                  size: 19,
                                  color: activePillBorder,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _focusNode,
                                    autofocus: true,
                                    textInputAction: TextInputAction.search,
                                    onChanged: (v) =>
                                        _onSearchChanged(appState, v),
                                    onSubmitted: (_) => _closeKeyboard(),
                                    onEditingComplete: _closeKeyboard,
                                    style: AppTypography.description(context)
                                        .copyWith(fontSize: 13.5),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Search venues, decor, photo...',
                                      hintStyle: AppTypography.description(
                                        context,
                                        isSecondary: true,
                                      ).copyWith(fontSize: 13.5),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                        minWidth: 32, minHeight: 32),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      _onSearchChanged(appState, '');
                                    },
                                  ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => _openFilterSheet(appState),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 8),
                                          child: Icon(
                                            Icons.tune_rounded,
                                            size: 18,
                                            color: isFilterActive
                                                ? AppColors.accentGold
                                                : activePillBorder,
                                          ),
                                        ),
                                        if (isFilterActive)
                                          Positioned(
                                            top: 7,
                                            right: 8,
                                            child: Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: AppColors.accentGold,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Category Chips Row
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: categories.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final isAll = index == 0;
                        final cat = isAll ? null : categories[index - 1];
                        final String label = isAll ? 'All' : cat!.title;
                        final bool isSelected = isHome
                            ? appState.homeSelectedCategoryId ==
                                (isAll ? 'all' : cat!.id)
                            : appState.exploreSelectedCategory == label;

                        final selectedBg = isDark
                            ? AppColors.accentGold
                            : AppColors.accentGold.withValues(alpha: 0.28);
                        final selectedFg = isDark
                            ? Colors.black
                            : AppColors.lightTextPrimary;

                        return Material(
                          color: isSelected
                              ? selectedBg
                              : (isDark ? AppColors.darkCardBg : Colors.white),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.accentGold
                                  : borderColor,
                              width: isSelected ? 1.2 : 1.0,
                            ),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () {
                              if (isHome) {
                                appState.selectHomeCategory(
                                    isAll ? 'all' : cat!.id);
                              } else {
                                appState.selectExploreCategory(label);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSelected) ...[
                                    Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: isDark
                                          ? Colors.black
                                          : const Color(0xFF8C6B1F),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? selectedFg
                                          : (isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.lightTextPrimary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // 3. Results Count & Sort Status Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            isExploreLoading
                                ? 'Searching vendors...'
                                : '${results.length} ${results.length == 1 ? 'result' : 'results'} available',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.description(context).copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: GestureDetector(
                            onTap: () => _openFilterSheet(appState),
                            child: Text(
                              'Sorted by ${_sortLabel(sortBy)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: sortLabelColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (selectedDate != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color:
                                  AppColors.accentGold.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.event_available_rounded,
                                size: 14, color: AppColors.accentGold),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Available on ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentGold,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                if (isHome) {
                                  appState.setHomeDateFilter(null);
                                } else {
                                  appState.setExploreDateFilter(null);
                                }
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                child: Text(
                                  'Clear',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accentGold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 4. Search Results List
                  Expanded(
                    child: isExploreLoading
                        ? const Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: EdgeInsets.only(top: 40),
                              child: CircularProgressIndicator(
                                color: AppColors.accentGold,
                              ),
                            ),
                          )
                        : results.isEmpty
                            ? NoSearchResultsWidget(
                                centered: false,
                                searchQuery: query,
                                onClearFilters: () {
                                  _searchController.clear();
                                  if (isHome) {
                                    appState.resetHomeFilters(clearSearch: true);
                                  } else {
                                    appState.resetExploreFilters(
                                        clearSearch: true);
                                  }
                                },
                              )
                            : ListView.separated(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  20 + MediaQuery.viewInsetsOf(context).bottom,
                                ),
                                itemCount: results.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final vendor = results[index];
                                  return _SearchResultRowCard(
                                    vendor: vendor,
                                    categoryIcon: _categoryIcon(vendor.category),
                                    priceText: vendor.startingPrice > 0
                                        ? '₹${_formatIndianPrice(vendor.startingPrice)}+'
                                        : 'Price on request',
                                    isDark: isDark,
                                    onTap: () {
                                      _closeKeyboard();
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => VendorDetailScreen(
                                              vendor: vendor),
                                        ),
                                      );
                                    },
                                  );
                                },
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
    );
  }
}

class _SearchResultRowCard extends StatelessWidget {
  final VendorModel vendor;
  final IconData categoryIcon;
  final String priceText;
  final bool isDark;
  final VoidCallback onTap;

  const _SearchResultRowCard({
    required this.vendor,
    required this.categoryIcon,
    required this.priceText,
    required this.isDark,
    required this.onTap,
  });

  Widget _buildIconFallback() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: isDark ? 0.16 : 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(
        categoryIcon,
        size: 24,
        color: isDark ? AppColors.accentGold : const Color(0xFF9A7B2C),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.94)
        : Colors.white.withValues(alpha: 0.94);
    final borderColor = isDark
        ? AppColors.darkBorder
        : AppColors.lightBorder.withValues(alpha: 0.85);
    final subtitle = [vendor.category, vendor.location]
        .where((e) => e.trim().isNotEmpty)
        .join(' • ');

    return Material(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (vendor.imageUrl.trim().isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    vendor.imageUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildIconFallback(),
                  ),
                )
              else
                _buildIconFallback(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vendor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subtitle(context).copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.description(
                          context,
                          isSecondary: true,
                        ).copyWith(fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (vendor.isTrending) ...[
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColors.accentGold,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            priceText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.description(context).copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.accentGold
                                  : const Color(0xFF9A7B2C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
