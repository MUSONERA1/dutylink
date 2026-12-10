import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';

/// A group an announcement reached, and whether its admin already passed it on to the members.
typedef AnnouncementTarget = ({String id, String name, bool forwarded});

/// An announcement of the community: what the super admin sent, or what reached my groups.
class CommunityAnnouncement {
  const CommunityAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.groups,
    this.authorName,
    this.mine = false,
  });

  factory CommunityAnnouncement.fromJson(Map<String, dynamic> j) =>
      CommunityAnnouncement(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        authorName: j['author_name'] as String?,
        mine: j['mine'] == true,
        groups: ((j['groups'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(
              (g) => (
                id: g['id'] as String,
                name: g['name'] as String,
                forwarded: g['forwarded'] == true,
              ),
            )
            .toList(),
      );

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? authorName;

  /// True for the community admin (who sees every group); false for a group admin.
  final bool mine;
  final List<AnnouncementTarget> groups;
}

/// An announcement in the announcements area of one group.
class GroupAnnouncement {
  const GroupAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.authorName,
    this.fromCommunity = false,
  });

  factory GroupAnnouncement.fromJson(Map<String, dynamic> j) =>
      GroupAnnouncement(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        authorName: j['author_name'] as String?,
        fromCommunity: j['from_community'] == true,
      );

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? authorName;

  /// Forwarded by the group admin from the community.
  final bool fromCommunity;
}

abstract class AnnouncementsApi {
  Future<List<CommunityAnnouncement>> community(String communityId);
  Future<void> send(
    String communityId, {
    required String title,
    required String body,
    required List<String> groupIds,
  });
  Future<void> forward(String announcementId, String groupId, {String? note});
  Future<List<GroupAnnouncement>> group(String groupId);

  /// Deletes an announcement for everybody (its writer, the group admin, or a community admin).
  Future<void> delete(String announcementId);
  Future<void> sendToGroup(
    String groupId, {
    required String title,
    required String body,
  });
}

class SupabaseAnnouncementsApi implements AnnouncementsApi {
  SupabaseAnnouncementsApi(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CommunityAnnouncement>> community(String communityId) async =>
      ((await _client.rpc(
                'list_community_announcements',
                params: {'p_community': communityId},
              ))
              as List)
          .cast<Map<String, dynamic>>()
          .map(CommunityAnnouncement.fromJson)
          .toList();

  @override
  Future<void> send(
    String communityId, {
    required String title,
    required String body,
    required List<String> groupIds,
  }) async {
    await _client.rpc(
      'send_community_announcement',
      params: {
        'p_community': communityId,
        'p_title': title,
        'p_body': body,
        'p_groups': groupIds,
      },
    );
  }

  @override
  Future<void> forward(
    String announcementId,
    String groupId, {
    String? note,
  }) async {
    await _client.rpc(
      'forward_announcement',
      params: {
        'p_announcement': announcementId,
        'p_group': groupId,
        'p_note': note,
      },
    );
  }

  @override
  Future<List<GroupAnnouncement>> group(String groupId) async =>
      ((await _client.rpc(
                'list_group_announcements',
                params: {'p_group': groupId},
              ))
              as List)
          .cast<Map<String, dynamic>>()
          .map(GroupAnnouncement.fromJson)
          .toList();

  @override
  Future<void> delete(String announcementId) async {
    await _client.rpc(
      'delete_announcement',
      params: {'p_announcement': announcementId},
    );
  }

  @override
  Future<void> sendToGroup(
    String groupId, {
    required String title,
    required String body,
  }) async {
    await _client.rpc(
      'send_group_announcement',
      params: {'p_group': groupId, 'p_title': title, 'p_body': body},
    );
  }
}

final announcementsApiProvider = Provider<AnnouncementsApi>(
  (ref) => SupabaseAnnouncementsApi(ref.watch(supabaseClientProvider)),
);

final communityAnnouncementsProvider = FutureProvider.autoDispose
    .family<List<CommunityAnnouncement>, String>(
      (ref, communityId) =>
          ref.watch(announcementsApiProvider).community(communityId),
    );

final groupAnnouncementsProvider = FutureProvider.autoDispose
    .family<List<GroupAnnouncement>, String>(
      (ref, groupId) => ref.watch(announcementsApiProvider).group(groupId),
    );
