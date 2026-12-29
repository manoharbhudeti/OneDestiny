import '../network/api_response.dart';
import '../ui_states/utils/error_message_mapper.dart';

class PageFeed<T> {
  PageFeed(this.fetch, this.id, this.notify);
  final Future<PagedResponse<T>> Function(int page) fetch;
  final String Function(T item) id;
  final void Function() notify;
  List<T> items = [];
  int _generation = 0;
  int page = 0;
  bool loading = false;
  bool refreshing = false;
  bool refreshFailed = false;
  bool hasMore = true;
  String? error;

  void reset() {
    _generation++;
    items = [];
    page = 0;
    refreshing = false;
    refreshFailed = false;
    loading = false;
    hasMore = true;
    error = null;
  }

  Future<void> refresh() {
    reset();
    return next();
  }

  // Replace the loaded window only after every page has succeeded.
  Future<void> revalidate() async {
    if (page == 0) return refresh();
    final generation = ++_generation;
    final last = loading && !refreshing ? page + 1 : page;
    refreshing = true;
    refreshFailed = false;
    loading = true;
    error = null;
    try {
      final updated = <String, T>{};
      for (var number = 1; number <= last; number++) {
        final result = await fetch(number);
        if (generation != _generation) return;
        if (result.page != number) throw StateError('Unexpected page');
        for (final item in result.items) {
          updated[id(item)] = item;
        }
        if (!result.hasNextPage || number == last) {
          items = updated.values.toList();
          page = number;
          hasMore = result.hasNextPage;
          break;
        }
      }
    } catch (e) {
      if (generation == _generation) {
        refreshFailed = true;
        error = ErrorMessageMapper.map(e);
      }
    } finally {
      if (generation == _generation) {
        refreshing = false;
        loading = false;
        notify();
      }
    }
  }

  Future<void> next() async {
    if (loading || !hasMore) return;
    final generation = _generation;
    loading = true;
    error = null;
    notify();
    try {
      final result = await fetch(page + 1);
      if (generation != _generation) return;
      if (result.page != page + 1) throw StateError('Unexpected page');
      final seen = items.map(id).toSet();
      items = [...items, ...result.items.where((item) => seen.add(id(item)))];
      page = result.page;
      hasMore = result.hasNextPage;
    } catch (e) {
      if (generation == _generation) error = ErrorMessageMapper.map(e);
    } finally {
      if (generation == _generation) {
        loading = false;
        notify();
      }
    }
  }
}
