import 'package:flutter/material.dart';
import '../state/page_feed.dart';

class PagedScrollView<T> extends StatefulWidget {
  const PagedScrollView(
      {super.key, required this.feed, required this.slivers, this.onRefresh});
  final Future<void> Function()? onRefresh;
  final PageFeed<T> feed;
  final List<Widget> slivers;

  @override
  State<PagedScrollView<T>> createState() => _PagedScrollViewState<T>();
}

class _PagedScrollViewState<T> extends State<PagedScrollView<T>> {
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_check);
  }

  void _check() {
    final feed = widget.feed;
    if (_scroll.hasClients &&
        _scroll.position.hasContentDimensions &&
        _scroll.position.extentAfter < 350 &&
        feed.page > 0 &&
        feed.error == null) {
      feed.next();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = widget.feed;
    // Fill tall screens and advance past pages hidden by local filters.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check();
    });
    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? feed.refresh,
      child: CustomScrollView(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        slivers: [
          ...widget.slivers,
          if (feed.page > 0 && (feed.loading || feed.error != null))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: feed.error != null
                      ? TextButton.icon(
                          onPressed: feed.refreshFailed
                              ? widget.onRefresh ?? feed.revalidate
                              : feed.next,
                          icon: const Icon(Icons.refresh),
                          label: Text(feed.refreshFailed
                              ? 'Retry refresh'
                              : 'Retry loading more'),
                        )
                      : const CircularProgressIndicator.adaptive(),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}
