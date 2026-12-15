import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/app_config.dart';
import 'package:landora/core/utils/share_links.dart';

void main() {
  const customer = AppConfig(flavor: AppFlavor.customer, publicSiteUrl: '');

  test('links point at the configured website', () {
    final links = ShareLinks.of(
      const AppConfig(
        flavor: AppFlavor.customer,
        publicSiteUrl: 'https://landora.ng/',
      ),
      pageOrigin: Uri.parse('https://preview.example.com'),
    );
    expect(links.property('p1'), 'https://landora.ng/property/p1');
    expect(links.agent('a1'), 'https://landora.ng/agents/a1');
  });

  test('on the website, links default to the page origin', () {
    final links = ShareLinks.of(
      customer,
      pageOrigin: Uri.parse('https://landora.ng'),
    );
    expect(links.property('p1'), 'https://landora.ng/property/p1');
  });

  test('without a website there is nothing to link to', () {
    expect(ShareLinks.of(customer).canLink, isFalse);
    expect(ShareLinks.of(customer).property('p1'), isNull);
    // The admin console's origin is not the public site.
    final admin = ShareLinks.of(
      const AppConfig(flavor: AppFlavor.admin, publicSiteUrl: ''),
      pageOrigin: Uri.parse('https://admin.landora.ng'),
    );
    expect(admin.canLink, isFalse);
  });
}
