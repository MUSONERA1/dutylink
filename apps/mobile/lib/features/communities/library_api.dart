import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';
import '../requests/request_types.dart';

/// A shift of a post in a duty template: name, hours and how many people.
class ShiftTemplate {
  ShiftTemplate({
    required this.name,
    this.start = '08:00',
    this.end = '16:00',
    this.manpower = 1,
  });

  String name;
  String start;
  String end;
  int manpower;

  Map<String, dynamic> toJson() => {
    'name': name,
    'start': start,
    'end': end,
    'manpower': manpower,
  };
}

/// A post of a duty template with its shifts.
class PostTemplate {
  PostTemplate({required this.name, List<ShiftTemplate>? shifts})
    : shifts = shifts ?? [ShiftTemplate(name: 'Shift 1')];

  String name;
  final List<ShiftTemplate> shifts;

  Map<String, dynamic> toJson() => {
    'name': name,
    'shifts': shifts.map((s) => s.toJson()).toList(),
  };
}

/// One thing the super admin made for the groups: a duty with its posts, or a task.
class LibraryItem {
  const LibraryItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.groups,
    required this.createdAt,
    this.postCount = 0,
    this.template = const {},
  });

  factory LibraryItem.fromJson(Map<String, dynamic> j) {
    final t = (j['template'] as Map?)?.cast<String, dynamic>() ?? const {};
    return LibraryItem(
      id: j['id'] as String,
      kind: j['kind'] as String,
      title: j['title'] as String,
      createdAt: DateTime.parse(j['created_at'] as String),
      postCount: ((t['posts'] as List?) ?? const []).length,
      template: t,
      groups: ((j['groups'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map((g) => (id: g['id'] as String, name: g['name'] as String))
          .toList(),
    );
  }

  final String id;

  /// DUTY or TASK.
  final String kind;
  final String title;
  final DateTime createdAt;
  final int postCount;

  /// What the groups copies are made from (posts and shifts, or the task timing).
  final Map<String, dynamic> template;

  /// The groups that got it.
  final List<({String id, String name})> groups;

  bool get isDuty => kind == 'DUTY';
  bool get isForm => kind == 'FORM';

  /// The questions of a form.
  List<FormQuestion> get formFields =>
      ((template['fields'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(FormQuestion.fromJson)
          .toList();

  String get color => (template['color'] as String?) ?? '#1B3168';

  List<PostTemplate> get posts => ((template['posts'] as List?) ?? const [])
      .cast<Map<String, dynamic>>()
      .map(
        (p) => PostTemplate(
          name: p['name'] as String,
          shifts: ((p['shifts'] as List?) ?? const [])
              .cast<Map<String, dynamic>>()
              .map(
                (sh) => ShiftTemplate(
                  name: sh['name'] as String,
                  start: (sh['start'] as String).substring(0, 5),
                  end: (sh['end'] as String).substring(0, 5),
                  manpower: sh['manpower'] as int,
                ),
              )
              .toList(),
        ),
      )
      .toList();
}

abstract class LibraryApi {
  Future<List<LibraryItem>> items(String communityId);
  Future<void> createDuty(
    String communityId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
    required List<String> groupIds,
  });
  Future<void> createTask(
    String communityId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
    required List<String> groupIds,
  });
  Future<void> publish(String itemId, List<String> groupIds);

  /// A form made once and given to groups: each gets its own copy.
  Future<void> createForm(
    String communityId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
    required List<String> groupIds,
  });

  /// Changes the form; the copies in the groups follow.
  Future<void> updateForm(
    String itemId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
  });

  /// Takes the duty back from one group (refused when that group already used it).
  Future<void> removeDutyGroup(String itemId, String groupId);

  /// Changes the item and every group copy of it.
  Future<void> updateDuty(
    String itemId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
  });
  Future<void> updateTask(
    String itemId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
  });
}

class SupabaseLibraryApi implements LibraryApi {
  SupabaseLibraryApi(this._client);

  final SupabaseClient _client;

  @override
  Future<List<LibraryItem>> items(String communityId) async =>
      ((await _client.rpc(
                'list_community_library',
                params: {'p_community': communityId},
              ))
              as List)
          .cast<Map<String, dynamic>>()
          .map(LibraryItem.fromJson)
          .toList();

  @override
  Future<void> createDuty(
    String communityId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
    required List<String> groupIds,
  }) async {
    await _client.rpc(
      'create_library_duty',
      params: {
        'p_community': communityId,
        'p_title': title,
        'p_color': color,
        'p_posts': posts.map((p) => p.toJson()).toList(),
        'p_groups': groupIds,
      },
    );
  }

  @override
  Future<void> createTask(
    String communityId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
    required List<String> groupIds,
  }) async {
    await _client.rpc(
      'create_library_task',
      params: {
        'p_community': communityId,
        'p_title': title,
        'p_description': description,
        'p_timing': timing,
        'p_start': isoDay(start),
        'p_end': end == null ? null : isoDay(end),
        'p_rrule': timing == 'ROUTINE' ? routine?.toRrule() : null,
        'p_groups': groupIds,
      },
    );
  }

  @override
  Future<void> removeDutyGroup(String itemId, String groupId) async {
    await _client.rpc(
      'remove_library_duty_group',
      params: {'p_item': itemId, 'p_group': groupId},
    );
  }

  @override
  Future<void> updateDuty(
    String itemId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
  }) async {
    await _client.rpc(
      'update_library_duty',
      params: {
        'p_item': itemId,
        'p_title': title,
        'p_color': color,
        'p_posts': posts.map((p) => p.toJson()).toList(),
      },
    );
  }

  @override
  Future<void> updateTask(
    String itemId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
  }) async {
    await _client.rpc(
      'update_library_task',
      params: {
        'p_item': itemId,
        'p_title': title,
        'p_description': description,
        'p_timing': timing,
        'p_start': isoDay(start),
        'p_end': end == null ? null : isoDay(end),
        'p_rrule': timing == 'ROUTINE' ? routine?.toRrule() : null,
      },
    );
  }

  @override
  Future<void> createForm(
    String communityId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
    required List<String> groupIds,
  }) async {
    await _client.rpc(
      'create_library_form',
      params: {
        'p_community': communityId,
        'p_title': title,
        'p_description': description,
        'p_asks_dates': asksDates,
        'p_makes_unavailable': makesUnavailable,
        'p_fields': [for (final f in fields) f.toJson()],
        'p_groups': groupIds,
      },
    );
  }

  @override
  Future<void> updateForm(
    String itemId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
  }) async {
    await _client.rpc(
      'update_library_form',
      params: {
        'p_item': itemId,
        'p_title': title,
        'p_description': description,
        'p_asks_dates': asksDates,
        'p_makes_unavailable': makesUnavailable,
        'p_fields': [for (final f in fields) f.toJson()],
      },
    );
  }

  @override
  Future<void> publish(String itemId, List<String> groupIds) async {
    await _client.rpc(
      'publish_library_item',
      params: {'p_item': itemId, 'p_groups': groupIds},
    );
  }
}

final libraryApiProvider = Provider<LibraryApi>(
  (ref) => SupabaseLibraryApi(ref.watch(supabaseClientProvider)),
);

final libraryItemsProvider = FutureProvider.autoDispose
    .family<List<LibraryItem>, String>(
      (ref, communityId) => ref.watch(libraryApiProvider).items(communityId),
    );
