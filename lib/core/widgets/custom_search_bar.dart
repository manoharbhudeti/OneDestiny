import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class CustomSearchBar extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final TextInputAction textInputAction;
  final VoidCallback? onFilterTap;
  final bool isFilterActive;

  const CustomSearchBar({
    super.key,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.textInputAction = TextInputAction.search,
    this.onFilterTap,
    this.isFilterActive = false,
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  FocusNode? _ownFocusNode;
  bool _isFocused = false;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _ownFocusNode!;

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {
      _isFocused = _effectiveFocusNode.hasFocus;
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _ownFocusNode = FocusNode();
    }
    _effectiveFocusNode.addListener(_onFocusChanged);
    _isFocused = _effectiveFocusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant CustomSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _ownFocusNode == null) {
        _ownFocusNode = FocusNode();
      }
      _effectiveFocusNode.addListener(_onFocusChanged);
      _isFocused = _effectiveFocusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_onFocusChanged);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = isDark ? AppColors.darkCardBg : AppColors.warmIvory;
    final unselectedBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final iconColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.fastOutSlowIn,
      height: 44,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isFocused ? AppColors.accentGold : unselectedBorder,
          width: _isFocused ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: _isFocused
                ? AppColors.accentGold.withValues(alpha: 0.18)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: _isFocused ? 8 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          AnimatedScale(
            duration: const Duration(milliseconds: 200),
            scale: _isFocused ? 1.1 : 1.0,
            child: Icon(
              Icons.search_rounded,
              color: _isFocused ? primaryColor : iconColor,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              focusNode: _effectiveFocusNode,
              controller: widget.controller,
              readOnly: widget.readOnly || widget.onTap != null,
              onTap: widget.onTap,
              textInputAction: widget.textInputAction,
              onChanged: widget.onChanged,
              onSubmitted: (value) {
                _effectiveFocusNode.unfocus();
                FocusManager.instance.primaryFocus?.unfocus();
                widget.onSubmitted?.call(value);
              },
              onEditingComplete: () {
                _effectiveFocusNode.unfocus();
                FocusManager.instance.primaryFocus?.unfocus();
              },
              style: AppTypography.description(context).copyWith(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search vendors, photographers, decorators...',
                hintStyle: AppTypography.description(context, isSecondary: true).copyWith(fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: widget.onFilterTap,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.isFilterActive
                          ? AppColors.accentGold.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      color: widget.isFilterActive ? AppColors.accentGold : primaryColor,
                      size: 18,
                    ),
                  ),
                  if (widget.isFilterActive)
                    Positioned(
                      top: 6,
                      right: 6,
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
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
