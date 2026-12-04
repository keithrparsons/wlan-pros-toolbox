// SearchScreen — whole-app search (mockup 04): tools (title, description,
// keywords and help text), Educational Resources entries, Wireless and Wi-Fi
// Authentication Glossary terms and User Guide sections in one mixed list
// (Keith, 3 and 4 DEC 2026).
//
// Reached from the home search field. An autofocused, lime-bordered §8.4 input;
// a mono "N results across M categories" count line (a tool counts its
// category; resources, each glossary and the guide count as one category each); title
// matches first, then matches in content, each row with a neutral §8.17 source
// tag. Tool rows reuse the shared ToolRow (lib/widgets/tool_row.dart) and
// highlight the matched term in lime; resource rows reuse ResourceRow;
// glossary terms and guide sections are _ContentHitRow. Ranking lives in searchAll
// (lib/data/tool_search.dart, which reads the web-gated catalog).
//
// States (all explicit):
//   * empty query  → quiet "Start typing to search the whole Toolbox" hint
//   * no results   → "Nothing in the Toolbox matches '<query>'" with the
//                    construction icon
//   * success      → the mixed results list

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../data/content_type.dart';
import '../data/tool_search.dart';
import '../favorites/my_tools_item.dart';
import '../services/educational/educational_resources_service.dart';
import '../services/glossary/glossary_service.dart';
import '../services/guides/guide_sections.dart';
import '../theme/app_color_scheme.dart';
import '../theme/app_tokens.dart';
import '../widgets/centered_content.dart';
import '../widgets/content_type_chip.dart';
import '../widgets/tool_row.dart';
import 'guides/guide_reader_screen.dart';
import 'tools/educational/educational_resources_screen.dart';
import 'tools/reference/wifi_glossary_screen.dart';

/// Where an Educational Resources hit lives: its source tag, and its bucket in
/// the "across M categories" count.
const String kEducationalResourcesLabel = 'Educational Resources';

/// The same for a Wireless Glossary hit.
const String kWirelessGlossaryLabel = 'Wireless Glossary';

/// The same for a Wi-Fi Authentication Glossary hit.
const String kAuthGlossaryLabel = 'Wi-Fi Authentication Glossary';

/// The same for a User Guide section hit.
const String kUserGuideLabel = 'How this app works';

/// The whole-app search's empty-field hint, shared with the home field's
/// accessible name so the two cannot drift.
const String kSearchHint = 'Search the Toolbox…';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialQuery,
    this.glossary,
    this.authGlossary,
    this.guideMarkdown,
  });

  /// Seeds the field, so a search that started somewhere else arrives here
  /// already run rather than asking the user to type it a second time.
  ///
  /// ADDED 2026-09-17 for the in-category fallback. Keith, 2026-08-25:
  /// "searched inside a sub section for IPv4 and it only searched DOWN and
  /// thus didn't find those in network tools." A category search that finds
  /// nothing now offers the whole-app result, and handing that offer a screen
  /// with an empty box would have made it a worse answer than no offer.
  final String? initialQuery;

  /// Inject a pre-built glossary to bypass the asset load in widget tests.
  final GlossaryService? glossary;

  /// The same for the Wi-Fi Authentication Glossary.
  final GlossaryService? authGlossary;

  /// The same for the User Guide: markdown text to index instead of the asset.
  final String? guideMarkdown;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _query = '';

  /// Wireless Glossary terms; empty until the asset loads, so a search typed
  /// in the first moment simply shows no terms yet.
  List<GlossaryTerm> _glossary = const <GlossaryTerm>[];

  /// Wi-Fi Authentication Glossary terms; empty until the asset loads.
  List<GlossaryTerm> _authGlossary = const <GlossaryTerm>[];

  /// User Guide sections; empty until the asset loads.
  List<GuideSection> _guideSections = const <GuideSection>[];

  @override
  void initState() {
    super.initState();
    final GlossaryService? injected = widget.glossary;
    if (injected != null) {
      _glossary = injected.all;
    } else {
      _loadGlossary(
        kWifiGlossaryAsset,
        (List<GlossaryTerm> t) => _glossary = t,
      );
    }
    final GlossaryService? injectedAuth = widget.authGlossary;
    if (injectedAuth != null) {
      _authGlossary = injectedAuth.all;
    } else {
      _loadGlossary(
        kWifiAuthGlossaryAsset,
        (List<GlossaryTerm> t) => _authGlossary = t,
      );
    }
    final String? injectedGuide = widget.guideMarkdown;
    if (injectedGuide != null) {
      _guideSections = parseGuideSections(injectedGuide);
    } else {
      _loadGuide();
    }
    // The resource list is filled at app start. If that read failed, read it
    // again here, so a failed start-up does not quietly drop them from search.
    if (!MyToolsResources.instance.isLoaded) {
      MyToolsResources.instance.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    final String seed = widget.initialQuery?.trim() ?? '';
    if (seed.isNotEmpty) {
      _controller.text = seed;
      // Caret to the end, so the first keystroke EDITS the seeded query rather
      // than landing in front of it. The field is autofocused, so a user who
      // arrives here to refine the term is typing within the same second.
      _controller.selection = TextSelection.collapsed(offset: seed.length);
      _query = seed;
    }
  }

  Future<void> _loadGlossary(
    String asset,
    void Function(List<GlossaryTerm>) assign,
  ) async {
    try {
      final String raw = await rootBundle.loadString(asset);
      final List<GlossaryTerm> terms = GlossaryService.fromJson(raw).all;
      if (!mounted) return;
      setState(() => assign(terms));
    } on Object {
      // Glossary unreadable: search still covers everything else.
    }
  }

  Future<void> _loadGuide() async {
    try {
      final String raw = await rootBundle.loadString(kUserGuideAsset);
      final List<GuideSection> sections = parseGuideSections(raw);
      if (!mounted) return;
      setState(() => _guideSections = sections);
    } on Object {
      // Guide unreadable: search still covers everything else.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String q = _query.trim();
    final List<SearchHit> hits = searchAll(
      _query,
      resources: MyToolsResources.instance.all,
      glossary: _glossary,
      authGlossary: _authGlossary,
      guideSections: <GuideSection>[kFieldManualSection, ..._guideSections],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Search'), toolbarHeight: 64),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double edge =
                constraints.maxWidth >= AppSpacing.wideLayoutMinWidth
                ? AppSpacing.screenEdgeDesktop
                : AppSpacing.screenEdgeMobile;

            return CenteredContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      edge,
                      AppSpacing.sm,
                      edge,
                      AppSpacing.xs,
                    ),
                    child: _SearchField(
                      controller: _controller,
                      focusNode: _focusNode,
                      onChanged: (String v) => setState(() => _query = v),
                      onClear: () {
                        _controller.clear();
                        setState(() => _query = '');
                        _focusNode.requestFocus();
                      },
                    ),
                  ),
                  Expanded(child: _body(text, edge, q, hits)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _body(TextTheme text, double edge, String q, List<SearchHit> hits) {
    final AppColorScheme colors = context.colors;
    if (q.isEmpty) {
      return _HintState(
        icon: Icons.search,
        message: 'Start typing to search the whole Toolbox',
        text: text,
      );
    }
    if (hits.isEmpty) {
      return _HintState(
        icon: Icons.construction_outlined,
        message: 'Nothing in the Toolbox matches "$q"',
        text: text,
      );
    }

    final int categories = <String>{
      for (final SearchHit h in hits) _bucketOf(h),
    }.length;
    return ListView(
      padding: EdgeInsets.fromLTRB(edge, 0, edge, edge + AppSpacing.sm),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Semantics(
            liveRegion: true,
            child: Text(
              '${hits.length} ${hits.length == 1 ? 'result' : 'results'} '
              'across $categories '
              '${categories == 1 ? 'category' : 'categories'}',
              // Mono count line (mockup 04) — DM Mono tabular feel.
              style: text.bodyMedium?.copyWith(
                fontFamily: 'DM Mono',
                color: colors.textTertiary,
              ),
            ),
          ),
        ),
        for (int i = 0; i < hits.length; i++) ...<Widget>[
          _hitRow(hits[i], q),
          if (i < hits.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  /// The "across M categories" bucket of a hit: a tool's category, or the
  /// source label of anything else.
  String _bucketOf(SearchHit h) {
    if (h.tool != null) return h.tool!.categoryId;
    if (h.resource != null) return kEducationalResourcesLabel;
    if (h.guideSection != null) {
      return h.guideSection!.guideTitle ?? kUserGuideLabel;
    }
    return h.glossaryKind == GlossaryKind.authentication
        ? kAuthGlossaryLabel
        : kWirelessGlossaryLabel;
  }

  Widget _hitRow(SearchHit hit, String query) {
    final EducationalResource? resource = hit.resource;
    if (resource != null) {
      return ResourceRow(
        key: ValueKey<String>('search-resource-${resource.id}'),
        resource: resource,
        sourceLabel: kEducationalResourcesLabel,
      );
    }
    final GlossaryTerm? term = hit.glossaryTerm;
    if (term != null) {
      final bool auth = hit.glossaryKind == GlossaryKind.authentication;
      return _ContentHitRow(
        key: ValueKey<String>(
          '${auth ? 'search-auth-glossary' : 'search-glossary'}-${term.id}',
        ),
        name: term.abbr == null ? term.term : '${term.term} (${term.abbr})',
        snippet: term.definition,
        sourceLabel: auth ? kAuthGlossaryLabel : kWirelessGlossaryLabel,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => auth
                ? WifiGlossaryScreen(
                    assetPath: kWifiAuthGlossaryAsset,
                    title: 'Wi-Fi Authentication Glossary',
                    termNoun: 'Wi-Fi authentication',
                    initialQuery: term.term,
                  )
                : WifiGlossaryScreen(initialQuery: term.term),
          ),
        ),
      );
    }
    final GuideSection? section = hit.guideSection;
    if (section != null) {
      return _ContentHitRow(
        key: ValueKey<String>('search-guide-${section.heading}'),
        name: section.heading,
        snippet: section.body,
        sourceLabel: section.assetPath == null
            ? kUserGuideLabel
            : section.guideTitle ?? kUserGuideLabel,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => section.assetPath == null
                ? GuideReaderScreen(
                    assetPath: kUserGuideAsset,
                    title: 'How this app works',
                    initialHeadingAnchor: section.heading,
                  )
                : GuideReaderScreen(
                    assetPath: section.assetPath!,
                    title: section.guideTitle ?? section.heading,
                  ),
          ),
        ),
      );
    }
    return _toolRow(hit.tool!, query);
  }

  Widget _toolRow(ToolSearchHit hit, String query) {
    // Description/keyword-only hits get the "matches in content" note (mockup
    // 04). Title hits show only the source tag.
    String? note;
    switch (hit.matchedOn) {
      case ToolMatchField.title:
        note = null;
      case ToolMatchField.description:
        note = 'matches in content';
      case ToolMatchField.keyword:
        note = hit.matchedKeyword == null
            ? 'matches in content'
            : 'matches "${hit.matchedKeyword}"';
      case ToolMatchField.help:
        note = 'matches in help';
    }

    return ToolRow(
      key: ValueKey<String>('search-${hit.tool.id}'),
      tool: hit.tool,
      highlightQuery: query,
      contentType: contentTypeFor(hit.tool, hit.categoryId),
      categorySourceLabel: hit.categoryTitle,
      matchNote: note,
      onTap: () => Navigator.of(context).pushNamed(hit.tool.routeName),
    );
  }
}

/// A glossary term or User Guide section in the results: its name, a two-line
/// snippet, and the source tag. Same register as the Educational Resources row
/// (surface-1 card, §8.3 lime focus ring, chevron). Taps open the glossary
/// filtered to the term, or the guide at the section.
class _ContentHitRow extends StatefulWidget {
  const _ContentHitRow({
    required this.name,
    required this.snippet,
    required this.sourceLabel,
    required this.onTap,
    super.key,
  });

  final String name;
  final String snippet;
  final String sourceLabel;
  final VoidCallback onTap;

  @override
  State<_ContentHitRow> createState() => _ContentHitRowState();
}

class _ContentHitRowState extends State<_ContentHitRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final AppColorScheme colors = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    final String name = widget.name;

    final Border rowBorder = _focused
        ? Border.all(
            color: colors.isLight ? colors.textAccent : colors.primary,
            width: colors.isLight ? 3 : 2,
          )
        : Border.all(
            color: colors.borderStrong,
            width: colors.isLight ? 1.5 : 1,
          );

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: '$name. ${widget.snippet} ${widget.sourceLabel}.',
      child: Material(
        color: colors.surface1,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (bool f) {
            if (f != _focused) setState(() => _focused = f);
          },
          child: Container(
            decoration: BoxDecoration(
              border: rowBorder,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.rowPadding,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        name,
                        style: text.bodyLarge?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.snippet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ContentTypeChip(label: widget.sourceLabel),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                  child: Icon(
                    Icons.chevron_right,
                    color: colors.textTertiary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The autofocused, lime-on-focus §8.4 search field with a clear affordance.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppColorScheme colors = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: true,
      onChanged: onChanged,
      style: text.bodyLarge?.copyWith(color: colors.textPrimary),
      decoration: InputDecoration(
        prefixIcon: Icon(Icons.search, color: colors.textTertiary),
        hintText: kSearchHint,
        suffixIcon: controller.text.isEmpty
            ? null
            // Explicit accessible name (WCAG 2.2 AA SC 4.1.2, GL-003 §8.16).
            // `tooltip:` is NOT an accessible name: Flutter keeps it in a
            // separate field that macOS maps to AXHelp, not AXTitle, so an
            // icon-only button reads as `label="" button=true`. `enabled:` is
            // set explicitly so the node reads as an ENABLED button rather than
            // leaving isEnabled unset (which AT announces as disabled); the
            // clear action is always available while this affordance renders.
            : Semantics(
                button: true,
                enabled: true,
                label: 'Clear search',
                child: IconButton(
                  onPressed: onClear,
                  tooltip: 'Clear search',
                  icon: Icon(Icons.cancel_outlined, color: colors.textTertiary),
                ),
              ),
      ),
      textInputAction: TextInputAction.search,
    );
  }
}

/// Shared quiet state for the empty-query hint and the no-results message.
class _HintState extends StatelessWidget {
  const _HintState({
    required this.icon,
    required this.message,
    required this.text,
  });

  final IconData icon;
  final String message;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final AppColorScheme colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: colors.textTertiary),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
