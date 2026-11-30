import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/managed_community.dart';

class CommunityService {
  CommunityService._();

  static final CommunityService instance = CommunityService._();

  final SupabaseClient _client = Supabase.instance.client;

  String get _userId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Silakan login terlebih dahulu untuk mengelola komunitas.',
      );
    }

    return user.id;
  }

  Future<List<ManagedCommunity>> fetchCommunities() async {
    final response = await _client
        .from('communities')
        .select()
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (item) => ManagedCommunity.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<List<ManagedCommunity>> fetchMyCommunities() async {
    final response = await _client
        .from('community_members')
        .select('communities(*)')
        .eq('user_id', _userId);

    final communities = <ManagedCommunity>[];

    for (final item in response as List) {
      final data = item['communities'];

      if (data != null) {
        communities.add(
          ManagedCommunity.fromMap(
            Map<String, dynamic>.from(data),
          ),
        );
      }
    }

    return communities;
  }

  Future<ManagedCommunity> createCommunity({
    required String name,
    required String category,
    required String description,
    required String location,
    String? imagePath,
    double? latitude,
    double? longitude,
  }) async {
    final response = await _client
        .from('communities')
        .insert({
          'name': name.trim(),
          'category': category,
          'description': description.trim(),
          'location': location.trim(),
          'image_path': imagePath,
          'latitude': latitude,
          'longitude': longitude,
          'created_by': _userId,
        })
        .select()
        .single();

    return ManagedCommunity.fromMap(response);
  }

  Future<void> joinCommunity(String communityId) async {
    await _client.from('community_members').insert({
      'community_id': communityId,
      'user_id': _userId,
      'role': 'member',
    });
  }

  Future<void> leaveCommunity(String communityId) async {
    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('user_id', _userId)
        .eq('role', 'member');
  }

  Future<List<Map<String, dynamic>>> fetchMembers(
    String communityId,
  ) async {
    final response = await _client
        .from('community_members')
        .select()
        .eq('community_id', communityId)
        .order('joined_at');

    return (response as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> updateMemberRole({
    required String communityId,
    required String userId,
    required String role,
  }) async {
    if (role != 'admin' && role != 'member') {
      throw Exception('Peran yang dipilih tidak valid.');
    }

    await _client
        .from('community_members')
        .update({'role': role})
        .eq('community_id', communityId)
        .eq('user_id', userId);
  }

  Future<List<ManagedCommunity>> fetchMyManagedCommunities() async {
    final response = await _client
        .from('community_members')
        .select('communities(*)')
        .eq('user_id', _userId)
        .inFilter('role', ['owner', 'admin']);

    final communities = <ManagedCommunity>[];

    for (final item in response as List) {
      final data = item['communities'];

      if (data != null) {
        communities.add(
          ManagedCommunity.fromMap(
            Map<String, dynamic>.from(data),
          ),
        );
      }
    }

    return communities;
  }
}