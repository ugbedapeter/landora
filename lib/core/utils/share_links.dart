import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_config.dart';
import '../../app/router/route_names.dart';
import '../../features/authentication/providers/auth_providers.dart';

/// Public web links to listings and agent profiles, for sharing.
///
/// Links point at [AppConfig.publicSiteUrl]. On the customer website that
/// defaults to the page's own origin; elsewhere, with no site configured,
/// there is nothing to link to and every link is null.
class ShareLinks {
  const ShareLinks(this.site);

  /// The website's root, without a trailing slash.
  final Uri? site;

  factory ShareLinks.of(AppConfig config, {Uri? pageOrigin}) {
    final configured = config.publicSiteUrl.trim();
    if (configured.isNotEmpty) {
      final uri = Uri.tryParse(configured);
      if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
        return ShareLinks(_trim(uri));
      }
    }
    if (pageOrigin != null && !config.isAdmin) {
      return ShareLinks(_trim(pageOrigin));
    }
    return const ShareLinks(null);
  }

  static Uri _trim(Uri uri) => uri.replace(
    path: uri.path.replaceAll(RegExp(r'/+$'), ''),
    query: null,
    fragment: null,
  );

  bool get canLink => site != null;

  String? property(String id) => _at(RoutePaths.property(id));
  String? agent(String id) => _at(RoutePaths.agent(id));

  String? _at(String path) {
    final s = site;
    if (s == null) return null;
    return s.replace(path: '${s.path}$path').toString();
  }
}

final shareLinksProvider = Provider<ShareLinks>(
  (ref) => ShareLinks.of(
    ref.watch(appConfigProvider),
    pageOrigin: kIsWeb ? Uri.parse(Uri.base.origin) : null,
  ),
);

/// Puts [text] on the clipboard; false when the platform refuses (some
/// mobile browsers do).
Future<bool> copyToClipboard(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } catch (_) {
    return false;
  }
}
