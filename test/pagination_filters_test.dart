import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/models/booking_model.dart';
import 'package:one_destiny_customer_app/core/models/vendor_model.dart';
import 'package:one_destiny_customer_app/core/network/api_response.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';

class _Repository extends MockAppRepository {
  final vendors = <(String?, int, int)>[];
  final bookings = <(String?, int)>[];

  @override
  Future<PagedResponse<VendorModel>> searchVendors({
    String? query,
    String? categoryId,
    String? city,
    double? minPrice,
    double? maxPrice,
    String? sortBy,
    int page = 1,
    int pageSize = 20,
  }) async {
    vendors.add((query, page, pageSize));
    return PagedResponse(page: page, hasNextPage: page == 1);
  }

  @override
  Future<PagedResponse<BookingModel>> getBookings(
      {int page = 1, String? status}) async {
    bookings.add((status, page));
    return PagedResponse(page: page, hasNextPage: page == 1);
  }
}

void main() {
  testWidgets('Explore debounces searches and restarts pagination',
      (tester) async {
    final repo = _Repository();
    final state = AppState(repository: repo);
    await tester.pump();
    await state.exploreFeed.next();
    await state.exploreFeed.next();
    state.updateExploreSearch('ph');
    state.updateExploreSearch('photo');
    await tester.pump(const Duration(milliseconds: 350));
    expect(repo.vendors, [('', 1, 20), ('', 2, 20), ('photo', 1, 20)]);
    state.dispose();
  });

  testWidgets('booking status and refresh start at page one', (tester) async {
    final repo = _Repository();
    final state = AppState(repository: repo);
    await tester.pump();
    await state.bookingFeed.next();
    state.selectBookingStatus('PENDING');
    await tester.pump();
    await state.bookingFeed.next();
    await state.bookingFeed.refresh();
    state.selectBookingStatus('ALL');
    await tester.pump();
    // Both initial load and returning to All check active bookings beyond page one.
    const activeChecks = [
      ('PENDING', 1),
      ('CONFIRMED', 1),
      ('TENTATIVE', 1),
      ('PENDING', 2),
      ('CONFIRMED', 2),
      ('TENTATIVE', 2),
    ];
    expect(repo.bookings, [
      (null, 1),
      ...activeChecks,
      (null, 2),
      // Selecting a filter revalidates both loaded history pages.
      (null, 1),
      ('PENDING', 1),
      (null, 2),
      ('PENDING', 2),
      ('PENDING', 1),
      (null, 1),
      ...activeChecks,
    ]);
    state.dispose();
  });
}
