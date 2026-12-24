import 'dart:typed_data';
import 'dart:async';

import '../network/api_response.dart';
import '../ui_states/utils/error_message_mapper.dart';
import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../models/booking_model.dart';
import '../models/category_model.dart';
import '../models/chat_model.dart';
import '../models/event_model.dart';
import '../models/flash_card_model.dart';
import '../models/help_policy_model.dart';
import '../models/notification_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/user_profile_model.dart';
import '../models/vendor_detail_models.dart';
import '../models/vendor_model.dart';
import '../repositories/app_repository.dart';
import '../services/auth_storage_service.dart';
import '../services/location_service.dart';

class AppState extends ChangeNotifier {
  AppState({AppRepository? repository}) : _repository = repository ?? ApiAppRepository() {
    _flashCards = List<FlashCardModel>.of(MockData.flashCards);
    _events = List<EventModel>.of(MockData.events);
    _categories = [];
    _popularServices = [];
    _nearbyVendors = [];
    _trendingVendors = [];
    _profile = const UserProfileModel(
      name: '',
      mobile: '',
      email: '',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      notificationsEnabled: true,
    );
    _bookings = [];
    _conversations = [];
    _reviews = _repository.getReviews();
    _notifications = _repository.getNotifications();
    _faqs = _repository.getFaqs();
    _cancellationTiers = _repository.getCancellationTiers();
    _policySections = _repository.getPolicySections();

    // Trigger initial async data fetch from backend
    loadInitialData();
  }

  final AppRepository _repository;

  List<FlashCardModel> _flashCards = [];
  List<EventModel> _events = [];
  List<CategoryModel> _categories = [];
  List<ServiceModel> _popularServices = [];
  List<VendorModel> _nearbyVendors = [];
  List<VendorModel> _trendingVendors = [];
  UserProfileModel _profile = const UserProfileModel(
    name: '',
    mobile: '',
    email: '',
    avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
    notificationsEnabled: true,
  );
  List<BookingModel> _bookings = [];
  List<ChatConversationModel> _conversations = [];
  List<ReviewModel> _reviews = [];
  List<NotificationModel> _notifications = [];
  List<FaqItem> _faqs = [];
  List<CancellationTier> _cancellationTiers = [];
  List<PolicySection> _policySections = [];
  final Map<String, List<ChatMessageModel>> _messagesByConversation = {};
  final Set<String> _loadingMessageThreads = {};

  bool _isLoadingInitial = true;
  bool _isLoadingVendors = false;
  bool _isLoadingBookings = false;
  bool _isLoadingChat = false;

  String? _vendorsError;
  String? _bookingsError;
  String? _chatError;

  String _homeSelectedCategoryId = 'all';
  String _homeSearchQuery = '';
  String _exploreSelectedCategory = 'All';
  String _exploreSearchQuery = '';
  String _chatSearchQuery = '';
  String _activeLocation = 'Hyderabad, India';

  // Home Filter Parameters
  double _homeMinPrice = 0.0;
  double _homeMaxPrice = 500000.0;
  double _homeMinRating = 0.0;
  String _homeSortBy = 'popular';
  DateTime? _homeSelectedDate;

  // Explore Filter Parameters
  double _exploreMinPrice = 0.0;
  double _exploreMaxPrice = 500000.0;
  double _exploreMinRating = 0.0;
  String _exploreSortBy = 'popular';
  DateTime? _exploreSelectedDate;

  List<FlashCardModel> get flashCards => List.unmodifiable(_flashCards);
  List<EventModel> get events => List.unmodifiable(_events);
  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<ServiceModel> get popularServices => List.unmodifiable(_popularServices);
  List<VendorModel> get nearbyVendors => List.unmodifiable(_nearbyVendors);
  List<VendorModel> get trendingVendors => List.unmodifiable(_trendingVendors);
  List<BookingModel> get bookings => List.unmodifiable(_bookings);
  UserProfileModel get profile => _profile;
  String get activeLocation => _activeLocation;
  int get conversationCount => _conversations.length;
  bool get isLoadingInitial => _isLoadingInitial;
  bool get isLoadingVendors => _isLoadingVendors;
  bool get isLoadingBookings => _isLoadingBookings;
  bool get isLoadingChat => _isLoadingChat;
  String? get vendorsError => _vendorsError;
  String? get bookingsError => _bookingsError;
  String? get chatError => _chatError;

  void clearVendorsError() {
    _vendorsError = null;
    notifyListeners();
  }

  void clearBookingsError() {
    _bookingsError = null;
    notifyListeners();
  }

  void clearChatError() {
    _chatError = null;
    notifyListeners();
  }

  List<NotificationModel> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;
  int get unreadChatCount => _conversations.fold<int>(0, (sum, item) => sum + item.unreadCount);

  List<FaqItem> get faqs => List.unmodifiable(_faqs);
  List<CancellationTier> get cancellationTiers => List.unmodifiable(_cancellationTiers);
  List<PolicySection> get policySections => List.unmodifiable(_policySections);

  List<ReviewModel> reviewsForVendor(String vendorId) {
    return List.unmodifiable(_reviews.where((r) => r.vendorId == vendorId).toList());
  }

  void markNotificationAsRead(String notificationId) {
    _notifications = _notifications.map((n) {
      if (n.id == notificationId) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList(growable: false);
    notifyListeners();
  }

  void markAllNotificationsAsRead() {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList(growable: false);
    notifyListeners();
  }

  String get greeting {
    if (_profile.name.isNotEmpty && _profile.name != 'User') {
      return 'Hello, ${_profile.name} 👋';
    }
    return 'Welcome to OneDestiny 👋';
  }
  String get homeSearchQuery => _homeSearchQuery;
  String get exploreSearchQuery => _exploreSearchQuery;
  String get homeSelectedCategoryId => _homeSelectedCategoryId;
  String get exploreSelectedCategory => _exploreSelectedCategory;

  // Home filter getters
  DateTime? get homeSelectedDate => _homeSelectedDate;
  double get homeMinPrice => _homeMinPrice;
  double get homeMaxPrice => _homeMaxPrice;
  double get homeMinRating => _homeMinRating;
  String get homeSortBy => _homeSortBy;
  bool get isHomeFilterActive =>
      _homeMinPrice > 0 ||
      _homeMaxPrice < 500000 ||
      _homeMinRating > 0 ||
      _homeSortBy != 'popular' ||
      _homeSelectedDate != null;

  // Explore filter getters
  DateTime? get exploreSelectedDate => _exploreSelectedDate;
  double get exploreMinPrice => _exploreMinPrice;
  double get exploreMaxPrice => _exploreMaxPrice;
  double get exploreMinRating => _exploreMinRating;
  String get exploreSortBy => _exploreSortBy;
  bool get isExploreFilterActive =>
      _exploreMinPrice > 0 ||
      _exploreMaxPrice < 500000 ||
      _exploreMinRating > 0 ||
      _exploreSortBy != 'popular' ||
      _exploreSelectedDate != null;

  List<VendorModel> get allVendors {
    final map = <String, VendorModel>{};
    for (final v in _trendingVendors) {
      map[v.id] = v;
    }
    for (final v in _nearbyVendors) {
      map[v.id] = v;
    }
    if (map.isEmpty) {
      for (final v in MockData.trendingVendors) {
        map[v.id] = v;
      }
      for (final v in MockData.nearbyVendors) {
        map[v.id] = v;
      }
    }
    return map.values.toList();
  }

  List<VendorModel> get favoriteVendors =>
      allVendors.where((vendor) => vendor.isFavorite).toList(growable: false);

  List<VendorModel> get filteredTrendingVendors {
    final source = _trendingVendors.isNotEmpty ? _trendingVendors : allVendors;
    final list = source.where((vendor) {
      final matchesQuery = _matchesQuery(vendor, _homeSearchQuery);
      final matchesCat = _matchesCategoryId(vendor, _homeSelectedCategoryId);
      final matchesPrice = vendor.startingPrice >= _homeMinPrice && vendor.startingPrice <= _homeMaxPrice;
      final matchesRating = vendor.rating >= _homeMinRating;
      final matchesDate = vendor.isAvailableOnDate(_homeSelectedDate);
      return matchesQuery && matchesCat && matchesPrice && matchesRating && matchesDate;
    }).toList();

    if (_homeSortBy == 'price_low_high') {
      list.sort((a, b) => a.startingPrice.compareTo(b.startingPrice));
    } else if (_homeSortBy == 'price_high_low') {
      list.sort((a, b) => b.startingPrice.compareTo(a.startingPrice));
    } else if (_homeSortBy == 'rating_high') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return List.unmodifiable(list);
  }

  List<VendorModel> get filteredExploreVendors {
    final source = allVendors.isNotEmpty
        ? allVendors
        : [...MockData.trendingVendors, ...MockData.nearbyVendors];
    final list = source.where((vendor) {
      final matchesQuery = _matchesQuery(vendor, _exploreSearchQuery);
      final matchesCat = _matchesCategoryName(vendor, _exploreSelectedCategory);
      final matchesPrice = vendor.startingPrice >= _exploreMinPrice && vendor.startingPrice <= _exploreMaxPrice;
      final matchesRating = vendor.rating >= _exploreMinRating;
      final matchesDate = vendor.isAvailableOnDate(_exploreSelectedDate);
      return matchesQuery && matchesCat && matchesPrice && matchesRating && matchesDate;
    }).toList();

    if (_exploreSortBy == 'price_low_high') {
      list.sort((a, b) => a.startingPrice.compareTo(b.startingPrice));
    } else if (_exploreSortBy == 'price_high_low') {
      list.sort((a, b) => b.startingPrice.compareTo(a.startingPrice));
    } else if (_exploreSortBy == 'rating_high') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return List.unmodifiable(list);
  }

  int _avatarRevision = 0;

  // A slow profile request can finish after a newer photo has been uploaded.
  void _applyProfile(UserProfileModel profile, int revision) {
    if (revision == _avatarRevision) {
      _profile = profile;
      return;
    }
    _profile = profile.copyWith(avatarUrl: _profile.avatarUrl);
    // The repository also caches the profile returned by the request.
    unawaited(AuthStorageService.instance.updateProfile(avatarUrl: _profile.avatarUrl));
  }

  Future<void> loadInitialData() async {
    final revision = _avatarRevision;
    _isLoadingInitial = true;
    notifyListeners();

    try {
      // 1. Saved location & profile from local storage
      final savedLoc = await AuthStorageService.instance.getSavedLocation();
      if (savedLoc != null && savedLoc.isNotEmpty) {
        _activeLocation = savedLoc;
      }
      final savedProf = await AuthStorageService.instance.getSavedProfile();
      if (savedProf != null) {
        _applyProfile(savedProf, revision);
        if ((savedLoc == null || savedLoc.isEmpty) && savedProf.location.isNotEmpty) {
          _activeLocation = savedProf.location;
        }
        notifyListeners();
      }

      // 2. Fetch categories, flash cards, popular services, events
      final catsFuture = _repository.getCategories();
      final flashCardsFuture = _repository.getFlashCards();
      final eventsFuture = _repository.getEvents();
      final popularServicesFuture = _repository.getPopularServices();
      final profileFuture = _repository.getUserProfile();
      final bookingsFuture = _repository.getBookings();
      final trendingFuture = _repository.getTrendingVendors();
      final nearbyFuture = _repository.getNearbyVendors();

      final results = await Future.wait([
        catsFuture,
        flashCardsFuture,
        eventsFuture,
        popularServicesFuture,
        profileFuture,
        bookingsFuture,
        trendingFuture,
        nearbyFuture,
      ]);

      _categories = results[0] as List<CategoryModel>;
      final flashList = results[1] as List<FlashCardModel>;
      _flashCards = flashList.isNotEmpty ? flashList : List<FlashCardModel>.of(MockData.flashCards);
      final eventsList = results[2] as List<EventModel>;
      _events = eventsList.isNotEmpty ? eventsList : List<EventModel>.of(MockData.events);
      _popularServices = results[3] as List<ServiceModel>;
      _applyProfile(results[4] as UserProfileModel, revision);
      if (_profile.location.isNotEmpty && (savedLoc == null || savedLoc.isEmpty)) {
        _activeLocation = _profile.location;
      }
      _bookings = results[5] as List<BookingModel>;
      _trendingVendors = results[6] as List<VendorModel>;
      _nearbyVendors = results[7] as List<VendorModel>;

      // Check favorites
      final favorites = await AuthStorageService.instance.getFavoriteVendorIds();
      _trendingVendors = _trendingVendors.map((v) => v.copyWith(isFavorite: favorites.contains(v.id))).toList();
      _nearbyVendors = _nearbyVendors.map((v) => v.copyWith(isFavorite: favorites.contains(v.id))).toList();
    } catch (e) {
      debugPrint('[AppState loadInitialData Error] $e');
    } finally {
      _isLoadingInitial = false;
      notifyListeners();
    }
  }

  Future<void> refreshHome() async {
    _isLoadingVendors = true;
    _vendorsError = null;
    notifyListeners();
    try {
      final trending = await _repository.getTrendingVendors();
      final nearby = await _repository.getNearbyVendors();
      final favorites = await AuthStorageService.instance.getFavoriteVendorIds();

      _trendingVendors = trending.map((v) => v.copyWith(isFavorite: favorites.contains(v.id))).toList();
      _nearbyVendors = nearby.map((v) => v.copyWith(isFavorite: favorites.contains(v.id))).toList();
      _vendorsError = null;
    } catch (e) {
      _vendorsError = ErrorMessageMapper.map(e);
      debugPrint('[AppState refreshHome Error] $e');
    } finally {
      _isLoadingVendors = false;
      notifyListeners();
    }
  }

  Future<void> refreshBookings() async {
    _isLoadingBookings = true;
    _bookingsError = null;
    notifyListeners();
    try {
      _bookings = await _repository.getBookings();
      _bookingsError = null;
    } catch (e) {
      _bookingsError = ErrorMessageMapper.map(e);
      debugPrint('[AppState refreshBookings Error] $e');
    } finally {
      _isLoadingBookings = false;
      notifyListeners();
    }
  }

  Future<void> refreshConversations({bool silent = false}) async {
    if (!silent) {
      _isLoadingChat = true;
      _chatError = null;
      notifyListeners();
    }
    try {
      final remote = await _repository.getConversations();
      _conversations = _mergeUnsentThreads(remote);
      _chatError = null;
    } catch (e) {
      _chatError = ErrorMessageMapper.map(e);
      debugPrint('[AppState refreshConversations Error] $e');
    } finally {
      _isLoadingChat = false;
      notifyListeners();
    }
  }

  Future<void> refreshAfterAuth() async {
    await Future.wait([
      refreshProfile(),
      refreshBookings(),
    ]);
  }

  Future<void> refreshProfile() async {
    try {
      final revision = _avatarRevision;
      _applyProfile(await _repository.getUserProfile(), revision);
      final savedLoc = await AuthStorageService.instance.getSavedLocation();
      if (_profile.location.isNotEmpty && (savedLoc == null || savedLoc.isEmpty)) {
        _activeLocation = _profile.location;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[AppState refreshProfile Error] $e');
    }
  }

  void setHomeDateFilter(DateTime? date) {
    _homeSelectedDate = date;
    notifyListeners();
  }

  void applyHomeFilters({
    required double minPrice,
    required double maxPrice,
    required double minRating,
    required String sortBy,
    DateTime? selectedDate,
  }) {
    _homeMinPrice = minPrice;
    _homeMaxPrice = maxPrice;
    _homeMinRating = minRating;
    _homeSortBy = sortBy;
    _homeSelectedDate = selectedDate;
    notifyListeners();
  }

  void resetHomeFilters() {
    _homeMinPrice = 0.0;
    _homeMaxPrice = 500000.0;
    _homeMinRating = 0.0;
    _homeSortBy = 'popular';
    _homeSelectedDate = null;
    notifyListeners();
  }

  void setExploreDateFilter(DateTime? date) {
    _exploreSelectedDate = date;
    notifyListeners();
  }

  void applyExploreFilters({
    required double minPrice,
    required double maxPrice,
    required double minRating,
    required String sortBy,
    DateTime? selectedDate,
  }) {
    _exploreMinPrice = minPrice;
    _exploreMaxPrice = maxPrice;
    _exploreMinRating = minRating;
    _exploreSortBy = sortBy;
    _exploreSelectedDate = selectedDate;
    notifyListeners();
  }

  void resetExploreFilters() {
    _exploreMinPrice = 0.0;
    _exploreMaxPrice = 500000.0;
    _exploreMinRating = 0.0;
    _exploreSortBy = 'popular';
    _exploreSelectedDate = null;
    notifyListeners();
  }

  List<ChatConversationModel> get filteredConversations {
    if (_chatSearchQuery.trim().isEmpty) return List.unmodifiable(_conversations);
    final query = _chatSearchQuery.toLowerCase().trim();
    return _conversations.where((conversation) {
      return conversation.vendorName.toLowerCase().contains(query) ||
          conversation.vendorCategory.toLowerCase().contains(query) ||
          conversation.lastMessage.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  bool isLoadingMessages(String conversationId) => _loadingMessageThreads.contains(conversationId);

  List<ChatMessageModel> messagesFor(String conversationId) {
    return List.unmodifiable(_messagesByConversation[conversationId] ?? const <ChatMessageModel>[]);
  }

  Future<bool> refreshMessages(String conversationId, {int? vendorId}) async {
    final partyId = vendorId ?? int.tryParse(conversationId);
    final firstLoad = !_messagesByConversation.containsKey(conversationId);
    if (firstLoad) {
      _loadingMessageThreads.add(conversationId);
      notifyListeners();
    }
    try {
      final msgs = await _repository.getMessages(conversationId, vendorId: partyId);
      _messagesByConversation[conversationId] = msgs;
      return true;
    } catch (e) {
      debugPrint('[AppState refreshMessages Error] $e');
      _messagesByConversation.putIfAbsent(conversationId, () => <ChatMessageModel>[]);
      return false;
    } finally {
      _loadingMessageThreads.remove(conversationId);
      notifyListeners();
    }
  }

  Future<void> markConversationRead(String conversationId, {int? vendorId}) async {
    final partyId = vendorId ?? int.tryParse(conversationId);
    if (partyId == null) return;
    final ok = await _repository.markConversationRead(vendorProfileId: partyId);
    if (!ok) return;
    _conversations = _conversations.map((conversation) {
      if (conversation.id != conversationId && conversation.vendorId != partyId.toString()) {
        return conversation;
      }
      return conversation.copyWith(unreadCount: 0);
    }).toList(growable: false);
    notifyListeners();
  }

  VendorModel? vendorById(String vendorId) {
    for (final vendor in allVendors) {
      if (vendor.id == vendorId) return vendor;
    }
    return null;
  }

  Future<VendorFullProfile?> vendorProfile(String id) async {
    final vendorId = int.tryParse(id);
    if (vendorId == null) return null;
    return _repository.getVendorProfile(vendorId);
  }

  Future<List<VendorServiceItem>> vendorServices(String id) async {
    final vendorId = int.tryParse(id);
    if (vendorId == null) return [];
    return _repository.getVendorServices(vendorId);
  }

  Future<List<VendorPortfolioItem>> getVendorPortfolio(VendorModel vendor) async {
    final vendorId = int.tryParse(vendor.id);
    if (vendorId == null) return [];
    return _repository.getVendorPortfolio(vendorId);
  }

  /// Returns candidates/vendors tailored for a specific event (e.g. Marriage)
  /// and optionally filtered by a specific arrangement category (e.g. Photography).
  List<VendorModel> getVendorsForEvent(EventModel event, {String? categoryName}) {
    final all = allVendors.isNotEmpty
        ? allVendors
        : [...MockData.trendingVendors, ...MockData.nearbyVendors];

    if (categoryName != null &&
        categoryName.isNotEmpty &&
        categoryName.toLowerCase() != 'all') {
      final filtered = all.where((v) {
        final vCat = v.category.toLowerCase();
        final filterCat = categoryName.toLowerCase();
        return vCat.contains(filterCat) || filterCat.contains(vCat);
      }).toList();

      if (filtered.isNotEmpty) return filtered;
    }

    // Curated prioritization: vendors specified in event.vendorIds first
    final List<VendorModel> curated = [];
    final Set<String> addedIds = {};

    for (final id in event.vendorIds) {
      final match = vendorById(id);
      if (match != null && addedIds.add(match.id)) {
        curated.add(match);
      }
    }

    // Match all vendors whose category aligns with event arrangements
    final eventCategories =
        event.arrangements.map((a) => a.categoryName.toLowerCase()).toSet();

    for (final v in all) {
      final vCat = v.category.toLowerCase();
      if (!addedIds.contains(v.id) &&
          eventCategories.any((cat) => vCat.contains(cat) || cat.contains(vCat))) {
        addedIds.add(v.id);
        curated.add(v);
      }
    }

    return curated.isNotEmpty ? curated : all;
  }

  ChatConversationModel? conversationById(String conversationId) {
    for (final conversation in _conversations) {
      if (conversation.id == conversationId) return conversation;
    }
    return null;
  }

  void selectHomeCategory(String categoryId) {
    _homeSelectedCategoryId = categoryId;
    notifyListeners();
  }

  void updateHomeSearch(String query) {
    _homeSearchQuery = query;
    notifyListeners();
  }

  void selectExploreCategory(String category) {
    _exploreSelectedCategory = category;
    notifyListeners();
  }

  void updateExploreSearch(String query) {
    _exploreSearchQuery = query;
    notifyListeners();
  }

  void updateChatSearch(String query) {
    _chatSearchQuery = query;
    notifyListeners();
  }

  Future<ApiResponse<UserProfileModel>> updateProfile({
    required String name,
    required String email,
    String? mobile,
  }) async {
    _profile = _profile.copyWith(
      name: name,
      email: email,
      mobile: mobile ?? _profile.mobile,
      isUserOnboarded: true,
    );
    notifyListeners();

    final revision = _avatarRevision;
    final res = await _repository.updateUserProfile(name: name, email: email, mobile: mobile);
    if (res.success && res.data != null) {
      _applyProfile(res.data!, revision);
      notifyListeners();
    }
    return res;
  }

  Future<void> updateProfileAvatar(Uint8List png) async {
    final avatarUrl = await _repository.uploadProfilePhoto(png);
    _avatarRevision++;
    _profile = _profile.copyWith(avatarUrl: avatarUrl);
    notifyListeners();
    await AuthStorageService.instance.updateProfile(avatarUrl: avatarUrl);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _profile = _profile.copyWith(notificationsEnabled: enabled);
    notifyListeners();
    await AuthStorageService.instance.updateProfile(notificationsEnabled: enabled);
  }

  void resetAuth() {
    _profile = const UserProfileModel(
      name: '',
      mobile: '',
      email: '',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      notificationsEnabled: true,
    );
    _bookings = [];
    _conversations = [];
    _messagesByConversation.clear();
    notifyListeners();
  }

  Future<void> updateLocation(LocationResult result) async {
    _activeLocation = result.formattedAddress;
    notifyListeners();
    await AuthStorageService.instance.saveLocation(result.formattedAddress);
  }

  Future<void> toggleFavorite(String vendorId) async {
    _nearbyVendors = _toggleFavoriteInList(_nearbyVendors, vendorId);
    _trendingVendors = _toggleFavoriteInList(_trendingVendors, vendorId);
    notifyListeners();

    final favorites = await AuthStorageService.instance.getFavoriteVendorIds();
    if (favorites.contains(vendorId)) {
      favorites.remove(vendorId);
    } else {
      favorites.add(vendorId);
    }
    await AuthStorageService.instance.saveFavoriteVendorIds(favorites);
  }

  bool hasActiveBookingForVendor(String vendorId) {
    return _bookings.any((b) =>
        b.vendorId == vendorId &&
        (b.status == 'PENDING' ||
         b.status == 'CONFIRMED' ||
         b.status == 'TENTATIVE' ||
         b.status == 'REQUESTED'));
  }

  BookingModel? getActiveBookingForVendor(String vendorId) {
    try {
      return _bookings.firstWhere((b) =>
          b.vendorId == vendorId &&
          (b.status == 'PENDING' ||
           b.status == 'CONFIRMED' ||
           b.status == 'TENTATIVE' ||
           b.status == 'REQUESTED'));
    } catch (_) {
      return null;
    }
  }

  String? getBookingStatusForVendor(String vendorId) {
    final active = getActiveBookingForVendor(vendorId);
    if (active != null) return active.status;
    final vendor = vendorById(vendorId);
    return vendor?.bookingStatus;
  }

  /// Returns null when the request is accepted, or an error message when it is not.
  Future<String?> createBookingForVendor(
    VendorModel vendor, {
    DateTime? eventDate,
    String? venue,
    String? location,
    String? notes,
    int? guestCount,
    double? budget,
  }) async {
    if (vendor.hasActiveBooking || hasActiveBookingForVendor(vendor.id)) {
      return 'A booking request already exists with ${vendor.name}.';
    }

    final parsedVendorId = int.tryParse(vendor.id);
    final bookingDate = eventDate ?? DateTime.now().add(const Duration(days: 30));
    final venueText = (venue != null && venue.trim().isNotEmpty) ? venue.trim() : null;
    final locationText = (location != null && location.trim().isNotEmpty)
        ? location.trim()
        : vendor.location;

    if (parsedVendorId != null) {
      final res = await _repository.bookVendor(
        vendorId: parsedVendorId,
        eventDate: bookingDate,
        venue: venueText ?? locationText,
        location: locationText,
        notes: notes,
        guestCount: guestCount,
        budget: budget ?? vendor.startingPrice,
      );

      if (res.success && res.data != null) {
        _bookings = [res.data!, ..._bookings];
        _applyVendorBookingStatus(vendor.id, res.data!.status, int.tryParse(res.data!.id));
        notifyListeners();
        return null;
      }

      final message = res.message.trim();
      return message.isNotEmpty ? message : 'Could not submit the booking request.';
    }

    final exists = _bookings.any((booking) => booking.vendorId == vendor.id);
    if (exists) return 'A booking request already exists with ${vendor.name}.';

    final place = [
      if (venueText != null) venueText,
      if (locationText.isNotEmpty) locationText,
    ].join(', ');
    _bookings = [
      BookingModel(
        id: 'b_${_bookings.length + 1}',
        vendorId: vendor.id,
        title: vendor.name,
        category: vendor.category,
        dateLabel: _formatBookingDate(bookingDate),
        location: place.isEmpty ? vendor.location : place,
        amount: vendor.formattedPrice.replaceFirst('Starts ', ''),
        status: 'REQUESTED',
        imageUrl: vendor.imageUrl,
      ),
      ..._bookings,
    ];
    _applyVendorBookingStatus(vendor.id, 'REQUESTED', null);
    notifyListeners();
    return null;
  }

  String _formatBookingDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<bool> cancelBooking(String bookingId, {String? reason}) async {
    final parsedId = int.tryParse(bookingId);
    if (parsedId != null) {
      final res = await _repository.cancelBooking(parsedId, reason: reason);
      if (res.success && res.data != null) {
        _bookings = _bookings.map((b) => b.id == bookingId ? res.data! : b).toList();
        notifyListeners();
        return true;
      }
    }

    _bookings = _bookings.map((b) {
      if (b.id != bookingId) return b;
      return b.copyWith(status: 'CANCELLED');
    }).toList();
    notifyListeners();
    return true;
  }

  ChatConversationModel conversationForVendor(VendorModel vendor) {
    return openConversationWithVendor(
      vendorId: vendor.id,
      vendorName: vendor.name,
      vendorCategory: vendor.category,
      avatarUrl: vendor.imageUrl,
    );
  }

  /// Opens the thread for a vendor profile id. The id is the vendor profile id
  /// the chat API expects as `otherPartyId` / `recipientVendorProfileId`.
  ChatConversationModel openConversationWithVendor({
    required String vendorId,
    required String vendorName,
    String vendorCategory = 'Wedding Services',
    String avatarUrl = '',
  }) {
    final index = _conversations.indexWhere(
      (conversation) => conversation.vendorId == vendorId || conversation.id == vendorId,
    );
    if (index >= 0) {
      final existing = _conversations[index];
      if (existing.id == vendorId) return existing;
      final fixed = existing.copyWith(id: vendorId, vendorId: vendorId);
      final updated = List<ChatConversationModel>.of(_conversations);
      updated[index] = fixed;
      final moved = _messagesByConversation.remove(existing.id);
      if (moved != null) _messagesByConversation[vendorId] = moved;
      _conversations = updated;
      notifyListeners();
      return fixed;
    }

    final conversation = ChatConversationModel(
      id: vendorId,
      vendorId: vendorId,
      vendorName: vendorName.isEmpty ? 'Vendor' : vendorName,
      vendorCategory: vendorCategory,
      lastMessage: 'Say hello to ${vendorName.isEmpty ? 'this vendor' : vendorName}',
      time: 'Now',
      unreadCount: 0,
      avatarUrl: avatarUrl,
    );
    _conversations = [conversation, ..._conversations];
    notifyListeners();
    return conversation;
  }

  Future<bool> sendMessage(String conversationId, String text, {int? vendorId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    final partyId = vendorId ?? int.tryParse(conversationId);
    final messages = List<ChatMessageModel>.of(_messagesByConversation[conversationId] ?? []);
    final localMsg = ChatMessageModel(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      text: trimmed,
      time: 'Now',
      isMine: true,
    );
    messages.add(localMsg);
    _messagesByConversation[conversationId] = messages;
    _touchConversation(conversationId, trimmed);
    notifyListeners();

    final sent = await _repository.sendMessage(
      conversationId: partyId,
      vendorId: partyId,
      text: trimmed,
    );
    if (sent == null) {
      _messagesByConversation[conversationId] = messages.where((m) => m.id != localMsg.id).toList();
      notifyListeners();
      return false;
    }

    final loaded = await refreshMessages(conversationId, vendorId: partyId);
    final current = List<ChatMessageModel>.of(_messagesByConversation[conversationId] ?? const []);
    final alreadyOnServer = current.any((m) => m.isMine && m.text == trimmed && !m.id.startsWith('local_'));
    if (loaded && !alreadyOnServer) {
      current.add(sent);
      _messagesByConversation[conversationId] = current;
    }
    _touchConversation(conversationId, trimmed);
    notifyListeners();
    unawaited(refreshConversations(silent: true));
    return true;
  }

  void _touchConversation(String conversationId, String lastMessage) {
    _conversations = _conversations.map((conversation) {
      if (conversation.id != conversationId) return conversation;
      return conversation.copyWith(
        lastMessage: lastMessage,
        time: 'Now',
        unreadCount: 0,
      );
    }).toList(growable: false);
  }

  List<ChatConversationModel> _mergeUnsentThreads(List<ChatConversationModel> remote) {
    final remoteKeys = remote.expand((c) => [c.id, c.vendorId]).toSet();
    final localOnly = _conversations.where((conversation) {
      final numeric = int.tryParse(conversation.vendorId) != null;
      if (!numeric) return false;
      if (remoteKeys.contains(conversation.id) || remoteKeys.contains(conversation.vendorId)) return false;
      final localMessages = _messagesByConversation[conversation.id];
      final waitingToSend = localMessages != null && localMessages.isNotEmpty;
      final openedDraft = conversation.lastMessage.startsWith('Say hello');
      return waitingToSend || openedDraft;
    });
    return [...localOnly, ...remote];
  }

  bool _matchesQuery(VendorModel vendor, String query) {
    final normalizedQuery = query.toLowerCase().trim();
    if (normalizedQuery.isEmpty) return true;
    return vendor.name.toLowerCase().contains(normalizedQuery) ||
        vendor.category.toLowerCase().contains(normalizedQuery) ||
        vendor.location.toLowerCase().contains(normalizedQuery);
  }

  bool _matchesCategoryId(VendorModel vendor, String categoryId) {
    if (categoryId == 'all') return true;
    final category = _categories.where((item) => item.id == categoryId);
    if (category.isEmpty) return true;
    return _matchesCategoryName(vendor, category.first.title);
  }

  bool _matchesCategoryName(VendorModel vendor, String categoryName) {
    if (categoryName == 'All') return true;
    final category = categoryName.toLowerCase();
    return vendor.category.toLowerCase().contains(category);
  }

  void _applyVendorBookingStatus(String vendorId, String status, int? bookingId) {
    _nearbyVendors = _updateVendorBookingInList(_nearbyVendors, vendorId, status, bookingId);
    _trendingVendors = _updateVendorBookingInList(_trendingVendors, vendorId, status, bookingId);
  }

  List<VendorModel> _updateVendorBookingInList(
    List<VendorModel> vendors,
    String vendorId,
    String status,
    int? bookingId,
  ) {
    return vendors.map((vendor) {
      if (vendor.id != vendorId) return vendor;
      return vendor.copyWith(
        bookingStatus: status,
        bookingId: bookingId,
        hasActiveBooking: true,
      );
    }).toList(growable: false);
  }

  List<VendorModel> _toggleFavoriteInList(List<VendorModel> vendors, String vendorId) {
    return vendors.map((vendor) {
      if (vendor.id != vendorId) return vendor;
      return vendor.copyWith(isFavorite: !vendor.isFavorite);
    }).toList(growable: false);
  }
}
