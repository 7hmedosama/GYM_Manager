import 'package:flutter/foundation.dart';
import '../models/member_model.dart';
import '../../../services/members_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

enum MemberFilter { all, active, inactive, expiringSoon, expired }

class MembersProvider extends ChangeNotifier {
  final MembersService _service = MembersService();

  List<MemberModel> _allMembers = [];
  List<MemberModel> _filteredMembers = [];
  MemberFilter _currentFilter = MemberFilter.all;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';

  List<MemberModel> get members => _filteredMembers;
  MemberFilter get currentFilter => _currentFilter;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    if (auth.gymId != _gymId && auth.gymId.isNotEmpty) {
      _gymId = auth.gymId;
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();
    _subscription = _service
        .getMembersStream(_gymId)
        .listen(
          (members) {
            _allMembers = members;
            _applyFilters();
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (e) {
            _error = e.toString();
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  void setFilter(MemberFilter filter) {
    _currentFilter = filter;
    _applyFilters();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    var filtered = List<MemberModel>.from(_allMembers);

    // Apply text search
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered
          .where((m) => m.name.toLowerCase().contains(q) || m.phone.contains(q))
          .toList();
    }

    // Apply status filter
    switch (_currentFilter) {
      case MemberFilter.active:
        filtered = filtered.where((m) => m.isActive).toList();
        break;
      case MemberFilter.inactive:
        filtered = filtered.where((m) => !m.isActive).toList();
        break;
      default:
        break;
    }

    _filteredMembers = filtered;
  }

  String getMemberName(String memberId) {
    final match = _allMembers.where((m) => m.id == memberId);
    if (match.isNotEmpty) return match.first.name;
    return '';
  }

  Future<String> addMember(MemberModel member) async {
    return await _service.addMember(member);
  }

  Future<void> updateMember(String id, MemberModel member) async {
    await _service.updateMember(id, member);
  }

  Future<void> setMemberActive(String id, bool isActive, String userId) async {
    await _service.setMemberActiveStatus(id, isActive, userId);
  }

  Future<MemberModel?> getMember(String id) async {
    return await _service.getMember(id);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
