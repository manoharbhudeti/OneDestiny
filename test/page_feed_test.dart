import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/network/api_response.dart';
import 'package:one_destiny_customer_app/core/state/page_feed.dart';
import 'package:one_destiny_customer_app/core/widgets/paged_scroll_view.dart';

void main() {
  test('ignores overlapping requests and stale responses after reset',
      () async {
    final calls = <Completer<PagedResponse<String>>>[];
    final feed = PageFeed<String>((page) {
      calls.add(Completer());
      return calls.last.future;
    }, (s) => s, () {});
    final old = feed.next();
    await feed.next();
    expect(calls.length, 1);
    final current = feed.refresh();
    calls.last.complete(const PagedResponse(items: ['new']));
    await current;
    calls.first
        .complete(const PagedResponse(items: ['old'], hasNextPage: true));
    await old;
    expect(feed.items, ['new']);
    expect(feed.hasMore, isFalse);
  });

  testWidgets('scroll loads next page, retries, deduplicates and stops',
      (tester) async {
    final calls = <int>[];
    final revision = ValueNotifier(0);
    final feed = PageFeed<int>((page) async {
      calls.add(page);
      if (page == 1) {
        return PagedResponse(
            items: List.generate(20, (i) => i), hasNextPage: true);
      }
      if (calls.length == 2) throw TimeoutException('timeout');
      return const PagedResponse(page: 2, items: [19, 20]);
    }, (i) => i.toString(), () => revision.value++);
    await feed.next();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ValueListenableBuilder(
      valueListenable: revision,
      builder: (_, value, child) => PagedScrollView(feed: feed, slivers: [
        SliverList.builder(
            itemCount: feed.items.length,
            itemBuilder: (_, i) =>
                SizedBox(height: 60, child: Text('Row ${feed.items[i]}'))),
      ]),
    ))));
    expect(calls, [1]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -660));
    await tester.pumpAndSettle();
    expect(calls, [1, 2]);
    expect(feed.items.length, 20);
    await tester.ensureVisible(find.text('Retry loading more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry loading more'));
    await tester.pumpAndSettle();
    expect(feed.items, List.generate(21, (i) => i));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(calls, [1, 2, 2]);
  });
}
