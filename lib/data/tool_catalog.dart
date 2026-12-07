// Tool catalog — single source of truth for what appears on the home grid and
// what tools each category exposes.
//
// Category structure: the reorganization Keith ruled 2026-06-01, which
// SUPERSEDES the prior LOCKED 6-category map
// (Deliverables/2026-05-30-quick-reference-additions-triage/
//  LOCKED-6-category-structure.md).
//
// THIS COMMENT SAID "the 4-category reorganization" AND "the four current
// categories" UNTIL 2026-09-13, AND THERE ARE FIVE. Educational Resources was
// added after this was written and nothing brought the header along, because
// nothing checks prose against the list below it. The same drift ran in
// GL-003, which called it "the 8-category home screen" in three places -- a
// number that was never right for any structure this file has ever held.
//
// SO THE COUNT IS NOT WRITTEN DOWN HERE EITHER. It is a fact about
// kToolCategories, and the home grid is data-driven from that list and renders
// however many exist. Read it when you need it:
//     grep -c "^  ToolCategory(" lib/data/tool_catalog.dart
//
// The categories, in home-grid order:
//   1. Test Network    — live Wi-Fi/internet diagnostics (NEW; holds the three
//                         pinned tools moved out of Networking Tools:
//                         wifi-vs-internet, wifi-info, net-quality).
//   2. Networking Tools — the remaining networking utilities (lookups, scans,
//                         subnetting, inspectors, etc.).
//   3. Calculators & Tools — id stays 'rf-calculators' (stable; backs routes,
//                         assets, tests); title broadened from 'Calculators'.
//                         Absorbs all former Planning Tools.
//   4. Quick Reference — reference tables + the former Command & Capture and
//                         Checklists tools.
//   5. Educational Resources — curated external places to learn Wi-Fi. Added
//                         after the reorganization above; its tile is
//                         intercepted in home_screen.dart to push the
//                         dedicated directory screen rather than CategoryScreen.
//   6. Wi-Fi Classroom — WLAN Pros teaching material: lessons, simulators and
//                         course handouts (2026-09-26, Keith: "Own section,
//                         next to Educational Resources"; "Lessons and
//                         handouts, all ours"). Grouped in teaching order, not
//                         A-Z. Only the simulators sit behind the large-screen
//                         notice.
// The three dissolved categories (Planning Tools, Command & Capture,
// Checklists) merged their tools into the survivors per this map; nothing was
// dropped or duplicated. The tappable-checklist screen type
// (checklist_screen.dart) still renders the Pax-transcribed card content via
// the consts in data/checklists.dart — only the home category changed.
//
// Display-title rename pass (prior LOCKED map "Display-title rename pass"):
// titles were reclustered by function (e.g. "DNS Lookup" → "Lookup (DNS)"). The
// catalog `id` strings are STABLE and unchanged — they back 60 icon/graphic
// asset files, every route, and every test. Titles change; ids never.

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';

import '../services/network/ap_scan_service.dart';
import '../services/network/join_backend_selector.dart'
    show deviceCanJoinNatively;
import '../services/network/pi_backend.dart';
import 'tool_keywords.dart';

/// A single tool that can be launched from a category screen.
@immutable
class ToolEntry {
  const ToolEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.routeName,
    this.isLive = false,
    this.keywords = const <String>[],
    this.subgroup,
    this.nativeScanOnly = false,
  });

  /// Stable identifier (kebab-case). Used as the route argument and for
  /// telemetry later. NEVER renamed — backs asset files, routes, and tests.
  final String id;

  /// Title shown on the category tile / list row.
  final String title;

  /// One-line description shown under the title.
  final String description;

  /// Route name passed to `Navigator.pushNamed`. Ignored when `isLive` false.
  final String routeName;

  /// `true` when the tool is shippable; `false` renders as a disabled
  /// "Coming soon" row.
  final bool isLive;

  /// Synonyms, abbreviations, and domain terms a user might TYPE to find this
  /// tool that are NOT already in the title or description (e.g. `fspl` →
  /// 'path loss', 'attenuation'). Powers the global + in-category search
  /// (lib/data/tool_search.dart). Kept out of this file: the vocabulary lives
  /// in lib/data/tool_keywords.dart (one Keith-reviewable map) and is merged in
  /// by [_withKeywords] when the catalog is built, so the search index can be
  /// iterated without touching the catalog structure. Default `const []` keeps
  /// the constructor backward-compatible. Keywords describe what a tool DOES,
  /// never aspirational capability (GL-005).
  final List<String> keywords;

  /// Optional section a tool belongs to WITHIN its category, for the grouped
  /// category screen (Quick Reference, Calculators & Tools). `null` → the tool
  /// falls into a trailing "Other" section. Section ORDER is editorial, set by
  /// [kCategorySubgroupOrder] in lib/data/tool_subgroups.dart — never
  /// alphabetical on this string. Categories without an entry in that map render
  /// flat (no headers), so this field is additive and leaves the pinned
  /// Test Network ordering untouched.
  final String? subgroup;

  /// `true` when the tool depends on a native nearby-AP (Wi-Fi) scan, which is
  /// only wired on some platforms. The [_buildCatalog] NATIVE filter keeps such
  /// a tool only on the platforms listed in [kNativeScanPlatforms] and drops it
  /// everywhere else native, so a gated tool stays out of all navigation and
  /// search surfaces there. On WEB the tool is KEPT and shows with a
  /// web-unavailable warning (interface parity, Keith 2026-06-09) — see
  /// [kWebUnavailableToolIds]. Default `false` keeps the constructor
  /// backward-compatible.
  final bool nativeScanOnly;

  /// Returns a copy of this entry with [keywords] replaced. Used only by the
  /// catalog builder to fold in the external vocabulary; not for general use.
  ToolEntry _copyWithKeywords(List<String> keywords) => ToolEntry(
    id: id,
    title: title,
    description: description,
    routeName: routeName,
    isLive: isLive,
    keywords: keywords,
    subgroup: subgroup,
    nativeScanOnly: nativeScanOnly,
  );
}

/// One of the home-grid categories.
@immutable
class ToolCategory {
  const ToolCategory({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.tools,
    this.iconAsset,
    this.exampleToolTitles = const <String>[],
    this.countLabelOverride,
    this.isNew = false,
  });

  final String id;
  final String title;
  final String summary;
  final IconData icon;
  final List<ToolEntry> tools;

  /// Optional bespoke Tier-2 SVG glyph for the home-grid category tile
  /// (GL-003 §8.6 / §8.6.1). When set, the tile renders this `currentColor`
  /// line SVG (runtime-tinted lime when live, tertiary when placeholder) in
  /// place of the Material [icon]. When `null` (the default for most
  /// categories), the tile falls back to the Material [icon]. The path points
  /// at the already-registered `assets/tool-icons/` dir (e.g.
  /// 'assets/tool-icons/educational-resources.svg').
  final String? iconAsset;

  /// Curated example tool titles shown on the home tile (mockups 01/05), joined
  /// by " · " (e.g. "FSPL · EIRP · Link Budget"). When empty, the tile falls
  /// back to the first few tool titles in display order, so a category always
  /// previews its contents even if no examples are set. Titles must match live
  /// tools — never assert a capability that isn't there (GL-005).
  final List<String> exampleToolTitles;

  /// Optional label shown in place of the numeric count badge on the home tile
  /// (e.g. "~27" for an illustrative count). When `null`, the tile renders the
  /// exact live tool count. Today no category sets this — it exists for the
  /// 6-category future.
  final String? countLabelOverride;

  /// When `true`, the tile shows a lime "NEW" pill instead of a count badge —
  /// for a category genuinely NEW TO USERS post-launch. The capability is built
  /// now (mockups 01/05) but, per Keith (2026-06-03), NOTHING sets it in this
  /// build: the app hasn't gone public, so nothing is "new to a user" yet.
  final bool isNew;

  /// Whether at least one tool in this category is live. Used to grey the
  /// home-grid tile when the entire category is placeholder.
  bool get hasLiveTool => tools.any((t) => t.isLive);
}

/// Tool ids that CANNOT function in a browser and therefore carry an honest
/// "Not available on the web" warning on web (Keith, 2026-06-09 — interface
/// parity).
///
/// THE CHANGE FROM THE OLD MODEL: web no longer HIDES the network/Wi-Fi tools.
/// Every tile appears on web exactly as it does on macOS/Android, so the
/// interface looks identical across platforms. The tools listed here open to
/// the SAME honest unavailable surface the app already shows natively (the
/// `NetworkUnavailableView` web state, or the `_AndroidOnly` state for the
/// Android-only scan) and carry a small "Web" badge on their tile, mirroring
/// exactly how the app already warns when a tool can't run on iOS.
///
/// THE MEMBERSHIP RULE (GL-005 honesty): a tool is in this set ONLY when it
/// genuinely cannot run in a browser — it needs a raw/TCP/UDP socket, an ICMP
/// echo, a native Wi-Fi/CoreWLAN or cellular bridge, a cross-origin HTTP read,
/// a LAN scan, the Android nearby-AP scan, or a platform method channel. Tools
/// that run identically in a browser are NOT listed here and behave normally:
///   * mac-oui-lookup — bundled offline IEEE OUI table, no I/O.
///   * ipv4-subnet / ipv6-subnet — pure subnet math, no I/O.
///   * my-current-location — `geolocator` uses the browser Geolocation API and
///     renders its own honest "Location unavailable" state when denied.
///   * every Calculator, Quick Reference, Educational Resources and Wi-Fi
///     Classroom tool.
///
/// WEB-ONLY. This set is consulted exclusively through [toolUnavailableOnWeb],
/// which short-circuits to `false` off web, so native iOS/macOS/Android tile
/// behavior (incl. nearby-ap-scan staying hidden natively on Apple platforms)
/// is byte-for-byte unchanged.
const Set<String> kWebUnavailableToolIds = <String>{
  // Test Network — live Wi-Fi / internet / cellular diagnostics.
  'net-quality', // socket throughput/latency probes
  'wifi-info', // native Wi-Fi link metrics (CoreWLAN / platform bridge)
  'cellular-info', // native cellular radio bridge
  'roaming-log', // live Wi-Fi BSSID monitoring (CoreWLAN poll / iOS bridge)
  'bss-load', // beacon information elements via the macOS platform channel
  // Networking Tools — socket / lookup / scan / native utilities.
  'interface-info', // reads the device interface table
  // Shells out to ifconfig / networksetup / route on macOS, or asks the Pi for
  // its own link table. A browser can do neither and says so on the screen.
  'link-info',
  // Pi-only: it POSTs to /toolboxapi/wifi-connect, which exists only on a Pi.
  'join-network',
  'device-info', // device system facts via platform bridge
  'dns-lookup', // DNS-over-HTTPS via dart:io HttpClient (no web path)
  'port-scan', // raw TCP connect scan
  'egress-check', // TCP connects and UDP datagrams to public servers
  'ping', // TCP-handshake RTT probe (socket)
  'icmp-ping', // raw ICMP echo
  'ping-plotter', // sustained socket ping
  'ping-sweep', // subnet TCP-probe sweep
  'network-discovery', // LAN host + service scan
  'nearby-ap-scan', // Android Wi-Fi scan API (also hidden natively off Android)
  'traceroute', // OS traceroute path
  'mobile-traceroute', // ICMP TTL-walk
  'ssl-inspect', // raw outbound TLS socket
  'http-headers', // cross-origin header read (CORS-blocked in a browser)
  'whois', // raw TCP/43 socket
  'wake-on-lan', // UDP broadcast magic packet
  'arp-ndp', // neighbor table / raw sockets
  'bgp-asn', // RIPEstat over dart:io HttpClient (CORS unverified)
  'ip-geo', // ipinfo.io over dart:io HttpClient (CORS unverified)
  'packet-sender', // raw TCP/UDP socket
  'ntp-time', // SNTP over an outbound UDP/123 datagram socket
};

/// True when [toolId] cannot function in a browser AND we are running on web,
/// so the UI should show the honest web-unavailable warning (badge on the tile,
/// `NetworkUnavailableView` on the screen). Off web this is ALWAYS false, which
/// keeps native iOS/macOS/Android behavior unchanged — the set is web-only.
///
/// PI-HOSTED EXCEPTION (brief Phase A): when this web bundle is served from a
/// WLAN Pi, a same-origin `/toolboxapi/` backend CAN do the network work for the
/// tools it serves ([PiBackend.canServe]). Those tools route through the Pi and
/// are genuinely available, so they drop the web-unavailable badge/fallback. On
/// Netlify (no backend) `PiBackend.available` is false, so the set behaves
/// exactly as before and every listed tool stays hidden — one artifact, two
/// behaviors.
bool toolUnavailableOnWeb(String toolId) =>
    (kIsWeb &&
        kWebUnavailableToolIds.contains(toolId) &&
        !PiBackend.canServe(toolId)) ||
    (kPiOnlyToolIds.contains(toolId) &&
        !PiBackend.available &&
        !_deviceServesItself(toolId));

/// WHY a tool is unavailable here, so the badge can say something TRUE.
///
/// FOUND BY KEITH 2026-09-06, USING THE APP ON WINDOWS. Join a Network carried a
/// badge reading "Web" on a native desktop. The gate was right -- the tool needs
/// a WLAN Pi and there is not one -- but the WORD was wrong twice over: it is
/// not a web limitation, and the machine reading it was not a browser. A user
/// told "Web" on Windows learns nothing except that the app is confused.
///
/// The two causes are genuinely different and now say so.
enum ToolUnavailableReason {
  /// Running in a browser, and this tool needs something a browser cannot do.
  web,

  /// The tool drives a WLAN Pi's own radio, and no Pi backend is serving.
  needsWlanPi,
}

/// The reason [toolUnavailableOnWeb] is true, or null when the tool is fine.
ToolUnavailableReason? toolUnavailableReason(String toolId) {
  if (kPiOnlyToolIds.contains(toolId) &&
      !PiBackend.available &&
      !_deviceServesItself(toolId)) {
    return ToolUnavailableReason.needsWlanPi;
  }
  if (kIsWeb &&
      kWebUnavailableToolIds.contains(toolId) &&
      !PiBackend.canServe(toolId)) {
    return ToolUnavailableReason.web;
  }
  return null;
}

/// Whether THIS device can perform [toolId] with its own hardware, making a
/// WLAN Pi unnecessary rather than merely absent.
///
/// ADDED 2026-09-16 FOR NATIVE JOIN, AND SCOPED TO ONE TOOL ON PURPOSE. Join a
/// Network is in [kPiOnlyToolIds] because no native path existed. One now does,
/// on Windows, proven against a real radio. Removing the tool from the set
/// outright would ungate it on iOS and Android too, where nothing can join, and
/// the tile would offer a screen that cannot work.
///
/// So the set still says "this needs a Pi" and this function says "except where
/// the device does it itself". Any other Pi-only tool is unaffected, because the
/// switch names the tool rather than testing the platform alone.
bool _deviceServesItself(String toolId) =>
    toolId == 'join-network' && deviceCanJoinNatively;

/// Tools that run ONLY on a WLAN Pi, and the inverse of the set above.
///
/// FOUND BY KEITH 2026-09-04, USING THE APP ON A MacBOOK. Join a Network was
/// offered with no badge, described as *"associate this WLAN Pi\'s own radio to
/// it"* to a man holding a Mac, and could not possibly work:
/// `join_network_screen.dart` constructs a [PiBackendClient] unconditionally,
/// and that client only runs on web behind `PiBackend.available`.
///
/// **THE GATE ABOVE WAS DOING EXACTLY WHAT IT WAS TOLD.** `join-network` IS in
/// [kWebUnavailableToolIds], but `toolUnavailableOnWeb` short-circuits to false
/// OFF web on purpose, so that native tile behaviour stays byte-for-byte
/// unchanged. That is correct for every other member of that set, because they
/// are NATIVE tools a browser cannot run.
///
/// **Join a Network is the opposite shape and was in the wrong set.** It runs
/// only IN a browser, served BY a Pi. The set\'s own membership rule says so:
/// *"a tool is in this set ONLY when it genuinely cannot run in a browser."*
/// This set is the missing half: tools that cannot run ANYWHERE except a Pi.
///
/// The condition is [PiBackend.available] rather than [PiBackend.canServe],
/// because canServe additionally requires membership of `servedToolIds` and a
/// Pi-only tool that is not yet served should read as unavailable-here, not as
/// a tool that exists on this device.
const Set<String> kPiOnlyToolIds = <String>{
  // Associates the PI\'S OWN radio. NO NATIVE PATH HAS BEEN BUILT -- which is a
  // statement about this codebase, not about the platforms.
  //
  // CORRECTED 2026-09-06. This comment used to say joining "is not something
  // those platforms expose to an unprivileged app". Our own research refutes
  // that for two of them (Deliverables/2026-09-01-ssid-picker-platform-apis):
  // Windows joins via Win32 WlanConnect or WinRT WiFiAdapter.ConnectAsync, and
  // macOS can join too, though it may demand an administrator password. iOS and
  // Android are the genuinely restricted pair.
  //
  // The distinction matters because it changes what "unavailable" means: not
  // impossible, just unbuilt. Keith asked for the Windows picker on 2026-09-06,
  // on the reasonable grounds that the scan it would feed from now works.
  'join-network',
};

/// Catalog seed — the 4-category reorganization (Keith, 2026-06-01; see file
/// header). The list order IS the home-grid order: Test Network, Networking
/// Tools, Calculators & Tools, Quick Reference, Educational Resources, Wi-Fi
/// Classroom. Tool order within each category is presentation-sorted in
/// category_screen.dart (alphabetical, except the pinned tools in Test Network
/// and the teaching order of Wi-Fi Classroom).
///
/// This is the FULL, platform-agnostic catalog. UI consumers read
/// [kToolCategories] (below). On web, every tile in this list now appears (no
/// category is hidden, no Android-only tool is dropped) so the interface looks
/// identical across platforms; tools that can't run in a browser carry a web
/// warning instead (see [kWebUnavailableToolIds] / [toolUnavailableOnWeb]).
/// Only touch this raw list when adding/removing a tool from the product itself.
const List<ToolCategory> _kAllToolCategories = <ToolCategory>[
  // ───────────────────────── 1. Test Network ────────────────────────
  // NEW (2026-06-01). The live Wi-Fi/internet diagnostics moved out of
  // Networking Tools, pinned in this order on the category screen (Keith,
  // 2026-06-01): consumer one-tap first, then the deeper pro tools.
  // test-my-connection, net-quality, wifi-info, wifi-vs-internet.
  ToolCategory(
    id: 'test-network',
    title: 'Test Network',
    summary: 'Live Wi-Fi and internet diagnostics',
    icon: Icons.network_check,
    // Home-tile example list (mockup 01/05). Curated headliners; titles match
    // live tools (GL-005). Falls back to first-N tool titles if left empty.
    exampleToolTitles: <String>[
      'Network Quality',
      'Wi-Fi Information',
      'Cellular Information',
    ],
    tools: <ToolEntry>[
      // Wave 4 (Keith, 2026-06-04): the consumer `test-my-connection` and pro
      // `wifi-vs-internet` tools merged into ONE tool reached via the home hero
      // card, so BOTH tiles were removed from this category (full catalog
      // removal — not tiled, not searchable; the home hero is the entry point).
      // The merged screen still lives at /tools/test-my-connection, and
      // /tools/wifi-vs-internet redirects to it (deep links keep working).
      ToolEntry(
        id: 'net-quality',
        title: 'Network Quality',
        description:
            'Latency, jitter, loss, throughput, responsiveness, and site '
            'reachability',
        routeName: '/tools/net-quality',
        isLive: true,
      ),
      ToolEntry(
        id: 'wifi-info',
        title: 'Wi-Fi Information',
        description:
            'Live Wi-Fi link details: SSID, BSSID, RSSI, noise, SNR, channel, '
            'width, band, standard (macOS)',
        routeName: '/tools/wifi-info',
        isLive: true,
      ),
      ToolEntry(
        id: 'cellular-info',
        title: 'Cellular Information',
        description:
            'Carrier, radio technology, signal bars, country code, and '
            'roaming (iPhone)',
        routeName: '/tools/cellular-info',
        isLive: true,
      ),
      // Feature 2 (Felix 2026-06-13): the foreground Roaming Log — records each
      // BSSID transition within the same SSID while the screen is open. Built on
      // the shared live sampler (macOS CoreWLAN poll / iOS companion Shortcut).
      ToolEntry(
        id: 'roaming-log',
        title: 'Roaming Log',
        description:
            'Records each time your device roams between access points on the '
            'same network (foreground session)',
        routeName: '/tools/roaming-log',
        isLive: true,
      ),
      // Felix 2026-08-02 (Keith's direct ask): the BSS Load readout, the first
      // non-test consumer of `bss_load_decoder.dart`. Lives beside Wi-Fi
      // Information because it answers the sibling question about the same
      // radio: not "what is my link doing" but "what does the access point say
      // about its own load".
      ToolEntry(
        id: 'bss-load',
        title: 'BSS Load',
        description:
            'The access point\'s own advertised station count, channel '
            'utilization, and available admission capacity, read from beacon '
            'element 11 (macOS)',
        routeName: '/tools/bss-load',
        isLive: true,
      ),
    ],
  ),

  // ──────────────────────── 2. Networking Tools ─────────────────────
  // The networking utilities MINUS the three diagnostics moved to Test Network.
  // Display titles reclustered by function per the prior rename pass.
  ToolCategory(
    id: 'networking',
    title: 'Networking Tools',
    summary: 'Interface info, lookups, scans, discovery',
    icon: Icons.lan_outlined,
    // Mockup 01 showed "Wi-Fi Information" here, but that tool lives in Test
    // Network — examples must name tools that are actually in this category
    // (GL-005). Headliners drawn from real Networking Tools entries.
    exampleToolTitles: <String>[
      'Ping (TCP)',
      'Traceroute (System)',
      'Network Discovery',
      'Ping Sweep',
    ],
    tools: <ToolEntry>[
      ToolEntry(
        id: 'interface-info',
        title: 'Interface Information',
        description: 'Local IPs, gateway, DNS, Wi-Fi link, interface type',
        routeName: '/tools/interface-info',
        isLive: true,
        subgroup: 'This Device',
      ),
      ToolEntry(
        id: 'join-network',
        title: 'Join a Network',
        // NAMES NO RADIO AT ALL, and that is the fix. Every earlier wording
        // named one: "this WLAN Pi's own radio" was written for the Pi edition
        // and read as nonsense on a Mac (Keith, 2026-09-04); "a WLAN Pi radio"
        // replaced it and was still wrong the moment 1.10.0 gave macOS and
        // Windows a native join, because on those the Pi is not involved.
        //
        // The tile is no longer Pi-only: _deviceServesItself ungates it wherever
        // deviceCanJoinNatively is true. So the description cannot assume WHICH
        // radio joins, and this wording does not have to be revisited the next
        // time a platform gains one.
        description:
            'Pick an SSID and associate to it, then see exactly which '
            'AP you landed on',
        routeName: '/tools/join-network',
        isLive: true,
        subgroup: 'This Device',
      ),
      ToolEntry(
        id: 'link-info',
        title: 'Link Info',
        description:
            'Every interface by what it IS: carrier, negotiated speed, '
            'duplex, and which one is carrying your traffic',
        routeName: '/tools/link-info',
        isLive: true,
        subgroup: 'This Device',
      ),
      ToolEntry(
        id: 'device-info',
        title: 'Device Info',
        description:
            'Device model, total memory, uptime, and cellular IP, the '
            "device's own system facts",
        routeName: '/tools/device-info',
        isLive: true,
        subgroup: 'This Device',
      ),
      ToolEntry(
        id: 'dns-lookup',
        title: 'Lookup (DNS)',
        description:
            'Dig-style all-records view + single-type and reverse PTR over '
            'DNS-over-HTTPS',
        routeName: '/tools/dns-lookup',
        isLive: true,
        subgroup: 'Names & Ownership',
      ),
      ToolEntry(
        id: 'port-scan',
        title: 'Port Scan',
        description: 'TCP connect scan: common ports preset or custom range',
        routeName: '/tools/port-scan',
        isLive: true,
        subgroup: 'Discovery & Scanning',
      ),
      ToolEntry(
        id: 'egress-check',
        title: 'What This Network Lets Out',
        description:
            'Which mail, SSH, DNS, call and web ports get out of this '
            'network. Runs only when you tap',
        routeName: '/tools/egress-check',
        isLive: true,
        subgroup: 'Discovery & Scanning',
      ),
      ToolEntry(
        id: 'ping',
        title: 'Ping (TCP)',
        description:
            'TCP-handshake round-trip probe (not ICMP). Works on every '
            'platform incl. sandboxed desktop',
        routeName: '/tools/ping',
        isLive: true,
        subgroup: 'Reachability & Path',
      ),
      ToolEntry(
        id: 'icmp-ping',
        title: 'Ping (ICMP)',
        description:
            'Real ICMP echo round-trip (mobile): live RTT, min/avg/max, loss',
        routeName: '/tools/icmp-ping',
        isLive: true,
        subgroup: 'Reachability & Path',
      ),
      ToolEntry(
        id: 'ping-plotter',
        title: 'Ping Plotter',
        description:
            'Sustained ping charted over time: live latency trend with '
            'min/avg/max, jitter, and visible dropped probes',
        routeName: '/tools/ping-plotter',
        isLive: true,
        subgroup: 'Reachability & Path',
      ),
      ToolEntry(
        id: 'ping-sweep',
        title: 'Ping Sweep',
        description:
            'Discover responsive hosts on a subnet: TCP-probe sweep, no ICMP',
        routeName: '/tools/ping-sweep',
        isLive: true,
        subgroup: 'Discovery & Scanning',
      ),
      ToolEntry(
        id: 'network-discovery',
        title: 'Network Discovery',
        description:
            'Find live hosts on your network: name, services, device type, '
            'and vendor (desktop)',
        routeName: '/tools/network-discovery',
        isLive: true,
        subgroup: 'Discovery & Scanning',
      ),
      // Nearby AP Scan — wired for Android and macOS. Lists nearby Wi-Fi access
      // points (SSID, BSSID, channel, band, RSSI) via the Android Wi-Fi scan API
      // and the macOS CoreWLAN scan, both behind one method channel and one Dart
      // model. Gated via `nativeScanOnly` and dropped from the catalog on every
      // other native platform (see [_buildCatalog]). Per-platform reality: iOS
      // blocks nearby-AP scanning at the OS level; Windows IS capable via its
      // Native Wifi API (WlanGetNetworkBssList already fetches every BSS) but
      // that path is written-not-verified on real hardware, so it stays dark
      // and the tool is dropped there. No asset resolver — the screen reads a
      // native MethodChannel through ApScanService.
      ToolEntry(
        id: 'nearby-ap-scan',
        title: 'Nearby AP Scan',
        description:
            // No platform parenthetical: the tool is already platform-gated by
            // kNativeScanPlatforms below, so this description is only ever read
            // where the scan is available. Naming platforms here restated a
            // gate the catalog already enforces, in a claim class the app
            // cannot support.
            'List nearby Wi-Fi access points: SSID, BSSID, channel, band, '
            'and signal',
        routeName: '/tools/nearby-ap-scan',
        isLive: true,
        nativeScanOnly: true,
        subgroup: 'Discovery & Scanning',
      ),
      ToolEntry(
        id: 'traceroute',
        title: 'Traceroute (System)',
        description: 'Hop-by-hop path via the OS traceroute: desktop',
        routeName: '/tools/traceroute',
        isLive: true,
        subgroup: 'Reachability & Path',
      ),
      ToolEntry(
        id: 'mobile-traceroute',
        title: 'Traceroute (Mobile)',
        description:
            'Hop-by-hop path via an ICMP TTL-walk: Android (iOS unsupported)',
        routeName: '/tools/mobile-traceroute',
        isLive: true,
        subgroup: 'Reachability & Path',
      ),
      ToolEntry(
        id: 'ssl-inspect',
        title: 'Inspector (SSL/TLS)',
        description: 'Certificate fields, validity, SAN, fingerprints over TLS',
        routeName: '/tools/ssl-inspect',
        isLive: true,
        subgroup: 'Services & Protocols',
      ),
      ToolEntry(
        id: 'http-headers',
        title: 'Inspector (HTTP Header)',
        description: 'Status, redirect chain, and all response headers',
        routeName: '/tools/http-headers',
        isLive: true,
        subgroup: 'Services & Protocols',
      ),
      ToolEntry(
        id: 'whois',
        title: 'WHOIS',
        description: 'Domain / IP registration record over WHOIS (port 43)',
        routeName: '/tools/whois',
        isLive: true,
        subgroup: 'Names & Ownership',
      ),
      ToolEntry(
        id: 'wake-on-lan',
        title: 'Wake-on-LAN',
        description: 'Send a magic packet to wake a host by MAC address',
        routeName: '/tools/wake-on-lan',
        isLive: true,
        subgroup: 'Services & Protocols',
      ),
      ToolEntry(
        id: 'arp-ndp',
        title: 'Lookup (ARP/NDP)',
        description: 'Discover local neighbors: IP and MAC where exposed',
        routeName: '/tools/arp-ndp',
        isLive: true,
        subgroup: 'Discovery & Scanning',
      ),
      ToolEntry(
        id: 'bgp-asn',
        title: 'Lookup (BGP/ASN)',
        description: 'ASN, holder, prefix, registry, peers via RIPEstat',
        routeName: '/tools/bgp-asn',
        isLive: true,
        subgroup: 'Names & Ownership',
      ),
      ToolEntry(
        id: 'ip-geo',
        title: 'IP Geolocation',
        description: 'Country, city, coordinates, timezone, ISP, ASN',
        routeName: '/tools/ip-geo',
        isLive: true,
        subgroup: 'Names & Ownership',
      ),
      // My Current Location (BF5-16): auto-runs the GPS fix on open and shows
      // latitude / longitude / altitude / accuracy directly. Reuses the
      // DeviceLocationService backend behind the Lat / Long calculator so the
      // answers are not buried in a converter people don't find.
      ToolEntry(
        id: 'my-current-location',
        title: 'Current Location',
        description:
            'Your GPS latitude, longitude, altitude, and accuracy: read on '
            'open',
        routeName: '/tools/my-current-location',
        isLive: true,
        subgroup: 'This Device',
      ),
      ToolEntry(
        id: 'mac-oui-lookup',
        title: 'MAC Vendor OUI Lookup',
        description:
            'MAC → vendor from a bundled IEEE OUI table, fully offline',
        routeName: '/tools/mac-oui',
        isLive: true,
        subgroup: 'Names & Ownership',
      ),
      ToolEntry(
        id: 'packet-sender',
        title: 'Packet Sender',
        description: 'Send a custom TCP/UDP payload and read the reply',
        routeName: '/tools/packet-sender',
        isLive: true,
        subgroup: 'Services & Protocols',
      ),
      ToolEntry(
        id: 'ntp-time',
        title: 'Time Server (NTP)',
        description:
            'Query an NTP server over SNTP: server time, your clock offset, '
            'and round-trip delay',
        routeName: '/tools/ntp-time',
        isLive: true,
        subgroup: 'Services & Protocols',
      ),
    ],
  ),

  // ─────────────────────── 3. Calculators & Tools ───────────────────
  // id stays 'rf-calculators' (stable — backs routes, assets, tests). Title
  // broadened from 'Calculators'. Original RF/GPS/signal calculators plus ALL
  // former Planning Tools (PoE Budget, Throughput, Capacity, PtP) appended.
  ToolCategory(
    id: 'rf-calculators',
    title: 'Calculators & Tools',
    summary: 'RF, IP, GPS, signal, and planning math: subnets, FSPL, EIRP, PoE',
    icon: Icons.calculate_outlined,
    exampleToolTitles: <String>[
      'IP Subnet Calculator (IPv4)',
      'Free Space Path Loss',
      'EIRP Calculator',
      'dBm / Watt Converter',
    ],
    tools: <ToolEntry>[
      // IP & Addressing (2026-08-25) — MOVED here from Networking Tools on
      // Keith's ruling after he went looking for a subnet calculator, checked
      // Calculators, checked Quick Reference, and concluded the app had only
      // reference tables. It did not: these three shipped and were simply
      // filed somewhere a person looking for a calculator would never look.
      //
      // These are pure math with no I/O — the same shape as every other tool in
      // this category — so this is where they belong. ids and routeNames are
      // UNCHANGED (they back routes, tests, help entries and the keyword index);
      // only category membership and subgroup moved. Networking Tools keeps the
      // tools that actually touch the network.
      ToolEntry(
        id: 'ipv4-subnet',
        title: 'IP Subnet Calculator (IPv4)',
        description: 'Network, broadcast, host range, mask ⇄ prefix, CIDR math',
        routeName: '/tools/ipv4-subnet',
        isLive: true,
        subgroup: 'IP & Addressing',
      ),
      ToolEntry(
        id: 'ipv6-subnet',
        title: 'IP Subnet Calculator (IPv6)',
        description: 'IPv6 prefix, expansion, and address counts',
        routeName: '/tools/ipv6-subnet',
        isLive: true,
        subgroup: 'IP & Addressing',
      ),
      // Subnet Planner (2026-08-02): the IPv4 block math that spans MORE THAN
      // ONE network. Two modes behind one tile — carve a parent block into
      // right-sized subnets (VLSM), or aggregate a list into a covering
      // supernet. Deliberately not two tiles: they are two directions of the
      // same operation over the same multi-line list, and the single-network
      // math stays on ipv4-subnet.
      ToolEntry(
        id: 'subnet-planner',
        title: 'Subnet Planner (VLSM)',
        description:
            'Carve a block into right-sized subnets, or summarize a list into '
            'a supernet',
        routeName: '/tools/subnet-planner',
        isLive: true,
        subgroup: 'IP & Addressing',
      ),
      // MTU / MSS (2026-09-17). Filed beside the subnet calculators rather
      // than in Networking Tools for the reason Keith established on
      // 2026-08-25: he went looking for a subnet calculator in Calculators &
      // Tools, did not find one, and reasonably concluded the app only had
      // reference tables. A tool with "calculator" in its job belongs where a
      // person looks for calculators.
      //
      // NOT Path MTU Discovery. That is a different, unbuilt tool that probes a
      // real path over dart:ffi and is gated on a spike nobody has run
      // (Deliverables/2026-07-08-vpn-network-tools-buildprep/spec-3-path-mtu.md).
      // This one is arithmetic and runs everywhere including web.
      ToolEntry(
        id: 'mtu-mss',
        title: 'MTU & MSS Calculator',
        description:
            'What MSS survives a tunnel, and what MTU an observed MSS implies',
        routeName: '/tools/mtu-mss',
        isLive: true,
        subgroup: 'IP & Addressing',
      ),
      ToolEntry(
        id: 'dbm-watt-converter',
        title: 'dBm / Watt Converter',
        description: 'Live two-way conversion across dBm, Watts, and mW',
        routeName: '/tools/dbm-watt',
        isLive: true,
        subgroup: 'Conversions',
      ),
      ToolEntry(
        id: 'channel-frequency',
        title: 'Channel / Frequency',
        description:
            'Convert Wi-Fi channels to center frequency and back, '
            '2.4 / 5 / 6 GHz, with bonded widths',
        routeName: '/tools/channel-frequency',
        isLive: true,
        subgroup: 'Conversions',
      ),
      ToolEntry(
        id: 'fspl',
        title: 'Free Space Path Loss',
        description: 'FSPL for any frequency and distance',
        routeName: '/tools/fspl',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'eirp',
        title: 'EIRP Calculator',
        description: 'Effective isotropic radiated power',
        routeName: '/tools/eirp',
        isLive: true,
        subgroup: 'Antenna & Coverage',
      ),
      ToolEntry(
        id: 'fresnel',
        title: 'Fresnel Zone',
        description: 'First-zone radius and 60% clearance',
        routeName: '/tools/fresnel',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'cable-loss',
        title: 'Cable Loss',
        description: 'Coax loss by cable type, length, and frequency',
        routeName: '/tools/cable-loss',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'link-budget',
        title: 'Link Budget',
        description: 'Received signal and fade margin end to end',
        routeName: '/tools/link-budget',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'wavelength',
        title: 'Wavelength',
        description: 'Wavelength from frequency, m / cm / ft / in',
        routeName: '/tools/wavelength',
        isLive: true,
        subgroup: 'Antenna & Coverage',
      ),
      // ── Ham Radio pure-math tools (2026-06-28) ──
      ToolEntry(
        id: 'antenna-length',
        title: 'Antenna Length',
        description:
            'Half-wave dipole and quarter-wave vertical lengths from frequency '
            'or wavelength, with velocity factor and the 468/234 rules of thumb',
        routeName: '/tools/antenna-length',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      ToolEntry(
        id: 'maidenhead-grid',
        title: 'Maidenhead Grid Square',
        description:
            'Encode lat/lon to a Maidenhead (QTH) locator and back, 4/6/8 char, '
            'plus great-circle distance and bearing between two grid squares',
        routeName: '/tools/maidenhead-grid',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      // ── Hear the Frequency ──
      // A real-time tone generator that turns frequency into sound (pitch =
      // frequency, octave = doubling, harmonics = integer multiples) and
      // bridges to RF with the honest limits flagged (an octave is not a dB;
      // RF harmonics are the unwanted kind). Audio synthesis via
      // flutter_soloud behind the ToneEngine seam.
      //
      // MOVED 2026-09-17 out of 'Learn / RF intuition', which it was the only
      // member of. Keith ruled the runt subgroups dissolved and was explicit
      // about what that means: "we don't want to LOSE the runts, just put them
      // under a different category." The TOOL is untouched. Its id, route,
      // title, keywords and help entry are all unchanged; only the shelf it
      // sits on changed.
      //
      // Utilities & Generators is the right shelf rather than the near one: it
      // already holds the DTMF Generator and Morse Code, which are the same
      // species of thing. A tone generator filed beside two other tone
      // generators is easier to find than one filed under a name nobody would
      // search for. That subgroup name had carried "flagged for Iris/Keith
      // confirmation" since 2026-06-28 and was never confirmed.
      ToolEntry(
        id: 'hear-frequency',
        title: 'Hear the Frequency',
        description:
            'Turn frequency into sound to build RF intuition: pitch, octaves, '
            'the 12 piano keys, harmonics, and the honest bridge to RF',
        routeName: '/tools/hear-frequency',
        isLive: true,
        subgroup: 'Utilities & Generators',
      ),
      ToolEntry(
        id: 'downtilt',
        title: 'Antenna Downtilt',
        description: 'Downtilt angle from height and target distance',
        routeName: '/tools/downtilt',
        isLive: true,
        subgroup: 'Antenna & Coverage',
      ),
      ToolEntry(
        id: 'earth-curvature',
        title: 'Earth Curvature',
        description: 'Earth bulge over a path, with K-factor',
        routeName: '/tools/earth-curvature',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'rain-fade',
        title: 'ITU Rain Fade',
        description: 'Rain attenuation per ITU-R P.838-3 and P.530',
        routeName: '/tools/rain-fade',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'downtilt-coverage',
        title: 'Downtilt Coverage',
        description: 'Coverage edges from height, tilt, and beamwidth',
        routeName: '/tools/downtilt-coverage',
        isLive: true,
        subgroup: 'Antenna & Coverage',
      ),
      // ── from the dissolved GPS Tools category ──
      ToolEntry(
        id: 'metric-conversion',
        title: 'Metric Conversion',
        description: 'm, km, mi, ft, cm, in, nmi',
        routeName: '/tools/metric-conversion',
        isLive: true,
        subgroup: 'Conversions',
      ),
      // ── from the dissolved Infrastructure category ──
      ToolEntry(
        id: 'noise-floor',
        title: 'Noise Floor',
        description: 'Thermal noise floor by channel width and NF',
        routeName: '/tools/noise-floor',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      ToolEntry(
        id: 'rf-attenuation',
        title: 'RF Attenuation',
        description: 'Path loss through building materials by band',
        routeName: '/tools/rf-attenuation',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      // ── from the dissolved GPS Tools category ──
      ToolEntry(
        id: 'lat-long',
        title: 'Lat / Long Conversion',
        description: 'Convert between DD, DDM, and DMS',
        routeName: '/tools/lat-long',
        isLive: true,
        subgroup: 'Coordinates & GPS',
      ),
      ToolEntry(
        id: 'dist-bearing',
        title: 'Distance and Bearing',
        description: 'Great-circle distance and bearing between two points',
        routeName: '/tools/dist-bearing',
        isLive: true,
        subgroup: 'Coordinates & GPS',
      ),
      ToolEntry(
        id: 'midpoint',
        title: 'Midpoint',
        description: 'Great-circle midpoint between two coordinates',
        routeName: '/tools/midpoint',
        isLive: true,
        subgroup: 'Coordinates & GPS',
      ),
      ToolEntry(
        id: 'final-point',
        title: 'Final Point',
        description: 'Destination from a start point, bearing, and distance',
        routeName: '/tools/final-point',
        isLive: true,
        subgroup: 'Coordinates & GPS',
      ),
      // Hex / ASCII converter + printable-ASCII table — NEW.
      ToolEntry(
        id: 'hex-ascii',
        title: 'Hex / ASCII',
        description: 'Dec/hex/binary converter + ASCII table',
        routeName: '/tools/hex-ascii',
        isLive: true,
        subgroup: 'Conversions',
      ),
      // Transfer Time (2026-08-02): size / speed / time, solve for any one of
      // the three. Sits beside the Unit Converter because it BORROWS that
      // tool's bit-based unit tables rather than carrying its own; the
      // converter changes units, this one divides one by the other.
      ToolEntry(
        id: 'transfer-time',
        title: 'Transfer Time',
        description: 'How long a transfer takes, or the speed it needs',
        routeName: '/tools/transfer-time',
        isLive: true,
        subgroup: 'Conversions',
      ),
      // ── Batch 4a: general-purpose unit converter (sibling of the
      // distance-only metric-conversion). Custom icon is a follow-up; the
      // catalog falls back to the category glyph until an SVG ships. ──
      ToolEntry(
        id: 'unit-converter',
        title: 'Unit Converter',
        description: 'Data rate, storage, length, power, time, and more',
        routeName: '/tools/unit-converter',
        isLive: true,
        subgroup: 'Conversions',
      ),
      // ── Batch 4b/4c: standalone field utilities. New "Utilities &
      // Generators" subgroup (registered in tool_subgroups.dart). Custom icons
      // are a follow-up; both fall back to the category glyph for now. ──
      ToolEntry(
        id: 'qr-generator',
        title: 'QR Code Generator',
        description: 'Encode text or a URL to a scannable QR code',
        routeName: '/tools/qr-generator',
        isLive: true,
        subgroup: 'Utilities & Generators',
      ),
      ToolEntry(
        id: 'dtmf-generator',
        title: 'DTMF Generator',
        description:
            'Touch-Tone keypad tones, plus Blue Box and Red Box history',
        routeName: '/tools/dtmf-generator',
        isLive: true,
        subgroup: 'Utilities & Generators',
      ),
      ToolEntry(
        id: 'morse-code',
        title: 'Morse Code',
        description: 'Encode and decode International Morse, with audio',
        routeName: '/tools/morse-code',
        isLive: true,
        subgroup: 'Utilities & Generators',
      ),
      // ── moved in from the dissolved Planning Tools category (2026-06-01) ──
      ToolEntry(
        id: 'poe-budget',
        title: 'PoE Budget',
        description:
            'Switch PoE budget, ports and port type vs device class or watts',
        routeName: '/tools/poe-budget',
        isLive: true,
        subgroup: 'Capacity & Power',
      ),
      ToolEntry(
        id: 'throughput-calc',
        title: 'Throughput Calculator',
        description: 'PHY rate and effective throughput by MCS',
        routeName: '/tools/throughput-calc',
        isLive: true,
        subgroup: 'Capacity & Power',
      ),
      ToolEntry(
        id: 'shannon-capacity',
        title: 'Shannon Capacity',
        description: 'Theoretical maximum from bandwidth and SNR',
        routeName: '/tools/shannon-capacity',
        isLive: true,
        subgroup: 'Capacity & Power',
      ),
      ToolEntry(
        id: 'ssid-airtime',
        title: 'SSID Airtime',
        description: 'What each extra SSID costs the channel',
        routeName: '/tools/ssid-airtime',
        isLive: true,
        subgroup: 'Capacity & Power',
      ),
      ToolEntry(
        id: 'capacity-planner',
        title: 'Capacity Planner',
        description: 'Why capacity planning needs a pro, not a calculator',
        routeName: '/tools/capacity-planner',
        isLive: true,
        subgroup: 'Capacity & Power',
      ),
      ToolEntry(
        id: 'ptp-link',
        title: 'PtP Link Check',
        description: 'Point-to-point link budget and fade margin',
        routeName: '/tools/ptp-link',
        isLive: true,
        subgroup: 'RF & Propagation',
      ),
      // ── Architectural Scale, the one buildable tool in the Pax AEC brief.
      // Custom icon is a placeholder pending Charta/Iris. ──
      //
      // MOVED 2026-09-17 out of 'AEC & Documentation', which it was the only
      // member of, under Keith's ruling that the runt subgroups dissolve. The
      // tool is NOT lost and nothing about it changed but its shelf.
      //
      // Conversions is the honest home: this screen converts scale to ratio
      // and measured-on-drawing to real-world, which is what every other tool
      // in Conversions does. 'AEC & Documentation' was created in 2026-07-05
      // as a pillar for plan-set literacy and the rest of that pillar never
      // arrived, because the follow-on plan-set references landed in Quick
      // Reference instead, exactly as that plan said they would.
      //
      // THE NAME 'AEC & Documentation' IS NOW RETIRED ENTIRELY, and checking
      // that was worth the two minutes. A sibling comment in
      // tool_subgroups.dart said the name was ALSO in use under
      // quick-reference, so this move looked like it left one behind. It does
      // not: the 2026-09-16 Quick Reference reorg absorbed that section, and
      // quick-reference's thirteen subgroups no longer include it. That
      // comment went stale on 09-16 and is corrected in the same commit.
      //
      // 'Ham Radio' IS genuinely shared, quick-reference and rf-calculators,
      // and is untouched. Subgroups are scoped per category, which is why the
      // 09-16 rewrite was confined to one block and this change is confined
      // to the other.
      ToolEntry(
        id: 'architectural-scale',
        title: 'Architectural Scale',
        description: 'Scale to ratio, and measured-on-drawing to real-world',
        routeName: '/tools/architectural-scale',
        isLive: true,
        subgroup: 'Conversions',
      ),
    ],
  ),

  // ──────────────────────── 4. Quick Reference ──────────────────────
  // Reference tables (PoE, channels, standards, cabling) + PDF reference cards,
  // plus the former Command & Capture tools (CLI / Wireshark sheets) and the
  // former Checklists tools (tappable + PDF checklists), all merged in here on
  // 2026-06-01. The category screen sorts alphabetically by title, so every
  // tool type interleaves automatically — no manual ordering. The moved tools
  // keep their stable ids/titles/routes/asset paths; only their home category
  // changed.
  ToolCategory(
    id: 'quick-reference',
    title: 'Quick Reference',
    summary: 'Tables, cards, CLI/Wireshark sheets, and checklists',
    icon: Icons.menu_book_outlined,
    exampleToolTitles: <String>[
      'Wi-Fi Channels',
      '802.11 Standards',
      'MCS Index',
    ],
    tools: <ToolEntry>[
      // ── Ham Radio band references (2026-06-28) ──
      // The band-dependent amateur-radio references that pair with the pure-math
      // Ham Radio tools in Calculators & Tools. Values are FCC Part 97-corrected
      // (build-spec.md): 1500 W PEP on 80/40/15/10 m, current 60 m, 630/2200 m
      // in, 9 cm out, no baud column. Custom Tier-2 icons flagged for Charta.
      ToolEntry(
        id: 'ham-band-plan',
        title: 'US Amateur Band Plan',
        description:
            'HF to SHF amateur bands by license class: frequency range, '
            'Technician / General / Extra privileges, power, and mode segments',
        routeName: '/tools/ham-band-plan',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      ToolEntry(
        id: 'ham-band-wavelengths',
        title: 'Band Names & Wavelengths',
        description:
            'The two-worlds translation: amateur band names (160 m, 2 m, '
            '13 cm) to their frequency ranges, with the lambda = 300/f rule',
        routeName: '/tools/ham-band-wavelengths',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      ToolEntry(
        id: 'band-designations',
        title: 'Spectrum Band Designations',
        description:
            'ITU HF / VHF / UHF / SHF boundaries and propagation, plus the '
            'aviation airband and military UHF neighbors',
        routeName: '/tools/band-designations',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      ToolEntry(
        id: 'part15-part97',
        title: 'Part 15 vs Part 97',
        description:
            'Where amateur 13 cm / 5 cm overlap 2.4 / 5 GHz Wi-Fi, and how the '
            'unlicensed and amateur rules differ (AREDN)',
        routeName: '/tools/part15-part97',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      // Two Ham Radio PDF reference cards (2026-06-28) — Keith's corrected
      // amateur-radio references, bundled as PDFs under assets/reference-cards/
      // and rendered in the shared offline PdfReferenceScreen (pdfx → Apple
      // PDFKit) exactly like the laminated Wi-Fi cards. Placed in the Ham Radio
      // subgroup alongside the in-app band references so all the amateur
      // material is grouped and findable. Custom Tier-2 tile icons flagged for
      // Charta.
      ToolEntry(
        id: 'general-license-frequency-chart',
        title: 'General License Frequency Chart',
        description:
            'US amateur HF/VHF/UHF privileges for the General class: '
            'frequency segments, power limits, and the corrected 60 m channels',
        routeName: '/tools/general-license-frequency-chart',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      ToolEntry(
        id: 'ham-radio-general-exam-study-notes',
        title: 'Ham Radio General Exam Study Notes',
        description:
            'Condensed study notes for the amateur-radio General exam: '
            'rules, operating practice, and the RF concepts a Wi-Fi pro knows',
        routeName: '/tools/ham-radio-general-exam-study-notes',
        isLive: true,
        subgroup: 'Ham Radio',
      ),
      // Field & Trade Reference plate 14 (2026-08-21). The other thirteen
      // plates hang off their native reference screen's FieldPlateAction; this
      // one has no native screen, so it is its own PDF-card entry. It is also
      // the only plate already at the Letter print standard (8.5x11 portrait).
      ToolEntry(
        id: 'throughput-testing-where',
        title: 'Throughput Testing: Where You Test',
        description:
            'Where you put the test server decides what the number means: '
            'the Wi-Fi link, the local network, or the WAN',
        routeName: '/tools/throughput-testing-where',
        isLive: true,
        subgroup: 'Clients & Field Wi-Fi',
      ),
      // Field Plate 15 — the Book 3 master graphic. Ruled into 1.10.0 by Keith
      // on 2026-09-06. The description states what the drawing ARGUES rather
      // than what it depicts, because the whole point of the graphic is that
      // Wi-Fi is one hop of several and the blame usually lands on the wrong
      // one.
      ToolEntry(
        id: 'how-devices-access-the-internet',
        title: 'How Your Devices Access the Internet',
        description:
            'Every hop between a device and the Internet, drawn to scale: '
            'Wi-Fi is only the first one',
        routeName: '/tools/how-devices-access-the-internet',
        isLive: true,
        subgroup: 'Clients & Field Wi-Fi',
      ),
      // ── Field & Trade Reference set (pilot, 2026-07-05) ──
      // Enclosure Ratings is the pilot REFERENCE-screen entry of the Field
      // Reference build order: the IP (IEC 60529) and NEMA (NEMA 250) ingress
      // codes a WLAN pro reads on every outdoor / industrial spec sheet, with
      // Vera's IP/NEMA decoder plate embedded. Proposed subgroup "Codes &
      // Safety" (registered in tool_subgroups.dart) — the codes/safety cluster
      // the remaining Field Reference entries join. SUBGROUP NAME flagged for
      // Keith (Codes & Safety vs. a single "Field Reference" umbrella). Custom
      // icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'enclosure-ratings',
        title: 'Enclosure Ratings',
        description:
            'Decode IP and NEMA ingress ratings, and bridge NEMA to IP',
        routeName: '/tools/enclosure-ratings',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Field Reference #3 — read-only recognize-and-defer reference for
      // classified (hazardous) areas: NEC Class/Division and the IEC Zone
      // system. Same "Codes & Safety" subgroup (subgroup name still flagged for
      // Keith). Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'hazardous-locations',
        title: 'Hazardous Locations',
        description: 'Class, Division, and Zone classified-area basics',
        routeName: '/tools/hazardous-locations',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Field Reference #4 — the NEC articles that bite a WLAN install
      // (hoistways, plenum, cable ladder, PoE bundle heat, grounding, firestop,
      // abandoned cable). Recognize-and-defer. Same "Codes & Safety" subgroup.
      // Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'nec-gotchas',
        title: 'NEC Gotchas',
        description: 'Code articles that bite a WLAN install, then defer',
        routeName: '/tools/nec-gotchas',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Field Reference #5 — read-only PPE + ESD awareness reference: the gear a
      // GC expects to badge you on, plus the recognize-and-STOP hazards
      // (asbestos/lead, arc-flash/LOTO, confined space, seismic) rendered
      // named-and-stopped. Same "Codes & Safety" subgroup. Custom icon is a
      // placeholder pending Charta/Iris.
      ToolEntry(
        id: 'safety-basics',
        title: 'Safety Basics',
        description: 'PPE ratings, ESD, and the recognize-and-STOP hazards',
        routeName: '/tools/safety-basics',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Field Reference #6 — read-only plan-set literacy: sheet-number anatomy,
      // discipline designators, the RCP as the AP sheet, and drawing scales.
      // RE-HOMED 2026-07-05 (Keith's confirmed topical-subgroup taxonomy): moved
      // from "Codes & Safety" to the new "AEC & Documentation" Quick Reference
      // subgroup (registered in tool_subgroups.dart), which now gathers the
      // built-environment / plan-set references. This Quick Reference subgroup
      // is SEPARATE from the same-named Calculators subgroup that holds the
      // Architectural Scale calc. Custom icon is a placeholder pending
      // Charta/Iris.
      ToolEntry(
        id: 'plan-set-literacy',
        title: 'Plan-Set Literacy',
        description: 'Read a drawing set, and find the RCP for AP placement',
        routeName: '/tools/plan-set-literacy',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      // Field Reference #7 — read-only "Know Before You Go" site-access
      // checklist: the credential, screening, orientation, or escort that gates
      // eight site types before you can reach the work. Same "Codes & Safety"
      // subgroup. Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'site-access',
        title: 'Site Access',
        description: 'Know before you go: the credential that gates the site',
        routeName: '/tools/site-access',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Field Reference #8 — read-only "what the building files actually are":
      // the CAD/BIM format decode table (DWG, IFC, RVT, ...), Level of
      // Development, and how a building file flows into a Wi-Fi design tool.
      // Text-reference (no decoder plate). RE-HOMED 2026-07-05 to the new "AEC &
      // Documentation" Quick Reference subgroup (Keith's topical taxonomy).
      // Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'cad-bim-formats',
        title: 'CAD & BIM Formats',
        description: 'Decode DWG, IFC, RVT, and how they reach a design tool',
        routeName: '/tools/cad-bim-formats',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      // Field Reference #9 — read-only TIA/BICSI structured-cabling reference:
      // the TIA-568 family, the 90+10 m channel rule, the cable-category ladder
      // (Cat 5e-8), and how the cabling design ties AP locations to IDF
      // locations. Text-reference (no decoder plate). RE-HOMED 2026-07-05 to the
      // new "AEC & Documentation" Quick Reference subgroup (Keith's topical
      // taxonomy). Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'structured-cabling',
        title: 'Structured Cabling',
        description: 'TIA standards, the 90 m channel, and cable categories',
        routeName: '/tools/structured-cabling',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      // Field Reference #10 — read-only AEC process + glossary: the AIA design
      // phases (and when Wi-Fi should engage), and the AEC shorthand (RFI,
      // submittal, AHJ, OAC, ...) that trips WLAN pros up. Text-reference,
      // glossary-heavy (no decoder plate). RE-HOMED 2026-07-05 to the new "AEC &
      // Documentation" Quick Reference subgroup (Keith's topical taxonomy).
      // Custom icon is a placeholder pending Charta/Iris.
      ToolEntry(
        id: 'aec-process-glossary',
        title: 'AEC Process & Glossary',
        description: 'Design phases and the AEC shorthand the trades use',
        routeName: '/tools/aec-process-glossary',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      // ── Field & Trade Reference set, second wave (2026-07-05) ──
      // Eight read-only references cloning the pilot pattern, split into three
      // new Quick Reference subgroups (registered in tool_subgroups.dart). All
      // static content, offline, all platforms incl. web. Custom icons are
      // placeholders pending Charta/Iris.
      //
      // Compliance & Governance: reading a cloud tool's trust badges before you
      // upload client data, and the frameworks that reach the WLAN itself.
      ToolEntry(
        id: 'cloud-tool-trust',
        title: 'Cloud Tool Trust',
        description: 'Read a cloud tool\'s security badges before you upload',
        routeName: '/tools/cloud-tool-trust',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      ToolEntry(
        id: 'network-in-scope',
        title: 'Network in Scope',
        description: 'When PCI, HIPAA, SOX, or GDPR reaches the WLAN',
        routeName: '/tools/network-in-scope',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Wireless Landscape: the non-Wi-Fi radios a WLAN pro coexists with.
      ToolEntry(
        id: 'adjacent-radio-systems',
        title: 'Adjacent Radio Systems',
        description: 'The non-Wi-Fi radios, and what shares 2.4 GHz',
        routeName: '/tools/adjacent-radio-systems',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      // Codes & Safety: portable credentials and the credential lead-time
      // landmine (pairs with Site Access, which stays in Codes & Safety).
      ToolEntry(
        id: 'credentials-licenses',
        title: 'Credentials & Licenses',
        description: 'Portable IDs, FCC licenses, and their lead times',
        routeName: '/tools/credentials-licenses',
        isLive: true,
        subgroup: 'Codes, Safety & Compliance',
      ),
      // Verticals: what each industry tends to trigger. by-vertical-index and
      // data-centers-wifi are text-reference (no decoder plate).
      ToolEntry(
        id: 'by-vertical-index',
        title: 'Verticals Index',
        description: 'Pick the industry, see what it triggers, read the entry',
        routeName: '/tools/by-vertical-index',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      ToolEntry(
        id: 'healthcare-vertical',
        title: 'Healthcare Wi-Fi',
        description: 'WMTS, EMC, roaming grades, and the four authorities',
        routeName: '/tools/healthcare-vertical',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      ToolEntry(
        id: 'data-centers-wifi',
        title: 'Data Centers & Wi-Fi',
        description: 'Why the room fights RF, and Rated vs Tier',
        routeName: '/tools/data-centers-wifi',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      ToolEntry(
        id: 'facility-spaces',
        title: 'Telecom Spaces',
        description: 'Decode MDF, IDF, TR, and the data closet',
        routeName: '/tools/facility-spaces',
        isLive: true,
        subgroup: 'Buildings & Verticals',
      ),
      // Vendor & Hardware (2026-07-05): the two INTERACTIVE drill-down
      // references (selection state, not static screens). LED Decoder =
      // vendor -> line -> LED state table; Vendor Model Decode = vendor ->
      // model-number scheme + worked example. Local const data, offline, all
      // platforms incl. web. Custom icons are placeholders pending Charta/Iris.
      // Subgroup name "Vendor & Hardware" flagged for Keith's confirmation.
      ToolEntry(
        id: 'led-decoder',
        title: 'LED Decoder',
        description: 'Pick a vendor, read that AP\'s status-LED meanings',
        routeName: '/tools/led-decoder',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      ToolEntry(
        id: 'vendor-model-decode',
        title: 'Vendor Model Decode',
        description: 'How to read an AP model number, per vendor',
        routeName: '/tools/vendor-model-decode',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // SD & microSD Cards (2026-07-25): the "decode the markings" reference for
      // every mark on a card face. The load-bearing insight is that the class
      // marks all set a sustained sequential write floor, and A1/A2 set that
      // same floor (10 MB/s) AND add random 4 KB IOPS on top, plus the
      // A2-needs-Command-Queuing caveat that
      // explains why Pi benchmarks keep failing to show A2 beating A1. Data
      // source-pinned to the SD Physical Layer Simplified Spec v6.00 (Pax,
      // Deliverables/2026-07-25-battery-sd-reference/FINDINGS.md).
      ToolEntry(
        id: 'sd-cards',
        title: 'SD & microSD Cards',
        description:
            'Read every mark on the card face: capacity, bus, speed class, '
            'and A1 / A2',
        routeName: '/tools/sd-cards',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // ── from the dissolved Infrastructure category ──
      ToolEntry(
        id: 'poe-reference',
        title: 'PoE Reference',
        description: 'PoE class, wattage, and budget',
        routeName: '/tools/poe-reference',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      // Tier-1 references (integration batch, 2026-06-12). RF Bands = a frequency
      // map of where common wireless technologies live (the neighbors of the
      // bands a Wi-Fi pro designs in). Wi-Fi HaLow = the 802.11ah sub-GHz Wi-Fi
      // reference (region-locked bands, 1-16 MHz channels, 86.7 Mbps single-
      // stream max, 8191 devices/AP). Both carry an embedded dark-baked plate.
      ToolEntry(
        id: 'rf-bands',
        title: 'RF Bands',
        description:
            'Where common wireless tech lives in the spectrum: RFID, GPS, '
            'cellular, Bluetooth, Zigbee, and Wi-Fi',
        routeName: '/tools/rf-bands',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      ToolEntry(
        id: 'wifi-halow',
        title: 'Wi-Fi HaLow',
        description:
            'IEEE 802.11ah sub-GHz Wi-Fi for IoT: long range, low power, '
            'thousands of devices per AP',
        routeName: '/tools/wifi-halow',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      // Wi-Fi Channels (the plainer channels reference table) was REMOVED
      // 2026-06-06 (BF6-13): it duplicated the visual "Channel Map". Channel Map
      // is the survivor; the one band Channel Map lacked (sub-1 GHz Wi-Fi HaLow)
      // was folded into Channel Map as its own HaLow reference section.
      ToolEntry(
        id: 'non-wifi-channels',
        title: 'Non-Wi-Fi Wireless Channels',
        description: 'LoRaWAN, 802.15.4, Bluetooth, BLE, Zigbee channel plans',
        routeName: '/tools/non-wifi-channels',
        subgroup: 'Radio & Spectrum',
        isLive: true,
      ),
      ToolEntry(
        id: '80211-standards',
        title: '802.11 Standards',
        description: 'Generations, bands, rates, widths, Wi-Fi 4 to 7',
        routeName: '/tools/standards',
        isLive: true,
        subgroup: 'Wi-Fi Standards & Terminology',
      ),
      // How Strong Is Wi-Fi, Really? — v1.1 read-along reference. Puts Wi-Fi RF
      // exposure in perspective against everyday sunlight (one hour of sun ≈ 2.3
      // years inside a ring of ten APs at 4 m), with the FCC/ICNIRP safety-limit
      // context and an honest non-ionizing-mechanism note. No inputs, no runtime
      // math — every figure is a verified, stated number (Pax brief). Bespoke
      // concept graphic ships; bespoke <id>.svg icon is a follow-up.
      ToolEntry(
        id: 'wifi-exposure-perspective',
        title: 'How Strong Is Wi-Fi, Really?',
        description: 'Wi-Fi vs sunlight: RF exposure in perspective',
        routeName: '/tools/wifi-exposure-perspective',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      ToolEntry(
        id: 'mcs-index',
        title: 'MCS Index',
        description: 'Modulation and data rates by MCS, width, streams',
        routeName: '/tools/mcs-index',
        isLive: true,
        subgroup: 'Wi-Fi Standards & Terminology',
      ),
      // Visual companion to the MCS Index table: what a constellation IS and why
      // higher-order QAM needs a cleaner link. Eight dark-baked raster cards
      // (six constellations + EVM explainer + summary). SNR/EVM figures are
      // representative order-of-magnitude demands, not exact MCS thresholds.
      ToolEntry(
        id: 'modulation',
        title: 'Modulation',
        description: 'Constellations, bits per symbol, and EVM / SNR demand',
        routeName: '/tools/modulation',
        isLive: true,
        subgroup: 'Wi-Fi Standards & Terminology',
      ),
      ToolEntry(
        id: 'signal-thresholds',
        title: 'Signal Thresholds',
        description: 'RSSI and SNR targets by application',
        routeName: '/tools/signal-thresholds',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      // ── from the dissolved Wi-Fi Design category ──
      ToolEntry(
        id: 'wpa-security',
        title: 'WPA Security',
        description: 'WPA2 / WPA3 reference matrix',
        routeName: '/tools/wpa-security',
        isLive: true,
        subgroup: 'Security & Auth',
      ),
      // Diffie-Hellman (by colors) — Tier-1 reference (Pass 2b, 2026-06-12). The
      // paint-mixing key-exchange analogy with the real math, tied to WPA3 SAE.
      ToolEntry(
        id: 'diffie-hellman',
        title: 'Diffie-Hellman',
        description:
            'Key exchange by colors: the paint analogy, the math, WPA3 SAE',
        routeName: '/tools/diffie-hellman',
        isLive: true,
        subgroup: 'Security & Auth',
      ),
      ToolEntry(
        id: 'roaming',
        title: 'Roaming Parameters',
        description: '802.11r/k/v and RSSI/SNR roaming thresholds',
        routeName: '/tools/roaming',
        isLive: true,
        subgroup: 'Clients & Field Wi-Fi',
      ),
      // ── Apple Wi-Fi references (2026-06-12, Tier-1) ──
      ToolEntry(
        id: 'apple-wifi-tips',
        title: 'Apple Wi-Fi Support Tips',
        description:
            "Apple's recommended router settings, Wireless Diagnostics, and "
            'iOS troubleshooting steps',
        routeName: '/tools/apple-wifi-tips',
        isLive: true,
        subgroup: 'Clients & Field Wi-Fi',
      ),
      ToolEntry(
        id: 'macos-menubar-wifi',
        title: 'macOS Menu-Bar Wi-Fi',
        description:
            'RF data from a stock Mac: Option-click menu, wdutil, and what '
            'each field means',
        routeName: '/tools/macos-menubar-wifi',
        isLive: true,
        subgroup: 'Clients & Field Wi-Fi',
      ),
      ToolEntry(
        id: 'port-reference',
        title: 'Well-Known Ports',
        description:
            'Search common TCP/UDP ports by number or service name. Offline',
        routeName: '/tools/port-reference',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'plmn-id-reference',
        title: 'PLMN ID Reference',
        description: 'US mobile carrier codes: MCC, MNC, PLMN ID. Offline',
        routeName: '/tools/plmn-id-reference',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'reason-codes',
        title: '802.11 Reason Codes',
        description: '802.11 deauth / disassoc reason and status codes',
        routeName: '/tools/reason-codes',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      ToolEntry(
        id: 'frame-exchange',
        title: 'Association Sequence',
        description: 'The 802.11 association sequence, step by step',
        routeName: '/tools/frame-exchange',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      // Byte-level Layer 3-4 companion to the 802.11 references: IPv4/IPv6/TCP/
      // UDP/ICMP header anatomy, TCP flags + states, and ICMP/ICMPv6 code tables.
      // Data source-pinned to the RFCs (Pax, 2026-07-18).
      ToolEntry(
        id: 'packet-decode',
        title: 'Packet Decode',
        description:
            'IPv4 / IPv6 / TCP / UDP / ICMP header fields, TCP flags and '
            'states, and ICMP codes',
        routeName: '/tools/packet-decode',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'http-status-codes',
        title: 'HTTP Status Codes',
        description: 'HTTP response status codes by class: 1xx to 5xx, offline',
        routeName: '/tools/http-status-codes',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      // Speed Test Services — a curated, offline reference of the popular
      // internet speed tests (Ookla, Fast.com, Cloudflare, nPerf, LibreSpeed,
      // Speedof.me, Orb, OpenSpeedTest, and others), what each one measures, and
      // how they differ. Read-only; vendor wordmarks render on a neutral chip so
      // they read in both color modes. Quick Reference / Protocols, same home
      // category as wifi-tools-comparison.
      ToolEntry(
        id: 'speedtest-services',
        title: 'Speed Test Services',
        description:
            'How the popular internet speed tests differ, and what each one '
            'measures.',
        routeName: '/tools/speedtest-services',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'db-reference',
        title: 'dB Reference',
        description: 'dB to ratio and dBm anchor values',
        routeName: '/tools/db-reference',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      ToolEntry(
        id: 'channel-map',
        title: 'Channel Map',
        description: '5 and 6 GHz channel bonding map by width',
        routeName: '/tools/channel-map',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      ToolEntry(
        id: 'spectrum',
        title: 'Spectrum Reference',
        description: 'Band allocations, sub-bands, and co-existence',
        routeName: '/tools/spectrum',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      // Antenna Fundamentals MOVED 2026-06-06 (BF6-3) from Quick Reference into
      // the Educational Resources category (it is a read-along teaching screen,
      // not a quick-lookup table). Its ToolEntry now lives in that category's
      // `tools` list; the route, id, asset, and help entry are unchanged.
      // ── from the dissolved Cabling & Connectors category ──
      // The former `ethernet-pinout` and `cable-connector` tiles were merged
      // into `ethernet-cable` 2026-06-12 (Keith: "all three into one"). The
      // survivor below is retitled "Ethernet Cable & Connector" and now carries
      // both the Cat capability chart and the T568A/B RJ-45 pinout.
      ToolEntry(
        id: 'coax-cable',
        title: 'Coax Cable',
        description: 'Coax types: impedance, velocity factor, max frequency',
        routeName: '/tools/coax-cable',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // Ethernet Cable & Connector — consolidated 2026-06-12 from the former
      // ethernet-cable + ethernet-pinout + cable-connector tiles (Keith: "all
      // three into one"). Two sections: the Cat5e–Cat8 capability chart (speed,
      // bandwidth, distance, PoE, the Cat 7 ISO/IEC-Class-F caveat, the PoE++
      // heat note) and the T568A/B RJ-45 pinout. Twisted-pair side only; coax
      // has its own coax-cable tool. Keeps id `ethernet-cable` + its route/icon.
      ToolEntry(
        id: 'ethernet-cable',
        title: 'Ethernet Cable & Connector',
        description:
            'Cat5e to Cat8 capability (speed, bandwidth, distance, PoE) plus '
            'the T568A / T568B RJ-45 pinout',
        routeName: '/tools/ethernet-cable',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      ToolEntry(
        id: 'fiber-optic',
        title: 'Fiber Optic',
        description:
            'OM1 to OM5, OS1/OS2, connectors (LC/SC/MPO), polish (PC/UPC/APC)',
        routeName: '/tools/fiber-optic',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      ToolEntry(
        id: 'cable-bend-radius',
        title: 'Bend Radius & Pull Tension',
        description: 'Min bend radius and max pull tension, copper and fiber',
        routeName: '/tools/cable-bend-radius',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      ToolEntry(
        id: 'rack-units',
        title: 'Rack Units',
        description: 'U sizes, EIA-310 holes, the 19-inch reality, rack screws',
        routeName: '/tools/rack-units',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      ToolEntry(
        id: 'screw-drives',
        title: 'Screw Drives',
        description: 'Common + security driver bits on APs, enclosures, racks',
        routeName: '/tools/screw-drives',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // Optical Transceivers — searchable, offline reference of 35 optical
      // Ethernet variants (1G–400G) grouped by speed tier (lead tiers
      // 10G/25G/100G first), plus the SFP→OSFP form-factor ladder. IEEE vs
      // vendor (ZR/ZX/EX) variants are distinguished and vendor reach is hedged
      // (loss-budget dependent), never stated as an IEEE guarantee. No bespoke
      // <id>.svg yet — bespoke icon is a follow-up; ToolRow shows the fallback.
      ToolEntry(
        id: 'optical-transceivers',
        title: 'Optical Transceivers',
        description:
            'SFP to OSFP optics by speed tier: reach, fiber, wavelength. Offline',
        routeName: '/tools/optical-transceivers',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // RF Connectors + Antenna Connectors MERGED 2026-06-06 (BF6-18) into the
      // single "Antenna Connectors" tool below (Keith: "we only need one"). The
      // former `rf-connectors` coaxial-only card's unique connector rows were
      // folded into the antenna-connectors dataset; its route/help/keywords were
      // removed.
      // Antenna Connectors — searchable, grouped connector reference for Wi-Fi
      // antenna + RF systems (full name, RP variant, coupling, impedance,
      // frequency, mating, notes) + vendor trends, size order, and the connectors
      // a Wi-Fi engineer meets. Offline bundled JSON. Now the single connector
      // reference after the RF Connectors merge.
      ToolEntry(
        id: 'antenna-connectors',
        title: 'Antenna Connectors',
        description:
            'N, SMA, RP-SMA, TNC, RP-TNC, DART, U.FL: use, frequency, '
            'impedance, coupling, mating',
        routeName: '/tools/antenna-connectors',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // RJ Connectors — registered-jack form factors (RJ11/14/25/45/48 etc.):
      // positions, conductors, typical use. Cross-links to the Ethernet Cable &
      // Connector tool's RJ-45 pinout for T568A/B wiring rather than
      // duplicating it. Batch 5.
      ToolEntry(
        id: 'rj-connectors',
        title: 'RJ Connectors',
        description: 'RJ11, RJ45 (8P8C), RJ48: positions, conductors, use',
        routeName: '/tools/rj-connectors',
        isLive: true,
        subgroup: 'Cabling, Connectors & Hardware',
      ),
      // OSI Model — NEW (Quick Reference, last per the LOCKED map order).
      ToolEntry(
        id: 'osi-model',
        title: 'OSI Model',
        description: '7 layers, PDUs, and hardware',
        routeName: '/tools/osi-model',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      // Top-Level Domains — curated DNS TLD reference grouped by registry type
      // (gTLD / ccTLD / sponsored / infrastructure / newer gTLDs). Batch 5.
      ToolEntry(
        id: 'top-level-domains',
        title: 'Top-Level Domains',
        description: 'gTLD, ccTLD, sponsored and infrastructure domains',
        routeName: '/tools/top-level-domains',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'ascii-reference',
        title: 'ASCII / Hex / Binary',
        description: 'ASCII table with hex, octal, binary, and control codes',
        routeName: '/tools/ascii-reference',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      ToolEntry(
        id: 'emoji-reference',
        title: 'Top 30 Emoji',
        description: 'The 30 most-used emoji, names, and common meaning',
        routeName: '/tools/emoji-reference',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      // Wireless Glossary (renamed from Wi-Fi Glossary 2026-09-28, Keith) —
      // searchable, grouped plain-language definitions (offline bundled JSON).
      // The id and route stay `wifi-glossary`: the Spectrum Analysis cross-
      // link, the help entry, the icon file and the tests all key on them.
      // Carries its bespoke Tier-2 SVG icon (assets/tool-icons/
      // wifi-glossary.svg), resolved by the <id>.svg convention in ToolAssets.
      ToolEntry(
        id: 'wifi-glossary',
        title: 'Wireless Glossary',
        description: 'Plain-language definitions of 123 wireless terms',
        routeName: '/tools/wifi-glossary',
        subgroup: 'Wi-Fi Standards & Terminology',
        isLive: true,
      ),
      // Wi-Fi Authentication Glossary — sibling of the Wireless Glossary,
      // searchable/grouped/offline, reusing WifiGlossaryScreen + GlossaryService
      // pointed at assets/data/wifi_auth_glossary.json. No bespoke <id>.svg yet,
      // so ToolRow shows the lime-bolt fallback (bespoke icon = follow-up).
      ToolEntry(
        id: 'wifi-auth-glossary',
        title: 'Wi-Fi Authentication Glossary',
        description:
            'Plain-language definitions of 58 Wi-Fi authentication terms',
        routeName: '/tools/wifi-auth-glossary',
        subgroup: 'Security & Auth',
        isLive: true,
      ),
      // Wi-Fi Tools Comparison — v1.1 beta. A vendor-neutral capability-and-cost
      // reference of professional Wi-Fi survey/design/spectrum/troubleshooting
      // toolkits, grouped by activity (offline bundled JSON). TCO + up-front
      // figures are MODELED ESTIMATES shown with a date-stamp + modeled-estimate
      // + beta-review disclaimer. No vendor logos/photos (permission pending).
      // Not a ranking; alphabetical by vendor. Tamosoft excluded (Keith
      // 2026-06-05). No bespoke <id>.svg yet, so ToolRow shows the lime-bolt
      // fallback (bespoke icon = follow-up).
      ToolEntry(
        id: 'wifi-tools-comparison',
        title: 'Wi-Fi Tools Comparison',
        description:
            'Survey, design, spectrum and troubleshooting toolkits compared by capability and cost. Offline',
        routeName: '/tools/wifi-tools-comparison',
        subgroup: 'Clients & Field Wi-Fi',
        isLive: true,
      ),
      // NOTE: the 10 laminated PDF reference cards (6 reference cards + 4
      // checklist cards) MOVED to the Educational Resources category on
      // 2026-06-04 (Keith). They render at the top of EducationalResourcesScreen
      // as a "Reference Cards" section. The two INTERACTIVE checklists
      // (checklist-ap-install, checklist-client-test) stayed here in the
      // "Checklists" section and did NOT move. `mcs-index-card` (a card) is
      // deliberately distinct from the existing `mcs-index` table id, which
      // stays in Quick Reference.
      // ── Reference batch (2026-06-08): 14 new reference screens across three
      // NEW Quick Reference sub-categories (Addressing & Subnetting, Models &
      // Standards, Time & Formats) plus additions to Protocols, Wi-Fi & RF, and
      // Encoding. All read-only, offline, pure-Dart const datasets. ──
      // Addressing & Subnetting.
      ToolEntry(
        id: 'ip-address-reference',
        title: 'IP Address Reference',
        description:
            'IANA/IETF special-use IPv4 and IPv6 address blocks, plus IPv6 '
            'notation rules',
        routeName: '/tools/ip-address-reference',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'cidr-table',
        title: 'Subnetting / CIDR Table',
        description:
            '/0 to /32: prefix, subnet mask, total addresses, usable hosts, '
            'wildcard mask',
        routeName: '/tools/cidr-table',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'naming-conventions',
        title: 'Naming & Addressing Conventions',
        description:
            'Hostname/DNS-label rules, MAC EUI-48/EUI-64, the U/L and I/G bits, '
            'and OUI/CID',
        routeName: '/tools/naming-conventions',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      // Protocols additions.
      ToolEntry(
        id: 'dns-record-types',
        title: 'DNS Record Types',
        description:
            'A, AAAA, CNAME, MX, TXT, SRV, and more: purpose and format',
        routeName: '/tools/dns-record-types',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'dhcp-options',
        title: 'DHCP Options',
        description: 'Common DHCPv4 option codes, names, and typical use',
        routeName: '/tools/dhcp-options',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'http-methods',
        title: 'HTTP Methods & Headers',
        description:
            'HTTP request methods plus common request/response headers',
        routeName: '/tools/http-methods',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      ToolEntry(
        id: 'dscp-qos',
        title: 'DSCP / QoS Markings',
        description:
            'DSCP code points, names, decimal/binary values, and the WMM '
            'access-category mapping',
        routeName: '/tools/dscp-qos',
        isLive: true,
        subgroup: 'Networking & Protocols',
      ),
      // Models & Standards.
      ToolEntry(
        id: 'eap-types',
        title: '802.1X / EAP Types',
        description:
            'EAP methods for 802.1X: credentials, tunneling, and where each '
            'fits',
        routeName: '/tools/eap-types',
        isLive: true,
        subgroup: 'Security & Auth',
      ),
      ToolEntry(
        id: 'wifi-feature-matrix',
        title: '802.11 Feature Matrix',
        description:
            '802.11 amendments by band, modulation, channel width, and key '
            'features',
        routeName: '/tools/wifi-feature-matrix',
        isLive: true,
        subgroup: 'Wi-Fi Standards & Terminology',
      ),
      // Wi-Fi & RF addition.
      ToolEntry(
        id: 'regulatory-domains',
        title: 'Regulatory Domains',
        description:
            'Per-region Wi-Fi band availability, power limits, and DFS rules',
        routeName: '/tools/regulatory-domains',
        isLive: true,
        subgroup: 'Radio & Spectrum',
      ),
      ToolEntry(
        id: 'wifi-standards-bodies',
        title: 'Wi-Fi Standards Bodies',
        description:
            'Who defines, certifies, and coordinates Wi-Fi: IEEE, Wi-Fi Alliance, ITU-R, and more',
        routeName: '/tools/wifi-standards-bodies',
        isLive: true,
        subgroup: 'Wi-Fi Standards & Terminology',
      ),
      // Time & Formats.
      ToolEntry(
        id: 'datetime-standards',
        title: 'Date / Time Standards',
        description:
            'ISO 8601, RFC 3339, Unix time, time zones, and common format '
            'tokens',
        routeName: '/tools/datetime-standards',
        isLive: true,
        subgroup: 'Travel & International',
      ),
      ToolEntry(
        id: 'data-units',
        title: 'Data Units',
        description:
            'Bit/byte units, SI vs binary (kB vs KiB) prefixes, and the data-'
            'rate ladder',
        routeName: '/tools/data-units',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      // Time Zones — Tier-1 reference (Pass 2b, 2026-06-12). A world UTC-offset
      // map plus the offset rail and US time-zone table, for coordinating work
      // across sites and calls.
      ToolEntry(
        id: 'time-zone-maps',
        title: 'Time Zones',
        description: 'World UTC offsets, anchor cities, and US time zones',
        routeName: '/tools/time-zone-maps',
        isLive: true,
        subgroup: 'Travel & International',
      ),
      // Encoding additions.
      ToolEntry(
        id: 'hash-lengths',
        title: 'Hash Lengths',
        description:
            'Common hash and digest algorithms by output length and typical '
            'use',
        routeName: '/tools/hash-lengths',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      ToolEntry(
        id: 'regex-cheatsheet',
        title: 'Regex Cheatsheet',
        description:
            'Regular-expression syntax: anchors, classes, quantifiers, groups, '
            'and lookarounds',
        routeName: '/tools/regex-cheatsheet',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      ToolEntry(
        id: 'markdown-cheatsheet',
        title: 'Markdown Cheatsheet',
        description:
            'CommonMark + GitHub Flavored Markdown: what you type and what it renders as',
        routeName: '/tools/markdown-cheatsheet',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      // Keyboard Shortcuts — Tier-1 reference (Pass 2b, 2026-06-12). macOS /
      // Windows system + terminal shortcuts, the Mac Option-key symbol layer, and
      // the Greek letters of RF math.
      ToolEntry(
        id: 'keyboard-shortcuts',
        title: 'Keyboard Shortcuts',
        description:
            'macOS / Windows system and terminal keys, Mac symbols, Greek letters',
        routeName: '/tools/keyboard-shortcuts',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      // Phonetic Alphabet — Tier-1 reference (Pass 2b, 2026-06-12). NATO/ICAO
      // spelling words, Morse, semaphore, and maritime signal flags.
      ToolEntry(
        id: 'phonetic-alphabet',
        title: 'Phonetic Alphabet',
        description:
            'NATO spelling words, Morse, semaphore, and maritime flags',
        routeName: '/tools/phonetic-alphabet',
        isLive: true,
        subgroup: 'Encoding & Formats',
      ),
      // ── moved in from the dissolved Command & Capture category
      // (2026-06-01): CLI / monitor-mode / Wireshark reference sheets ──
      ToolEntry(
        id: 'cli-commands',
        title: 'Network CLI Commands',
        description: 'Windows + macOS/Linux troubleshooting',
        routeName: '/tools/cli-commands',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      ToolEntry(
        id: 'linux-wlan-commands',
        title: 'Linux / WLAN Commands',
        description: 'Linux CLI + monitor-mode for WLAN',
        routeName: '/tools/linux-wlan-commands',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      ToolEntry(
        id: 'lldp-cdp-reference',
        title: 'Find the Switch and Port (LLDP/CDP)',
        description: 'Read LLDP/CDP to find a device\'s switch port',
        routeName: '/tools/lldp-cdp-reference',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      ToolEntry(
        id: 'wireshark-80211-filters',
        title: 'Wireshark 802.11 Filters',
        description: 'Display + capture filters for 802.11',
        routeName: '/tools/wireshark-80211-filters',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      // NET-NEW (2026-09-15, Keith: "We do VoIP packet analysis quite a bit in
      // Wi-Fi so those would be useful to add as their own card."). Sits beside
      // the 802.11 filter sheet rather than inside it: the 802.11 card carries
      // zero VoIP filters, and this one is built around the three questions
      // that are about the AIR (did the QoS marking survive, did the call break
      // at a roam, is power save eating it) rather than a generic VoIP filter
      // list. Cross-links to dscp-qos, which explains the marking it checks.
      ToolEntry(
        id: 'voip-wifi-filters',
        title: 'VoIP over Wi-Fi Filters',
        description: 'Packet-analysis filters for voice on Wi-Fi',
        routeName: '/tools/voip-wifi-filters',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      // ── moved in from the dissolved Checklists category (2026-06-01):
      // tappable-checklist screens + PDF reference-card checklists ──
      // The two INTERACTIVE (non-PDF) checklists — these stay in "Checklists".
      ToolEntry(
        id: 'checklist-ap-install',
        title: 'How to NOT Have a Wireless Problem',
        description: 'AP install pre/post-check phases',
        routeName: '/tools/checklist-ap-install',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      ToolEntry(
        id: 'checklist-client-test',
        title: 'Wi-Fi Client Testing Checklist',
        description: '12 client-side connectivity tests',
        routeName: '/tools/checklist-client-test',
        isLive: true,
        subgroup: 'Capture & Troubleshooting',
      ),
      // The 4 checklist PDF cards moved to Educational Resources on 2026-06-04
      // (see the NOTE above); only the two interactive checklists remain here.
      // ── Guides (2026-06-05): step-by-step how-tos that bundle a downloadable
      // companion file. Distinct from the tappable checklists above (which track
      // session state): a Guide is a read-along walkthrough with a download.
      ToolEntry(
        id: 'freeradius-wlanpi',
        title: 'FreeRADIUS on WLAN Pi',
        description: 'Stand up a lab RADIUS server for 802.1X (guide + script)',
        routeName: '/tools/freeradius-wlanpi',
        isLive: true,
        subgroup: 'Security & Auth',
        keywords: <String>[
          'radius',
          '802.1X',
          'dot1x',
          'peap',
          'mschapv2',
          'wpa-enterprise',
          'wpa2-enterprise',
          'authentication',
          'eap',
          'wlan pi',
          'wlanpi',
          'raspberry pi',
          'aaa',
          'radtest',
          'ferney munoz',
        ],
      ),
      // ── Power & Cooling (subgroup) ──
      // Demoted from a standalone top-level category to a Quick Reference
      // subgroup on 2026-06-08 (Keith): power phasing/voltages, the Ohm's-Law
      // power wheel, thermal conversions, and the IEC/NEMA/international
      // connector references all belong under References, not as a peer
      // category. Routes, ids, assets, and help entries are unchanged from
      // their standalone life. Subgroup ordering lives in tool_subgroups.dart;
      // it sits after 'Cabling & Connectors' (connectors → power feeds).
      ToolEntry(
        id: 'power-phasing',
        title: 'Power Phasing',
        description:
            'Single-phase 120V, split-phase 120/240V, and three-phase wye '
            '208V, and the 208-vs-240 distinction installers confuse',
        routeName: '/tools/power-phasing',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      // Batteries (2026-07-25): the "decode the markings" reference for cell
      // types, sizes, chemistries, and codes. The load-bearing correction is
      // that the coin-cell code DECODES (CR2032 = 20.0 mm x 3.2 mm) and the
      // button-cell code does NOT (LR44 = catalog entry 44), and both
      // conventions sit in the same IEC 60086-2:2021 clause. Data source-pinned
      // to Deliverables/2026-07-25-battery-sd-reference/FINDINGS.md (Pax).
      ToolEntry(
        id: 'batteries',
        title: 'Batteries',
        description:
            'Cell sizes, chemistries, and how to read a code: CR2032 decodes, '
            'LR44 does not',
        routeName: '/tools/batteries',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      ToolEntry(
        id: 'ohms-law',
        title: "Ohm's Law & Power Wheel",
        description:
            'The V / I / R / P relationships, the 12-segment power wheel, and '
            'single-phase vs three-phase power with the power-factor caveat',
        routeName: '/tools/ohms-law',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      ToolEntry(
        id: 'cooling-thermal',
        title: 'Cooling & Thermal',
        description:
            'BTU/hr, watts, and tons of cooling conversions, plus the airflow '
            'and heat-load references for sizing rack and closet cooling',
        routeName: '/tools/cooling-thermal',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      ToolEntry(
        id: 'iec-connectors',
        title: 'IEC Power Connectors',
        description:
            'IEC 60320 appliance couplers (C13/C14, C15/C16, C19/C20) and IEC '
            '60309 pin-and-sleeve connectors, with current ratings and keying',
        routeName: '/tools/iec-connectors',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      ToolEntry(
        id: 'nema-connectors',
        title: 'NEMA Connectors',
        description:
            'NEMA straight-blade and locking plug/receptacle configurations '
            'with voltage, current, and pole/wire counts',
        routeName: '/tools/nema-connectors',
        isLive: true,
        subgroup: 'Power & Cooling',
      ),
      ToolEntry(
        id: 'international-plugs',
        title: 'International Power Plugs',
        description:
            'Plug types A through N by region, with nominal voltage and '
            'frequency, so you know what mains to expect on site',
        routeName: '/tools/international-plugs',
        isLive: true,
        subgroup: 'Travel & International',
      ),
      // Emergency Phrases — a searchable, grouped, offline phrase translator for
      // a Wi-Fi pro working on-site internationally: ~124 travel/emergency
      // phrases in English with Spanish, French, Italian, and German. Sits in a
      // new Travel & Field subgroup (the on-site-international companion to
      // International Power Plugs). Translations are DRAFT machine translations
      // flagged in-data (translation_status: draft-needs-review) and surfaced to
      // the user with a persistent banner pending native/professional review. No
      // bespoke <id>.svg yet, so ToolRow shows the lime-bolt fallback.
      ToolEntry(
        id: 'emergency-phrases',
        title: 'Emergency Phrases',
        description:
            'Travel and emergency phrases in English, Spanish, French, '
            'Italian, and German. Searchable and offline',
        routeName: '/tools/emergency-phrases',
        isLive: true,
        subgroup: 'Travel & International',
      ),
    ],
  ),

  // ───────────────────── 5. Educational Resources ───────────────────
  // A data-driven directory of Wi-Fi learning resources (32 independent-author
  // entries: community tools, conference/talk archives, YouTube channels,
  // podcasts, independent blogs, training/certification — megavendor/product
  // docs excluded per Keith), loaded from a bundled JSON asset and grouped by
  // topic. ONE tile for the whole directory — NOT one tile per resource. The
  // tile is intercepted in HomeScreen._openCategory: instead of pushing the
  // generic CategoryScreen (which lists ToolEntry routes), it pushes the
  // dedicated EducationalResourcesScreen, because the resources are external
  // links with rich detail, not in-app tool routes. The single placeholder
  // ToolEntry below exists only so the tile reads as live and the category is
  // non-empty; it never renders as generic ToolEntry rows. Its `tools` list is
  // read by EducationalResourcesScreen and rendered as an in-app references
  // section above the online resources. No `subgroup` — this is not a
  // subgroup-ordered category.
  //
  // THE WLAN PROS CARDS AND LESSONS LEFT ON 2026-09-26. The 11 PDF cards and
  // checklists and the two read-along lessons (Antenna Fundamentals, Spectrum
  // Analysis) moved to Wi-Fi Classroom. Keith chose "Lessons and handouts, all
  // ours": Wi-Fi Classroom holds OUR teaching material, and this section keeps
  // pointers to other people's work. Ham Radio Study Resources stays here,
  // because it is a list of other people's study material.
  //
  // Tile count: the home badge would otherwise show only the live tool count
  // (the in-app reference cards). The true total the Educational Resources
  // screen advertises in its "$total curated places" intro is
  //   in-app Field Manual (1) + reference cards + bundled JSON `_meta.count`,
  // so [countLabelOverride] pins that same total. The guard test in
  // test/screens/tools/educational/ recomputes it (cards + 1 Field Manual +
  // JSON count) and asserts the override matches, so the number cannot silently
  // drift out of step with the screen.
  ToolCategory(
    id: 'educational-resources',
    title: 'Educational Resources',
    summary: 'Curated places to learn Wi-Fi: blogs, talks, channels, podcasts',
    icon: Icons.school_outlined,
    // Bespoke Tier-2 mortarboard glyph (GL-003 §8.6.1). Falls back to the
    // Material [icon] above if the asset is ever absent from the bundle.
    iconAsset: 'assets/tool-icons/educational-resources.svg',
    // 'Reference Cards' led this list until 2026-09-26, when the cards moved to
    // Wi-Fi Classroom. Examples name what is actually behind the tile (GL-005).
    exampleToolTitles: <String>['Blogs', 'Talk Archives', 'Podcasts'],
    // 52 = 11 in-app references (10 PDF cards + Antenna Fundamentals, moved here
    // 2026-06-06 BF6-3) + 41 online resources (WiFi Training added 2026-06-07
    // under Training Providers; MackenzieWiFi re-added 2026-06-08, site back up
    // over http; Jonathan Davis's Frame Exchange Reference added 2026-06-12;
    // Devin Akin's Wi-Fi Design Flowchart added 2026-06-12, Devin-approved;
    // WLAN Pros "Reading a Connection Report" guide added 2026-06-25 under Tools
    // and utilities). The count-guard test recomputes this from the catalog tool
    // count + the bundled JSON `_meta.count`.
    // 53 = 52 + the Ham Radio Study Resources in-app reference (2026-06-28),
    // which lifts the in-app reference cards from 11 to 12.
    // 54 = 53 + the Spectrum Analysis teaching module (2026-06-28), an in-app
    // reference alongside Antenna Fundamentals, lifting in-app references 12→13.
    // 55 = 13 reference cards + the in-app Field Manual (In-Depth Guide) + 41
    // online resources. The prior '54' omitted the Field Manual, which the
    // Educational Resources screen has always counted in its "curated places"
    // intro — so the home badge (54) contradicted the screen header (55). Pin
    // 55 to match what the screen actually presents.
    // 60 = 14 reference cards + the in-app Field Manual + 45 online resources.
    // 2026-08-09 added three Hamina-adjacent community tools to the bundled
    // JSON (Robin Decloedt's attenuation object library, Kjetil Teigen Hansen's
    // teigenRF tools, Joel Crane's Hamina clipboard tools), 42 -> 45.
    // 61 = 45 -> 46. Robin Decloedt offered his Hamina Attenuation Object
    // Editor unprompted when he approved the library listing, same day.
    // 63 = 47 -> 48. WLAN Talks (wlan-talks.net), the community-built searchable
    // index of every WLPC talk since 2014, added 2026-09-15 at Keith's
    // instruction. Staged as 'pending_outreach': the site credits no author
    // anywhere, and Keith's "They made this site" means he knows who they are.
    // 62 = 46 -> 47. Jonathan Finney's SSID Airtime Calculator, listing granted
    // by him on 2026-08-21 and merged 2026-08-29 on Keith's go.
    // 66 = 48 -> 51. Three bufferbloat entries added 2026-09-24 under Tools and
    // utilities: bufferbloat.net, the LibreQoS Bufferbloat Test, and the
    // Waveform Bufferbloat Test. All three are 'not_required'.
    // 53 = 66 - 13. The 11 PDF cards and the two lessons moved to Wi-Fi
    // Classroom on 2026-09-26, leaving 1 in-app reference (Ham Radio Study
    // Resources) + the Field Manual + 51 online resources.
    // 54 = 53 + 1. WD-Wireless-Tools listed 2026-12-07 under Tools and
    // utilities, 'not_required' (public MIT project, linked only).
    countLabelOverride: '54',
    tools: <ToolEntry>[
      // Ham Radio Study Resources (2026-06-28) — an in-app reference tile (like
      // Antenna Fundamentals): the vetted study-materials list (hamstudy.org,
      // ARRL manuals, FCC Part 97, AREDN) with url_launcher links and the two
      // currency caveats (1 Jul 2026 Technician pool; 13 Feb 2026 60 m change).
      // Custom Tier-2 icon flagged for Charta.
      ToolEntry(
        id: 'ham-study-resources',
        title: 'Ham Radio Study Resources',
        description:
            'Where to study for the amateur-radio exams: hamstudy.org, ARRL '
            'manuals, FCC Part 97, and AREDN, with the current exam structure',
        routeName: '/tools/ham-study-resources',
        isLive: true,
      ),
    ],
  ),

  // ──────────────────────── 6. Wi-Fi Classroom ─────────────────────
  // Its own home section since 2026-09-26. Keith was asked whether the
  // simulators should be their own section and chose "Own section, next to
  // Educational Resources." Until then they were a 'Wi-Fi Classroom' subgroup
  // at the bottom of Calculators & Tools.
  //
  // Interactive simulators built clean-room from IEEE 802.11 math; specs in
  // myPKA Deliverables/2026-09-25-wifi-lab-cleanroom/specs/.
  //
  // TEACHING ORDER, NOT A-Z. Unlike every other grouped category, the tools
  // below render in the order they are listed here (kCatalogOrderCategoryIds
  // in tool_subgroups.dart): the order a class meets the ideas, from the wave
  // in free space, to what rides on it, to who gets the air, to the network
  // built from it. Reordering this list reorders the screen.
  //
  // LESSONS AND HANDOUTS TOO (2026-09-26). Keith chose "Lessons and handouts,
  // all ours": the WLAN Pros read-along lessons and printed cards moved in from
  // Educational Resources, as the first and last shelves. The rule: Wi-Fi
  // Classroom holds OUR teaching material; Educational Resources points at
  // other people's.
  //
  // Only the SIMULATOR shelves sit behind the large-screen notice
  // (kWifiClassroomSimulatorSubgroups in
  // lib/widgets/presenter/large_screen_gate.dart). A phone user opening a
  // checklist card must not be told it was designed for a tablet. Every id and
  // route is the one the tool had before it moved, so deep links, presenter
  // mode, help entries and the keyword index are unchanged.
  ToolCategory(
    id: 'wifi-classroom',
    title: 'Wireless Classroom',
    summary: 'Interactive simulators for teaching wireless',
    icon: Icons.cast_for_education_outlined,
    exampleToolTitles: <String>[
      'FSPL Simulator',
      'Modulation Simulator',
      'Antenna Fundamentals',
    ],
    tools: <ToolEntry>[
      // ── Guided Lessons ── read-along teaching screens, moved in from
      // Educational Resources 2026-09-26. Ids, routes, assets and help entries
      // unchanged.
      // Antenna Fundamentals — MOVED here 2026-06-06 (BF6-3) from Quick
      // Reference. A read-along teaching screen (not a PDF card), so it renders
      // in the in-app references section of the Educational Resources directory.
      // Route, id, asset, and help entry are unchanged from its Quick Reference
      // life.
      ToolEntry(
        id: 'antenna-fundamentals',
        title: 'Antenna Fundamentals',
        description:
            'Gain, beamwidth, polarization, downtilt, and reading a radiation '
            'pattern, with diagrams',
        routeName: '/tools/antenna-fundamentals',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Spectrum Analysis (2026-06-28) — a read-along teaching MODULE (hub + 8
      // topic screens) on spectrum analyzers: the NIC-vs-spectrum distinction,
      // how the instrument works, the knobs, the three views, a nine-card
      // interferer signature gallery, comparing captures, the tool landscape,
      // and mitigation. Like Antenna Fundamentals it is an in-app reference, not
      // a PDF card; the hub carries the help footer. The honest "a phone cannot
      // capture RF" scope note leads the module.
      ToolEntry(
        id: 'spectrum-analysis',
        title: 'Spectrum Analysis',
        description:
            'What a spectrum analyzer sees that a Wi-Fi adapter cannot, how to '
            'read the three views, nine interferer signatures, and how to fix '
            'interference. Teaching content, not a live tool',
        routeName: '/tools/spectrum-analysis',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Find My, Explained (2026-09-27, Keith) — a read-along lesson for the
      // question Wi-Fi people get asked constantly: how does Find My work? The
      // approved print guide rendered verbatim, with its eight figures, the
      // step-by-step settings and the travel checklist. Shelved third: the two
      // RF lessons above are for Wi-Fi pros, this one is for their users.
      ToolEntry(
        id: 'find-my-explained',
        title: 'Find My, Explained',
        description:
            'How Apple finds your people, your phone and your things, '
            'including the AirTag in your suitcase, and what to turn on '
            'before your next trip',
        routeName: '/tools/find-my-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Public Wi-Fi (2026-09-27, Keith approved; Pax candidate 5) — what the
      // person next to you can see on Open, Enhanced Open, WPA2- and
      // WPA3-Personal, with one control. Written for the people Wi-Fi pros get
      // asked about cafe Wi-Fi by, so it shelves after Find My.
      ToolEntry(
        id: 'public-wifi',
        title: 'Public Wi-Fi',
        description:
            'What the person next to you on public Wi-Fi can see on Open, '
            'Enhanced Open and password networks, and why HTTPS keeps your '
            'banking sealed on all of them',
        routeName: '/tools/public-wifi',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Wi-Fi Privacy Myths (2026-09-27, Keith approved merging Pax candidates 7
      // and 8) — the private Wi-Fi address (Off / Fixed / Rotating) and the
      // hidden network name, each with one control. For the people Wi-Fi pros
      // get asked about privacy settings by, so it shelves after Find My.
      ToolEntry(
        id: 'wifi-privacy-myths',
        title: 'Wi-Fi Privacy Myths',
        description:
            'What a private Wi-Fi address hides from routers, why MAC filtering '
            'keeps no one out, and how hiding the network name makes your phone '
            'say it everywhere',
        routeName: '/tools/wifi-privacy-myths',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Connected, No Internet: Captive Portals (2026-09-27, Keith approved
      // Pax's candidate 2): why full bars is not online, stepping through the
      // device's check after association with one switch, announced portal
      // (DHCP option 114, RFC 8910) vs intercepted traffic. Ties in why
      // Wi-Fi Calling waits for the sign-in.
      ToolEntry(
        id: 'captive-portal',
        title: 'Connected, No Internet: Captive Portals',
        description:
            'Why a hotel or airplane network shows full bars and still '
            'will not load anything, stepped through as the device checks '
            'for a sign-in page',
        routeName: '/tools/captive-portal',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Why the TV and the Printer Vanish on Guest Wi-Fi (2026-09-27, Keith
      // approved Pax's candidate 11): Multicast DNS is link-local (RFC
      // 6762), so a guest network or client isolation stops discovery. One
      // control: same network / guest network / client isolation. No
      // product names on screen.
      ToolEntry(
        id: 'guest-discovery',
        title: 'Why the TV and the Printer Vanish on Guest Wi-Fi',
        description:
            'Why screen casting and printing find nothing on a guest '
            'network: follow the discovery question to the edge of the '
            'network, where it stops',
        routeName: '/tools/guest-discovery',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // One Talker per Channel (2026-09-29, spec 48, Feature 3 of the
      // eight Classroom features): the beginner on-ramp to airtime. On one
      // channel only one device transmits at a time (Keith's walkie-talkie
      // analogy), so each gets 1/N of the time. One interactive stage and a
      // Present button; ungated.
      ToolEntry(
        id: 'one-talker',
        title: 'One Talker per Channel',
        description:
            'Why Wi-Fi slows down with everyone home: on one channel only '
            'one device can transmit at a time, so every device added '
            'shrinks everyone\'s share',
        routeName: '/tools/one-talker',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Starlink, Explained (2026-09-27, Keith) — the next explainer post
      // turned Guided Lesson, on the Find My pattern: the reviewed print guide
      // rendered verbatim, with its nine figures, the Starlink app steps and
      // the before-you-blame-Starlink checklist. Shelved after Find My, the
      // other lesson written for the people Wi-Fi pros get asked by.
      ToolEntry(
        id: 'starlink-explained',
        title: 'Starlink, Explained',
        description:
            'How internet from space reaches your house or RV, how high the '
            'satellites are, and why the Wi-Fi inside matters as much as the '
            'sky above',
        routeName: '/tools/starlink-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Wi-Fi Calling, Explained (2026-09-27, Keith) — the next explainer
      // post turned Guided Lesson, built exactly like find-my-explained: the
      // reviewed print guide rendered verbatim, its eight figures, the
      // settings for each phone and the two checklists. Shelved after Find My:
      // both are for the people Wi-Fi pros get asked by.
      ToolEntry(
        id: 'wifi-calling-explained',
        title: 'Wi-Fi Calling, Explained',
        description:
            'What happens when your phone makes a call over Wi-Fi instead of '
            'the cell tower, what it means for emergency calls, and what to '
            'set up before your next trip',
        routeName: '/tools/wifi-calling-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Home Internet, Explained (2026-09-27, Keith) — the home-internet
      // explainer post turned Guided Lesson, on the Find My pattern: the
      // reviewed print guide rendered verbatim, with its six figures, the
      // side-by-side comparison, the decision list and the check, challenge,
      // test appendix. Shelved after Find My, the other lesson written for the
      // people Wi-Fi pros get asked by.
      ToolEntry(
        id: 'home-internet-explained',
        title: 'Home Internet, Explained',
        description:
            'Fiber, cable, DSL, 5G and satellite: how each one reaches your '
            'house, what to check before you sign up, and why your Wi-Fi is a '
            'separate question',
        routeName: '/tools/home-internet-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Phone Data Abroad, Explained (2026-09-28, Keith approved the guide):
      // the explainer post turned Guided Lesson on the 1.11.0 framework, word
      // for word from the final guide with its 13 figures. Shelved after Home
      // Internet, with the other lessons for the people Wi-Fi pros get asked
      // by.
      ToolEntry(
        id: 'phone-data-abroad-explained',
        title: 'Phone Data Abroad, Explained',
        description:
            'How to land in another country with your phone working: roaming, '
            'a travel eSIM or a local SIM, keeping your own number, and the '
            'switches that stop a surprise bill',
        routeName: '/tools/phone-data-abroad-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Smart Home Radios, Explained (2026-09-28, Keith approved the guide):
      // the explainer post turned Guided Lesson on the 1.11.0 framework, word
      // for word from the final guide with its 13 figures. Shelved with the
      // other lessons for the people Wi-Fi pros get asked by.
      ToolEntry(
        id: 'smart-home-radios-explained',
        title: 'Smart Home Radios, Explained',
        description:
            'Wi-Fi, Thread, Zigbee and Matter: why your smart plug won\'t '
            'join, what a gadget network fixes, and what the Matter logo on '
            'the box means',
        routeName: '/tools/smart-home-radios-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Cameras, Doorbells and Baby Monitors, Explained (2026-09-28, Keith
      // approved the guide): the explainer post turned Guided Lesson on the
      // 1.11.0 framework, word for word from the final guide with its 11
      // figures. Shelved with the other lessons for the people Wi-Fi pros get
      // asked by.
      ToolEntry(
        id: 'cameras-doorbells-explained',
        title: 'Cameras, Doorbells and Baby Monitors, Explained',
        description:
            'Why a camera is judged by what it can send from where it hangs: '
            'upload, signal at the door, wired or not, where the video goes, '
            'and keeping strangers out',
        routeName: '/tools/cameras-doorbells-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // How Your Devices Access the Internet, Explained (2026-09-28, Keith
      // approved the guide): the explainer post turned Guided Lesson on the
      // 1.11.0 framework, word for word from the final guide with its 10
      // figures. Distinct from the field plate How Your Devices Access the
      // Internet. Shelved with the other lessons for the people Wi-Fi pros get
      // asked by.
      ToolEntry(
        id: 'devices-to-internet-explained',
        title: 'How Your Devices Access the Internet, Explained',
        description:
            'Wi-Fi and cellular are ways to reach the internet, not the '
            'internet: follow the trip one hop at a time, and learn which hop '
            'to blame when something is slow',
        routeName: '/tools/devices-to-internet-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Mesh, Extenders and Wired Access Points, Explained (2026-09-28, Keith
      // approved the guide): the explainer post turned Guided Lesson on the
      // 1.11.0 framework, word for word from the final guide with its 11
      // figures. Its numbers come from the Repeaters and Mesh Backhaul model,
      // which it opens. Shelved with the other lessons for the people Wi-Fi
      // pros get asked by.
      ToolEntry(
        id: 'mesh-extenders-explained',
        title: 'Mesh, Extenders and Wired Access Points, Explained',
        description:
            'Three ways to fix a dead zone, and why the link back to your '
            'main box decides how fast the far room is: where to put the new '
            'box, and which one to buy',
        routeName: '/tools/mesh-extenders-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Is Your Router Too Old? (2026-09-28, Keith approved the guide): the
      // explainer post turned Guided Lesson on the 1.11.0 framework, word for
      // word from the final guide with its 11 figures. Shelved with the other
      // lessons for the people Wi-Fi pros get asked by.
      ToolEntry(
        id: 'router-too-old-explained',
        title: 'Is Your Router Too Old?',
        description:
            'How to tell in five minutes whether your router still gets '
            'security fixes, what the 2026 router rule means for the one you '
            'own, and what to look for in the next one',
        routeName: '/tools/router-too-old-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Bluetooth, Explained (2026-09-28, Keith approved the guide, myPKA
      // 74e13139): the explainer guide as a Guided Lesson on the shared
      // framework, word for word, with the guide's own ten figures. Shelved
      // after Home Internet.
      ToolEntry(
        id: 'bluetooth-explained',
        title: 'Bluetooth, Explained',
        description:
            'Why your earbuds cut out, why the car won\'t connect, and what to do about each',
        routeName: '/tools/bluetooth-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Weak Cell Signal at Home, Explained (2026-09-28, Keith approved the
      // guide, myPKA 74e13139): the explainer guide as a Guided Lesson on the
      // shared framework, word for word, with the guide's own 13 figures.
      ToolEntry(
        id: 'weak-cell-signal-explained',
        title: 'Weak Cell Signal at Home, Explained',
        description:
            'Why your phone has bars at the curb and drops calls in the kitchen, and the free fix to try first',
        routeName: '/tools/weak-cell-signal-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // How GPS Works, Explained (2026-09-28, Keith approved the guide, myPKA
      // 74e13139): the explainer guide as a Guided Lesson on the shared
      // framework, word for word, with the guide's own 14 figures. Shelved just
      // before its companion, How Your Phone Knows Where It Is.
      ToolEntry(
        id: 'how-gps-works-explained',
        title: 'How GPS Works, Explained',
        description:
            'How your phone finds itself by listening to satellites, and what to do when the blue dot gets it wrong',
        routeName: '/tools/how-gps-works-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // How Your Phone Knows Where It Is, Explained (2026-09-28, Keith approved
      // the guide, myPKA 74e13139): the explainer guide as a Guided Lesson on
      // the shared framework, word for word, with the guide's own 11 figures.
      // Shelved after its companion, How GPS Works.
      ToolEntry(
        id: 'where-your-phone-is-explained',
        title: 'How Your Phone Knows Where It Is, Explained',
        description:
            'How your phone finds itself indoors and out, and which switches are yours',
        routeName: '/tools/where-your-phone-is-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Analog vs Digital, Explained (2026-09-28, Keith approved the guide,
      // myPKA 74e13139): the explainer guide as a Guided Lesson on the shared
      // framework, word for word, with the guide's own 12 figures.
      ToolEntry(
        id: 'analog-vs-digital-explained',
        title: 'Analog vs Digital, Explained',
        description:
            'What the two words mean, and why your Wi-Fi slows down while your TV just freezes',
        routeName: '/tools/analog-vs-digital-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Scales and Ratios, Explained (2026-09-28, Keith approved the guide,
      // myPKA 74e13139): the explainer guide as a Guided Lesson on the shared
      // framework, word for word, with the guide's own 11 figures.
      ToolEntry(
        id: 'scales-and-ratios-explained',
        title: 'Scales and Ratios, Explained',
        description:
            'The tiny and huge numbers behind Wi-Fi, turned into things you can hold, see and picture',
        routeName: '/tools/scales-and-ratios-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Tap, Touch and Near, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: the phone's two short-range radios: NFC for a tap, Ultra Wideband for finding things.
      ToolEntry(
        id: 'tap-touch-near-explained',
        title: 'Tap, Touch and Near, Explained',
        description:
            'What happens when you tap to pay, whether your wallet needs a '
            'shield, and how your phone finds your keys',
        routeName: '/tools/tap-touch-near-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Satellite Texting, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: how a phone texts through a satellite with no cell signal, and why it is a backup.
      ToolEntry(
        id: 'satellite-texting-explained',
        title: 'Satellite Texting, Explained',
        description:
            'How your phone can send a text with no cell signal, why it '
            'needs open sky, and what to set up before you go',
        routeName: '/tools/satellite-texting-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Wi-Fi on Planes, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: what airplane mode turns off, why plane Wi-Fi is slow, and signing in at your seat.
      ToolEntry(
        id: 'wifi-on-planes-explained',
        title: 'Wi-Fi on Planes, Explained',
        description:
            'What airplane mode turns off, why plane Wi-Fi feels slow, and '
            'how to get online in your seat',
        routeName: '/tools/wifi-on-planes-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Wi-Fi and Your Health, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: how much power Wi-Fi sends, how fast it fades, and what health agencies say.
      ToolEntry(
        id: 'wifi-and-health-explained',
        title: 'Wi-Fi and Your Health, Explained',
        description:
            'How much power Wi-Fi sends, how fast it fades with distance, '
            'and what health agencies say about it',
        routeName: '/tools/wifi-and-health-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Travel Routers, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: one small box that joins the hotel Wi-Fi and gives your devices a network they know.
      ToolEntry(
        id: 'travel-routers-explained',
        title: 'Travel Routers, Explained',
        description:
            'How one small box joins the hotel Wi-Fi for you and gives all '
            'your devices a network they already know',
        routeName: '/tools/travel-routers-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Mobile Hotspots, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: cell signal in, Wi-Fi out: what makes a hotspot fast or slow and how to use it well.
      ToolEntry(
        id: 'mobile-hotspots-explained',
        title: 'Mobile Hotspots, Explained',
        description:
            'How a small box, or your phone, turns cell signal into Wi-Fi, '
            'what makes it fast or slow, and how to use it well',
        routeName: '/tools/mobile-hotspots-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // Captive Portals, Explained (2026-09-28, Keith approved the guide): the explainer
      // guide turned Guided Lesson on the 1.11.0 framework: the Wi-Fi sign-in page for the person holding the phone; the network side is in Connected, No Internet: Captive Portals.
      ToolEntry(
        id: 'captive-portals-explained',
        title: 'Captive Portals, Explained',
        description:
            'What that Wi-Fi sign-in page is, why it shows up, and what to '
            'do when it doesn\'t',
        routeName: '/tools/captive-portals-explained',
        isLive: true,
        subgroup: 'Guided Lessons',
      ),
      // ── RF and Propagation ──
      // 2026-09-27: candidate 12 of the 1.11.0 Classroom set, first on the
      // shelf: the decibel arithmetic every tool after it assumes.
      ToolEntry(
        id: 'db-rules',
        title: 'Decibels in Your Head: the Rules of 3 and 10',
        description:
            'Why -67 dBm is twice -70 dBm: one dB slider and a linear '
            'milliwatt bar that doubles every 3 dB and grows ten times every 10',
        routeName: '/tools/db-rules',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      // Distinct from the 'fspl' calculator, which stays a two-input tool.
      ToolEntry(
        id: 'fspl-simulator',
        title: 'FSPL Simulator',
        description:
            'See free-space path loss against distance for 2.4, 5 and 6 GHz, '
            'and why higher bands lose more: the receive antenna, not the air',
        routeName: '/tools/fspl-simulator',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'wifi-through-a-wall',
        title: 'Wi-Fi Through a Wall',
        description:
            'Send one wave through one wall: see it reflect, shrink inside '
            'and fade, and compare the loss across 2.4, 5 and 6 GHz',
        routeName: '/tools/wifi-through-a-wall',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      // How to Measure Wall Attenuation (2026-09-27, Keith's method), beside
      // the wall tool whose materials it reuses.
      ToolEntry(
        id: 'measure-wall',
        title: 'How to Measure Wall Attenuation',
        description:
            'Measure a wall the field way: readings on both sides, averaged, '
            'and why the source must stand far from the wall',
        routeName: '/tools/measure-wall',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'multipath-simulator',
        title: 'Multipath Simulator',
        description:
            'See reflected copies add and cancel as arrows: two-ray fades, '
            'standing-wave nulls every half wavelength, Rayleigh fading and '
            'antenna diversity',
        routeName: '/tools/multipath-simulator',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      // Why Two Devices Disagree (2026-09-26, spec 31). Reuses the Multipath
      // Simulator's fading, so it sits right after it.
      ToolEntry(
        id: 'devices-disagree',
        title: 'Why Two Devices Disagree',
        description:
            'Four devices at one spot report different signal: device '
            'offsets, grip, body, fading and rounding, and what applying '
            'offsets removes',
        routeName: '/tools/devices-disagree',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      // Distinct from the 'rf-attenuation' calculator, which stays as it is.
      ToolEntry(
        id: 'room-propagation',
        title: 'Room Propagation',
        description:
            'Put an AP, walls and doorways on a floor plan and see the signal: '
            'reflections, bending past edges, and why 6 GHz loses more',
        routeName: '/tools/room-propagation',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'antenna-pattern',
        title: 'Antenna Pattern',
        description:
            'Turn an omni into a directional, change its gain and rotate the '
            '3D pattern; paste an MSI or NSMA file to see its two cuts in 3D',
        routeName: '/tools/antenna-pattern',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'polarization',
        title: 'Polarization',
        description:
            'Turn a 3D view of one wave and watch its electric field: '
            'vertical, horizontal, slant, circular and elliptical',
        routeName: '/tools/polarization',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'rate-vs-range',
        title: 'Rate vs Range',
        description:
            'See rate fall with distance as MCS rings around an AP: wider '
            'channels shrink every ring, a higher basic rate shrinks the cell',
        routeName: '/tools/rate-vs-range',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'six-ghz-psd',
        title: '6 GHz Power and PSD',
        description:
            'See why 6 GHz power is limited per MHz: EIRP and SNR against '
            'channel width for LPI, VLP, Standard Power and GVP, US and EU',
        routeName: '/tools/six-ghz-psd',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'uplink-downlink',
        title: 'Uplink vs Downlink',
        description:
            'See both directions of one link at once: where the client hears '
            'the AP but the AP cannot hear the client, and the 6 GHz client '
            'power rules',
        routeName: '/tools/uplink-downlink',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      ToolEntry(
        id: 'body-loss',
        title: 'Body Loss',
        description:
            'See what people cost the signal: the holder turning their back '
            'to the AP, and a crowd on the line, with illustrative losses',
        routeName: '/tools/body-loss',
        isLive: true,
        subgroup: 'RF and Propagation',
      ),
      // ── Signals and PHY ──
      // Distinct from the 'modulation' reference cards under Quick Reference,
      // which stay as they are.
      ToolEntry(
        id: 'modulation-simulator',
        title: 'Modulation Simulator',
        description:
            'Watch bits become a radio wave: pick BPSK to 4096-QAM, add noise, '
            'and see the constellation, carrier, EVM and bit errors',
        routeName: '/tools/modulation-simulator',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      ToolEntry(
        id: 'fourier-fft',
        title: 'Fourier and FFT',
        description:
            'Build a signal from sines, then see how an FFT analyzer measures '
            'it: bins, RBW, windows and leakage',
        routeName: '/tools/fourier-fft',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      ToolEntry(
        id: 'ofdma-simulator',
        title: 'OFDMA Resource Units',
        description:
            'Fit clients into resource units across the channel, then compare '
            'one OFDMA transmission with one frame per client, drawn to scale',
        routeName: '/tools/ofdma-simulator',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      ToolEntry(
        id: 'mimo-beamforming',
        title: 'MIMO and Beamforming',
        description:
            'See why streams stop at the smaller side, what spare antennas '
            'still add, what sounding costs, and why a sniffer misses '
            'beamformed frames',
        routeName: '/tools/mimo-beamforming',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      // Pairs with 'airtime-anatomy': the same preamble durations, opened up
      // field by field.
      ToolEntry(
        id: 'phy-preamble',
        title: 'PHY Preamble Reference',
        description:
            'Every Wi-Fi preamble drawn to scale, from 802.11a to Wi-Fi 7, '
            'with the bits of each SIG field and how a receiver tells them apart',
        routeName: '/tools/phy-preamble',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      // 2026-09-27: candidate 4 of the 1.11.0 Classroom set, after the PHY
      // tools whose streams, widths and MCS it adds up.
      ToolEntry(
        id: 'box-vs-hand',
        title: 'The Number on the Box vs the Number in Your Hand',
        description:
            'Why a BE19000-class router does not give your phone 19 Gbps: the '
            'box adds every radio, your 2x2 device uses one link',
        routeName: '/tools/box-vs-hand',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      // A Frame's Journey (2026-09-27): the bottom layer of Down the Stack
      // opened up, the laptop's air frame bit by bit: RF, radiotap, FCS,
      // SIFS, ACK and the retry. Shares its frame model with down-the-stack.
      ToolEntry(
        id: 'frame-journey',
        title: 'A Frame\'s Journey',
        description:
            'Follow one frame from the sending radio to the receiving one: '
            'bits to RF, the FCS check, SIFS and the ACK, and what one '
            'flipped bit does',
        routeName: '/tools/frame-journey',
        isLive: true,
        subgroup: 'Signals and PHY',
      ),
      // ── Airtime and Access ──
      ToolEntry(
        id: 'medium-access-simulator',
        title: 'Medium Access Simulator',
        description:
            'Watch stations contend for the air slot by slot: backoff, '
            'collisions, EDCA priority, hidden nodes and RTS/CTS',
        routeName: '/tools/medium-access-simulator',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // Voice Priority, End to End (2026-09-27, research brief candidate 3):
      // whether a call's EF marking survives every hop to the Voice queue.
      // Beside the simulator whose EDCA engine it reuses.
      ToolEntry(
        id: 'voice-priority',
        title: 'Voice Priority, End to End',
        description:
            'Follow a voice packet to the phone and see where its priority '
            'mark is lost: at the tunnel, the provider or the AP, the call '
            'waits in Best effort behind the download',
        routeName: '/tools/voice-priority',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'airtime-anatomy',
        title: 'Airtime Anatomy',
        description:
            'One transmit opportunity drawn to scale: wait, preamble, data, '
            'SIFS and ACK, and how much of the air carries your data',
        routeName: '/tools/airtime-anatomy',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'airtime-fairness',
        title: 'Airtime Fairness',
        description:
            'See why one slow client drags every fast one down, and how '
            'sharing time instead of turns lifts throughput',
        routeName: '/tools/airtime-fairness',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // OFDMA vs MU-MIMO (2026-09-29): the two ways an 802.11ax AP serves
      // several clients at once, on one airtime scale. Builds on
      // 'ofdma-simulator' (its timelines) and 'mimo-beamforming' (sounding).
      ToolEntry(
        id: 'ofdma-vs-mumimo',
        title: 'OFDMA vs MU-MIMO',
        description:
            'Move clients around an AP and see when splitting the channel '
            'beats aiming a beam at each client, sounding cost included',
        routeName: '/tools/ofdma-vs-mumimo',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'rate-adaptation',
        title: 'Rate Adaptation',
        description:
            'Watch a radio learn its best rate: success statistics, sample '
            'frames, the retry chain, and what every retry costs in airtime',
        routeName: '/tools/rate-adaptation',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // What an Interferer Costs (2026-09-27): preamble detect -82 vs energy
      // detect -62, and why a Wi-Fi neighbor costs more airtime than a
      // microwave at the same level. Before Spatial Reuse, which relaxes -82.
      ToolEntry(
        id: 'interferer-cost',
        title: 'What an Interferer Costs (and how a NIC hears the air)',
        description:
            'Why a Wi-Fi neighbor costs more airtime than a microwave at the '
            'same level: preamble detect vs energy detect, and when you wait',
        routeName: '/tools/interferer-cost',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'spatial-reuse',
        title: 'Spatial Reuse',
        description:
            'See why neighbor APs on one channel take turns, and how BSS '
            'color and OBSS_PD let them talk at once for less power',
        routeName: '/tools/spatial-reuse',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'power-save',
        title: 'Power Save',
        description:
            'Watch a client doze and wake around beacons, DTIM, U-APSD and '
            'TWT, and see what each saving costs in latency',
        routeName: '/tools/power-save',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // Pairs with 'ssid-airtime' (what beacons cost) and 'airtime-anatomy'
      // (the frame timing it reuses): this one is multicast and broadcast DATA.
      ToolEntry(
        id: 'multicast-basic-rate',
        title: 'Multicast at the Basic Rate',
        description:
            'See how much of the channel one multicast stream takes at a low '
            'basic rate, how DTIM holds it, and when unicast copies cost less',
        routeName: '/tools/multicast-basic-rate',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // The teaching side of the live 'bss-load' reader: what the AP's
      // channel utilization byte counts, and why one sender tops out below
      // 100%. Reuses Airtime Anatomy's timing and Medium Access's rules.
      ToolEntry(
        id: 'channel-utilization',
        title: 'Channel Utilization Meter',
        description:
            'See what the busy number in an AP\'s beacon counts, why one '
            'sender fills the channel at about 75%, and what is truly spare',
        routeName: '/tools/channel-utilization',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // Pairs with 'airtime-fairness' (a slow client's OWN traffic) and
      // 'airtime-anatomy' (the frame timing it reuses): this one is what an
      // 802.11b device costs while it sends nothing.
      ToolEntry(
        id: 'legacy-protection',
        title: 'Legacy Protection Cost',
        description:
            'See what one silent 802.11b device costs a modern sender: a slow '
            'protection frame before every frame and a longer slot time',
        routeName: '/tools/legacy-protection',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      ToolEntry(
        id: 'mlo-simulator',
        title: 'Multi-Link Operation',
        description:
            'Compare single link, STR, NSTR and EMLSR on the same Wi-Fi 7 '
            'traffic, and see when MLO cuts latency and when it does not',
        routeName: '/tools/mlo-simulator',
        isLive: true,
        subgroup: 'Airtime and Access',
      ),
      // ── Network Design and Security ──
      ToolEntry(
        id: 'channel-planner',
        title: 'Channel Planner',
        description:
            'Place APs on a floor and see who shares airtime: channel reuse, '
            'wider channels, why 1, 6 and 11, and the -82 dBm rule',
        routeName: '/tools/channel-planner',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Adjacent Channels and AP Stacking (2026-09-26, spec 29): why a
      // channel that does not overlap still hurts when the neighbor is close.
      ToolEntry(
        id: 'adjacent-channel',
        title: 'Adjacent Channels and AP Stacking',
        description:
            'Why a clean channel still hurts up close: transmit mask leakage '
            'into your 20 MHz vs receiver rejection, distance and separation',
        routeName: '/tools/adjacent-channel',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Distinct from the 'roaming' reference card and the 'roaming-log' live
      // tool, which stay as they are.
      ToolEntry(
        id: 'roaming-walk',
        title: 'Roaming Walk',
        description:
            'Walk a client past APs and watch when it roams: trigger and '
            'delta, sticky clients, ping-pong, and what 802.11k/r save',
        routeName: '/tools/roaming-walk',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Band Steering (2026-09-27, spec 38): bands on one AP, where Roaming
      // Walk is APs on one band. Generic clients, no product names.
      ToolEntry(
        id: 'band-steering',
        title: 'Band Steering',
        description:
            'Walk a dual-band client toward an AP and see why it stays on '
            '2.4 GHz: what the AP can hide, refuse, suggest or force off, and '
            'what the client decides',
        routeName: '/tools/band-steering',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Survey Walk (2026-09-26, spec 26): walking speed sets sample spacing
      // through the scanner's revisit time. Generic devices, no product names.
      ToolEntry(
        id: 'survey-walk',
        title: 'Survey Walk',
        description:
            'Walk a site survey and see why pace matters: channel revisit '
            'time, sample spacing vs guess range, NICs and capture methods',
        routeName: '/tools/survey-walk',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Teaches documented interpolation methods only; never names or implies
      // a survey product's algorithm.
      ToolEntry(
        id: 'heat-map-builder',
        title: 'Heat Map Builder',
        description:
            'Place survey samples and watch a heat map get built: which '
            'cells are guesses, how far to guess, and where it goes wrong',
        routeName: '/tools/heat-map-builder',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Predict, Then Measure (2026-09-26, spec 32): a predictive design's wall
      // losses are claims until an AP-on-a-stick walk crosses them. Every loss
      // illustrative; no product named.
      ToolEntry(
        id: 'predict-then-measure',
        title: 'Predict, Then Measure',
        description:
            'Test a predictive design with an AP on a stick: which wall '
            'losses were wrong, and why only a walk across a wall can tell',
        routeName: '/tools/predict-then-measure',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Where Am I? (2026-09-26, spec 33): signal-strength distance vs FTM
      // round-trip timing, and trilateration. Names no vendor or product.
      ToolEntry(
        id: 'location-rssi-ftm',
        title: 'Where Am I? Signal Strength vs Round-Trip Timing',
        description:
            'Find a device from its APs two ways: distance from signal '
            'strength, or from fine timing measurement (FTM), and trilaterate',
        routeName: '/tools/location-rssi-ftm',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Wi-Fi Classroom (2026-09-26, spec 36). Relaying on one channel vs a
      // dedicated or wired backhaul. Names no product.
      ToolEntry(
        id: 'repeater-mesh',
        title: 'Repeaters and Mesh Backhaul',
        description:
            'See why a repeater on one channel halves throughput or worse, '
            'why a weak backhaul hop limits everything behind it, and what a '
            'dedicated backhaul radio changes',
        routeName: '/tools/repeater-mesh',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Wi-Fi Classroom (2026-09-27, research brief candidate 1). Latency
      // under load: the network past the AP, shelved after the relay tool.
      ToolEntry(
        id: 'latency-under-load',
        title: 'Why a Busy Line Lags',
        description:
            'Watch a video call\'s delay climb while someone else uploads, '
            'and fall back when smart queue management keeps the queue short',
        routeName: '/tools/latency-under-load',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      ToolEntry(
        id: 'dfs-simulator',
        title: 'DFS and Radar',
        description:
            'Start an AP on a DFS channel, trigger radar and watch the '
            'listen-first check, the channel move and the 30-minute block',
        routeName: '/tools/dfs-simulator',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Conference Wi-Fi Runs Out of Addresses (2026-09-27, research brief
      // candidate 9): lease time against the DHCP pool over an event
      // morning. Shelved before the association ladder, whose DHCP exchange
      // it follows.
      ToolEntry(
        id: 'dhcp-exhaustion',
        title: 'Conference Wi-Fi Runs Out of Addresses',
        description:
            'Watch a DHCP pool over a conference morning: with a long lease '
            'it runs dry while the hall is half empty, with a short one it '
            'holds',
        routeName: '/tools/dhcp-exhaustion',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Down the Stack, Across the Air, Up the Other Side (2026-09-27, Keith's
      // way of teaching the stack): encapsulation, the air hop, IPs end to
      // end and MACs per hop, and the four To DS / From DS cases. Shelved
      // beside the frame ladders. Shares its model with frame-journey.
      ToolEntry(
        id: 'down-the-stack',
        title: 'Down the Stack, Across the Air, Up the Other Side',
        description:
            'Watch data gain a port, an IP address and a MAC address on the '
            'way down, cross the air as RF and climb back up, and see which '
            'addresses change on every hop and why a Wi-Fi frame can carry '
            'four',
        routeName: '/tools/down-the-stack',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // Distinct from the 'eap-types' and 'frame-exchange' references, which
      // stay as they are.
      ToolEntry(
        id: 'join-ladder',
        title: 'Association, Frame by Frame',
        description:
            'Watch a client associate with a network frame by frame: scan, '
            'authentication, association, the 4-way handshake, DHCP and the '
            'address check',
        routeName: '/tools/join-ladder',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      ToolEntry(
        id: 'eap-ladder',
        title: '802.1X and EAP Ladder',
        description:
            'Watch a client, an AP and a RADIUS server authenticate step by '
            'step: EAP-TLS, PEAP, EAP-TTLS, PSK and SAE, and what a roam skips',
        routeName: '/tools/eap-ladder',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      ToolEntry(
        id: 'wpa2-password',
        title: 'Why a Long Wi-Fi Password Matters More on WPA2',
        description:
            'See where a password guess is checked on WPA2, WPA3 and WPA3 '
            'transition mode, and how length grows the number of possible '
            'passwords',
        routeName: '/tools/wpa2-password',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      ToolEntry(
        id: 'poe-half-strength',
        title: 'PoE: Why the New AP Runs at Half Strength',
        description:
            'Put a Wi-Fi 7 AP on an 802.3af, 802.3at or 802.3bt port and see '
            'which radios and streams stay live while the power light stays on',
        routeName: '/tools/poe-half-strength',
        isLive: true,
        subgroup: 'Network Design and Security',
      ),
      // ── Course Handouts ── the WLAN Pros printed cards and checklists (PDF),
      // moved in from Educational Resources 2026-09-26. Ids, routes, assets and
      // help entries unchanged.
      ToolEntry(
        id: 'channel-allocations-24ghz',
        title: '2.4 GHz Channel Allocations',
        description: '2.4 GHz channel layout and allocations',
        routeName: '/tools/channel-allocations-24ghz',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'channel-allocations-5ghz',
        title: '5 GHz Channel Allocations',
        description: '5 GHz channel layout and allocations',
        routeName: '/tools/channel-allocations-5ghz',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'channel-allocations-6ghz',
        title: '6 GHz Channel Allocations',
        description: '6 GHz channel layout and allocations',
        routeName: '/tools/channel-allocations-6ghz',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      // Added 2026-07-28. The four US 6 GHz power classes on one chart, including
      // Geofenced Variable Power, which entered 47 CFR 15.407(a)(7) effective
      // 27 April 2026. The plain 6 GHz card above shows three classes and is kept
      // because it is the layout most people already know.
      ToolEntry(
        id: 'channel-allocations-6ghz-gvp',
        title: '6 GHz Channel Allocations with GVP',
        description:
            'All four 6 GHz power classes, including Geofenced Variable Power',
        routeName: '/tools/channel-allocations-6ghz-gvp',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'troubleshooting-causes',
        title: 'Wireless LAN Troubleshooting Causes',
        description: 'Common causes to check when troubleshooting',
        routeName: '/tools/troubleshooting-causes',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'bubble-diagram',
        title: 'WLAN Pros Bubble Diagram',
        description: 'Wi-Fi design decision bubble diagram',
        routeName: '/tools/bubble-diagram',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'top-20-checklist',
        title: 'Top 20 Wi-Fi Checklist',
        description: 'The Top 20 Wi-Fi design checklist',
        routeName: '/tools/top-20-checklist',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'extended-checklist',
        title: 'Extended Wi-Fi Checklist',
        description: 'Extended design checklist items',
        routeName: '/tools/extended-checklist',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'extended-checklist-nonadvertised',
        title: 'Extended Checklist (Non-Advertised Items)',
        description: 'Extended checklist, non-advertised items',
        routeName: '/tools/extended-checklist-nonadvertised',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'connection-checklist',
        title: 'Wi-Fi Connection Checklist',
        description: 'Client connection sequence checklist',
        routeName: '/tools/connection-checklist',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
      ToolEntry(
        id: 'mcs-index-card',
        title: 'Modulation and Coding Schemes (MCS Index)',
        description: 'MCS index, rates, and modulation',
        routeName: '/tools/mcs-index-card',
        isLive: true,
        subgroup: 'Course Handouts',
      ),
    ],
  ),
];

/// Route to the Educational Resources directory screen. Declared here (not only
/// in AppRouter) so the catalog entry and the home-tile intercept share one
/// constant. Mirrors the `/tools/...` route namespace of the other tools.
const String kEducationalResourcesRoute = '/tools/educational-resources';

/// The catalog the UI renders. This is the same on every platform: the full
/// [_kAllToolCategories] with no category hidden. On web the network/Wi-Fi
/// tools still appear (interface parity, Keith 2026-06-09) and carry a web
/// warning via [toolUnavailableOnWeb]; on native the per-tool `nativeScanOnly`
/// gate still drops scan-dependent tools (e.g. nearby-ap-scan) on the platforms
/// where the native scan is not wired.
/// Every catalog consumer (home grid, category screen, search) reads this list.
final List<ToolCategory> kToolCategories = _buildCatalog();

/// The native platforms whose nearby-AP scan is wired, and therefore the
/// platforms where a `nativeScanOnly` tool stays in the catalog.
///
/// DERIVED from [ApScanService.wiredPlatforms], which is the single source of
/// truth. It is not a hand-kept copy: the previous version said "mirrors
/// ApScanService" in a comment, and desyncing the two passed the entire suite
/// byte-identically while the tool vanished from the macOS catalog and Windows
/// appeared in it. A rule expressed as a comment is not encoded (GL-013), so the
/// two are now computed from one set and pinned by
/// test/data/native_scan_platform_ssot_test.dart.
///
/// Windows joined upstream on 2026-09-06 once its Native Wifi enumeration was
/// executed against a real BE200 rather than merely reviewed. Nothing is edited
/// here to add it: this set is DERIVED from `ApScanService.wiredPlatforms`, so
/// the catalog followed the moment that set changed.
final Set<TargetPlatform> kNativeScanPlatforms = <TargetPlatform>{
  for (final TargetPlatform p in TargetPlatform.values)
    if (ApScanService.wiredPlatforms.contains(nativeScanPlatformKey(p))) p,
};

/// Maps a [TargetPlatform] to the `Platform.operatingSystem` string
/// [ApScanService.wiredPlatforms] is keyed by. Total over the enum, so a new
/// [TargetPlatform] cannot silently fall through to "unsupported".
String nativeScanPlatformKey(TargetPlatform platform) {
  switch (platform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.macOS:
      return 'macos';
    case TargetPlatform.windows:
      return 'windows';
    case TargetPlatform.linux:
      return 'linux';
    case TargetPlatform.fuchsia:
      return 'fuchsia';
  }
}

/// Builds the UI catalog: folds the external search vocabulary
/// ([kToolKeywords], lib/data/tool_keywords.dart) into each [ToolEntry], then
/// applies the per-tool `nativeScanOnly` NATIVE gate. Keeping the vocabulary in its
/// own file lets Keith iterate the search terms without editing the catalog
/// structure, and keeps the catalog the single source of truth for everything
/// else.
List<ToolCategory> _buildCatalog() {
  // No category is hidden on web anymore — every tile appears so the interface
  // matches macOS/Android (web warnings come from [toolUnavailableOnWeb], not a
  // catalog deletion).
  const List<ToolCategory> source = _kAllToolCategories;

  // Per-tool NATIVE platform gate: `nativeScanOnly` tools (e.g. nearby-ap-scan,
  // which depends on a native Wi-Fi scan) are kept only on the platforms where
  // that scan is wired ([kNativeScanPlatforms]) and dropped on every other
  // NATIVE target, so they never reach the home grid, category screens, or
  // search there. `defaultTargetPlatform` is web-safe (no `dart:io`). On WEB the
  // tool is KEPT so the tile shows with a web warning (interface parity).
  final bool isWeb = kIsWeb;
  final bool hasNativeScan =
      !kIsWeb && kNativeScanPlatforms.contains(defaultTargetPlatform);

  return source
      .map(
        (ToolCategory c) => ToolCategory(
          id: c.id,
          title: c.title,
          summary: c.summary,
          icon: c.icon,
          iconAsset: c.iconAsset,
          exampleToolTitles: c.exampleToolTitles,
          countLabelOverride: c.countLabelOverride,
          isNew: c.isNew,
          tools: c.tools
              // Keep a `nativeScanOnly` tool when: the native scan is wired here
              // (it works), or on web (it shows with a web warning — interface
              // parity). Drop it on every other NATIVE target.
              .where(
                (ToolEntry t) => isWeb || hasNativeScan || !t.nativeScanOnly,
              )
              .map(
                (ToolEntry t) => t._copyWithKeywords(
                  kToolKeywords[t.id] ?? const <String>[],
                ),
              )
              .toList(growable: false),
        ),
      )
      .toList(growable: false);
}
