// EducationalResourcesService — load the bundled Educational Resources directory
// (a curated list of Wi-Fi learning destinations) from a bundled JSON asset,
// fully offline.
//
// WHAT IT DOES: parses the curated dataset
// (assets/data/educational_resources.json, declared in pubspec.yaml) into typed
// Dart models, groups them by `topic` (the editorial topic groups), and
// answers a free-text search consistent with the app's other reference/list
// screens (substring match across title, summary, description, topic, and tags).
//
// OFFLINE / NO NETWORK: the directory is a bundled asset, loaded and parsed once
// at screen open. No HTTP, NO Flutter imports — the screen reads the asset
// string via rootBundle and hands it to `EducationalResourcesService.fromJson`,
// so the logic is pure Dart and unit-testable from an in-memory string. (Opening
// a resource's website does use the network, but that is the system browser via
// url_launcher on the detail screen, not this service.)
//
// HONESTY: an unmatched query returns an empty result, never a fabricated row.
// A malformed entry is dropped, not rendered as a blank line.
//
// APPROVAL: every entry carries an `approval` field recording the permission
// state of the listing ('not_required' / 'approved' / 'pending_outreach').
// Outreach was COMPLETE for every entry shipped before 2026-08-09 (Keith: "I
// have already contact ALL the educational resource owners, and they have each
// responded positively"): entries whose owners were asked and agreed are
// 'approved', and those that never needed permission are 'not_required'. The
// two are kept distinct because they are different facts — "we asked and they
// said yes" is not "we never had to ask".
//
// 'pending_outreach' was retained as a parseable value so a future addition
// could be staged before its owner replied, and on 2026-08-09 three additions
// exercised it (Robin Decloedt's object library, Kjetil Teigen Hansen's
// teigenRF tools, Joel Crane's Hamina clipboard tools). Keith emailed all three
// owners that day and two replied within it, so the staged set went 3 -> 2 -> 1
// in a single session. Decloedt also offered a fourth resource unprompted, his
// Hamina Attenuation Object Editor, which was born 'approved' and never passed
// through the staged state. Joel Crane's row is the one still waiting.
// Current split: 33 'approved', 17 'not_required', 1 'pending_outreach'
// (the three bufferbloat entries of 2026-09-24 took 'not_required' 14 -> 17). THESE
// COUNTS ARE PROSE AND CANNOT ENFORCE THEMSELVES — the test 'only the one
// unanswered 2026-08-09 addition is pending outreach' is what holds them, and
// it names the row rather than counting it precisely because this set moves.
//
// The field is metadata only: this build shows ALL entries and the field is NOT
// used to hide anything.

import 'dart:convert';

import '../../data/search_match.dart';

/// Cost tier of a resource, as published in the dataset.
enum ResourceCost { free, mixed, paid, unknown }

extension ResourceCostLabel on ResourceCost {
  /// Human-facing badge label.
  String get label {
    switch (this) {
      case ResourceCost.free:
        return 'Free';
      case ResourceCost.mixed:
        return 'Free + paid';
      case ResourceCost.paid:
        return 'Paid';
      case ResourceCost.unknown:
        return 'Cost varies';
    }
  }

  /// Parse a wire token (case-insensitive). Unknown tokens map to
  /// [ResourceCost.unknown] so a new/typo'd value renders an honest neutral
  /// badge rather than dropping the field.
  static ResourceCost parse(String token) {
    switch (token.trim().toLowerCase()) {
      case 'free':
        return ResourceCost.free;
      case 'mixed':
        return ResourceCost.mixed;
      case 'paid':
        return ResourceCost.paid;
      default:
        return ResourceCost.unknown;
    }
  }
}

/// Audience level of a resource, as published in the dataset.
enum ResourceLevel { all, beginner, intermediate, advanced, unknown }

extension ResourceLevelLabel on ResourceLevel {
  /// Human-facing badge label.
  String get label {
    switch (this) {
      case ResourceLevel.all:
        return 'All levels';
      case ResourceLevel.beginner:
        return 'Beginner';
      case ResourceLevel.intermediate:
        return 'Intermediate';
      case ResourceLevel.advanced:
        return 'Advanced';
      case ResourceLevel.unknown:
        return 'Any level';
    }
  }

  /// Parse a wire token (case-insensitive). Unknown tokens map to
  /// [ResourceLevel.unknown].
  static ResourceLevel parse(String token) {
    switch (token.trim().toLowerCase()) {
      case 'all':
        return ResourceLevel.all;
      case 'beginner':
        return ResourceLevel.beginner;
      case 'intermediate':
        return ResourceLevel.intermediate;
      case 'advanced':
        return ResourceLevel.advanced;
      default:
        return ResourceLevel.unknown;
    }
  }
}

/// Permission state of a listing. Metadata only in this build — kept on the
/// model so a future "hide anything not cleared before public publish" filter
/// is a one-line `where`, never a re-parse.
enum ResourceApproval {
  /// No permission was ever needed to list this resource.
  notRequired,

  /// The owner was asked and agreed to the listing (Keith's 2026-08-08 round
  /// of outreach; every owner responded positively).
  approved,

  /// The owner has been asked and has not replied yet. One entry added
  /// 2026-08-09 is in this state; it flips to [approved] on reply.
  pendingOutreach,

  /// Unrecognized or missing token. NOTE: [parse] degrades to this rather than
  /// throwing, so a typo'd wire value fails SILENTLY. Any new token must be
  /// added to [parse] in the same change as the data, or it lands here.
  unknown,
}

extension ResourceApprovalToken on ResourceApproval {
  /// Parse a wire token (case-insensitive).
  static ResourceApproval parse(String token) {
    switch (token.trim().toLowerCase()) {
      case 'not_required':
        return ResourceApproval.notRequired;
      case 'approved':
        return ResourceApproval.approved;
      case 'pending_outreach':
        return ResourceApproval.pendingOutreach;
      default:
        return ResourceApproval.unknown;
    }
  }
}

/// One educational resource entry.
class EducationalResource {
  const EducationalResource({
    required this.id,
    required this.title,
    required this.summary,
    required this.description,
    required this.url,
    required this.topic,
    required this.cost,
    required this.level,
    required this.tags,
    required this.approval,
  });

  /// Stable identifier (kebab-case).
  final String id;

  /// Resource title.
  final String title;

  /// One-line summary shown on the directory list row.
  final String summary;

  /// One-to-two-paragraph offline reading copy shown on the detail screen.
  final String description;

  /// Destination URL, opened in the system browser from the detail screen.
  final String url;

  /// Editorial topic group (one of the 7 `_meta.topics`).
  final String topic;

  /// Cost tier.
  final ResourceCost cost;

  /// Audience level.
  final ResourceLevel level;

  /// Free-form tags.
  final List<String> tags;

  /// Permission state of the listing (metadata; not used to hide entries here).
  final ResourceApproval approval;

  /// Build from a decoded JSON map. Returns null when the row is malformed
  /// (missing id/title/topic, or no usable url) so a bad asset row is dropped
  /// rather than crashing the load or rendering a blank line.
  static EducationalResource? fromMap(Map<String, dynamic> map) {
    final String id = _str(map['id']);
    final String title = _str(map['title']);
    final String topic = _str(map['topic']);
    final String url = _str(map['url']);
    if (id.isEmpty || title.isEmpty || topic.isEmpty || url.isEmpty) {
      return null;
    }

    final List<String> tags = <String>[];
    final Object? rawTags = map['tags'];
    if (rawTags is List) {
      for (final Object? t in rawTags) {
        if (t is String && t.trim().isNotEmpty) tags.add(t.trim());
      }
    }

    return EducationalResource(
      id: id,
      title: title,
      summary: _str(map['summary']),
      description: _str(map['description']),
      url: url,
      topic: topic,
      cost: ResourceCostLabel.parse(_str(map['cost'])),
      level: ResourceLevelLabel.parse(_str(map['level'])),
      tags: List<String>.unmodifiable(tags),
      approval: ResourceApprovalToken.parse(_str(map['approval'])),
    );
  }

  static String _str(Object? v) => v is String ? v.trim() : '';
}

/// A topic group: a header plus the resources under it, in asset order.
class ResourceGroup {
  const ResourceGroup({required this.topic, required this.resources});

  /// The topic name (the group header).
  final String topic;

  /// Resources in this topic, in asset order.
  final List<EducationalResource> resources;

  /// Number of resources in the group.
  int get count => resources.length;
}

/// Indexes the Educational Resources directory and answers grouping + search.
class EducationalResourcesService {
  /// Build directly from parsed entries (used by tests and by [fromJson]).
  EducationalResourcesService.fromEntries(
    List<EducationalResource> entries, {
    this.title = 'Educational Resources',
    this.attribution = '',
    Set<String>? topicOrder,
  }) : _entries = List<EducationalResource>.unmodifiable(entries),
       _topicOrder = topicOrder == null
           ? null
           : List<String>.unmodifiable(topicOrder);

  /// Build from the raw asset JSON string. Tolerant of malformed rows: bad
  /// entries are skipped, never thrown. Returns an empty-but-valid service if
  /// the document has no usable `resources` array.
  factory EducationalResourcesService.fromJson(String jsonString) {
    final Object? decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      return EducationalResourcesService.fromEntries(
        const <EducationalResource>[],
      );
    }

    final List<EducationalResource> entries = parseEntries(decoded);

    String title = 'Educational Resources';
    String attribution = '';
    Set<String>? topicOrder;
    final Object? meta = decoded['_meta'];
    if (meta is Map<String, dynamic>) {
      final String t = EducationalResource._str(meta['title']);
      if (t.isNotEmpty) title = t;
      // `_meta.attribution` is the DISPLAY credit and nothing else. Its
      // provenance lives outside the app repo: this asset ships in every
      // build, so internal notes never go in it, displayed or not.
      attribution = EducationalResource._str(meta['attribution']);
      final Object? rawTopics = meta['topics'];
      if (rawTopics is List) {
        final List<String> order = <String>[];
        for (final Object? x in rawTopics) {
          if (x is String && x.trim().isNotEmpty) order.add(x.trim());
        }
        if (order.isNotEmpty) topicOrder = order.toSet();
      }
    }

    return EducationalResourcesService.fromEntries(
      entries,
      title: title,
      attribution: attribution,
      topicOrder: topicOrder,
    );
  }

  final List<EducationalResource> _entries;

  /// The editorial topic order from `_meta.topics`, or null when absent (then
  /// groups fall back to first-seen order). Preserved as an ordered set.
  final List<String>? _topicOrder;

  /// Directory title from `_meta.title`.
  final String title;

  /// The credit line from `_meta.attribution`, or empty when absent.
  ///
  /// This feature exists because of wlan-talks.net, and the credit was
  /// specified on 2026-06-03 and then shipped without for three months because
  /// nothing read it. It is a field rather than a hardcoded string so the same
  /// thing cannot happen again silently: the guard test asserts the asset
  /// carries it and the screen renders it.
  final String attribution;

  /// All entries, in asset order.
  List<EducationalResource> get all => _entries;

  /// Number of entries loaded.
  int get count => _entries.length;

  /// Parse the decoded asset document into a list of entries. Static + pure so
  /// the parse is unit-testable without constructing a service.
  static List<EducationalResource> parseEntries(Map<String, dynamic> decoded) {
    final Object? rawResources = decoded['resources'];
    if (rawResources is! List) return const <EducationalResource>[];
    final List<EducationalResource> out = <EducationalResource>[];
    for (final Object? row in rawResources) {
      if (row is Map<String, dynamic>) {
        final EducationalResource? e = EducationalResource.fromMap(row);
        if (e != null) out.add(e);
      }
    }
    return out;
  }

  /// Look up a single resource by id, or null when absent.
  EducationalResource? byId(String id) {
    for (final EducationalResource e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Group [entries] (default: all) by `topic`, ordered by `_meta.topics` when
  /// present (then any unlisted topic appended in first-seen order), otherwise
  /// purely first-seen. Empty topics are omitted.
  List<ResourceGroup> grouped([List<EducationalResource>? entries]) {
    final List<EducationalResource> source = entries ?? _entries;

    // Bucket by topic, preserving asset order within each bucket.
    final Map<String, List<EducationalResource>> buckets =
        <String, List<EducationalResource>>{};
    final List<String> firstSeen = <String>[];
    for (final EducationalResource e in source) {
      final List<EducationalResource> bucket = buckets.putIfAbsent(e.topic, () {
        firstSeen.add(e.topic);
        return <EducationalResource>[];
      });
      bucket.add(e);
    }

    // Header order: the editorial `_meta.topics` order first (only those that
    // actually have entries), then any topic not listed there, first-seen.
    final List<String> order = <String>[];
    final List<String>? editorial = _topicOrder;
    if (editorial != null) {
      for (final String t in editorial) {
        if (buckets.containsKey(t) && !order.contains(t)) order.add(t);
      }
    }
    for (final String t in firstSeen) {
      if (!order.contains(t)) order.add(t);
    }

    return <ResourceGroup>[
      for (final String t in order)
        ResourceGroup(topic: t, resources: buckets[t]!),
    ];
  }

  /// Case-insensitive substring search across title, summary, description,
  /// topic, and tags. Whitespace-only or empty query returns all entries (in
  /// asset order) so the screen shows the full directory before the user types.
  /// Results preserve asset order so grouping stays stable.
  List<EducationalResource> search(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return _entries;
    return _entries
        .where((EducationalResource e) => resourceMatches(e, q))
        .toList();
  }
}

/// True when [lowercaseQuery] is a substring of the resource's title, summary,
/// description, topic or any tag. Shared with the whole-app search, so both
/// find the same entries.
bool resourceMatches(EducationalResource e, String lowercaseQuery) {
  final String q = lowercaseQuery;
  if (searchTextContains(e.title, q)) return true;
  if (searchTextContains(e.summary, q)) return true;
  if (searchTextContains(e.description, q)) return true;
  if (searchTextContains(e.topic, q)) return true;
  for (final String tag in e.tags) {
    if (searchTextContains(tag, q)) return true;
  }
  return false;
}
