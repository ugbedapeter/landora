import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/router/route_guards.dart';
import 'package:landora/app/router/route_names.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/models/app_user.dart';

void main() {
  const customer = AppUser(
    id: '1',
    email: 'a@b.co',
    fullName: 'Ada Obi',
    emailVerified: true,
  );
  const agent = AppUser(
    id: '3',
    email: 'agent@b.co',
    fullName: 'Tunde Bakare',
    role: UserRole.agent,
    emailVerified: true,
  );
  const admin = AppUser(
    id: '2',
    email: 'x@b.co',
    fullName: 'Admin User',
    role: UserRole.admin,
  );

  String? customerRedirect(
    String location,
    AppUser? user, {
    bool resolved = true,
  }) => RouteGuards.customer(
    uri: Uri.parse(location),
    authResolved: resolved,
    user: user,
  );

  group('customer guard', () {
    test('does nothing until auth is resolved', () {
      expect(customerRedirect('/saved', null, resolved: false), isNull);
    });

    test('guests can browse public pages', () {
      expect(customerRedirect('/', null), isNull);
      expect(customerRedirect('/properties?for=rent', null), isNull);
      expect(customerRedirect('/agents/agt-1', null), isNull);
      expect(customerRedirect('/property/lek-001', null), isNull);
      expect(customerRedirect('/account', null), isNull);
    });

    test('protected pages send guests to login with a return path', () {
      final target = customerRedirect('/saved', null)!;
      final uri = Uri.parse(target);
      expect(uri.path, RoutePaths.login);
      expect(uri.queryParameters['from'], '/saved');
    });

    test('signed-in users skip auth pages and return to `from`', () {
      expect(customerRedirect('/auth/login', customer), RoutePaths.home);
      expect(customerRedirect('/welcome', customer), RoutePaths.home);
      expect(
        customerRedirect('/auth/login?from=%2Fmessages', customer),
        '/messages',
      );
    });

    test('account pages that show personal data require sign-in', () {
      for (final path in ['/account/profile', '/account/inspections']) {
        expect(Uri.parse(customerRedirect(path, null)!).path, RoutePaths.login);
      }
      expect(customerRedirect('/account/settings', null), isNull);
    });

    test('agent area requires an agent account', () {
      final guest = Uri.parse(customerRedirect('/agent/listings', null)!);
      expect(guest.path, RoutePaths.login);
      expect(guest.queryParameters['from'], '/agent/listings');

      expect(customerRedirect('/agent', customer), RoutePaths.account);
      expect(
        customerRedirect('/agent/listings/new', customer),
        RoutePaths.account,
      );
      expect(customerRedirect('/agent', admin), RoutePaths.account);

      expect(customerRedirect('/agent', agent), isNull);
      expect(customerRedirect('/agent/listings/abc/edit', agent), isNull);
    });

    test('public agent profiles are not part of the agent area', () {
      expect(RouteGuards.isAgentArea('/agents/agt-1'), isFalse);
      expect(RouteGuards.isAgentArea('/agent'), isTrue);
      expect(RouteGuards.isAgentArea('/agent/verification'), isTrue);
    });

    test('agents land on their dashboard after signing in', () {
      expect(customerRedirect('/auth/login', agent), RoutePaths.agentDashboard);
      expect(customerRedirect('/auth/login?from=%2Fsaved', agent), '/saved');
    });

    test('messages, conversations and notifications require sign-in', () {
      for (final path in ['/messages', '/chat/conv-1', '/notifications']) {
        final target = Uri.parse(customerRedirect(path, null)!);
        expect(target.path, RoutePaths.login, reason: path);
        expect(target.queryParameters['from'], path);
        expect(customerRedirect(path, customer), isNull, reason: path);
      }
    });

    test('customers and admins cannot open agent messages or inspections', () {
      for (final path in ['/agent/messages', '/agent/inspections']) {
        expect(customerRedirect(path, customer), RoutePaths.account);
        expect(customerRedirect(path, admin), RoutePaths.account);
        expect(customerRedirect(path, agent), isNull);
      }
    });

    test('reset password stays reachable for signed-in (recovery) users', () {
      expect(customerRedirect(RoutePaths.resetPassword, customer), isNull);
    });
  });

  group('safeReturnPath blocks open redirects', () {
    test(
      'allows in-app paths',
      () => expect(
        RouteGuards.safeReturnPath('/properties?q=lekki'),
        '/properties?q=lekki',
      ),
    );
    test('rejects external and protocol-relative URLs', () {
      expect(RouteGuards.safeReturnPath('https://evil.com'), isNull);
      expect(RouteGuards.safeReturnPath('//evil.com'), isNull);
      expect(RouteGuards.safeReturnPath('/auth/login'), isNull);
    });
  });

  group('admin guard', () {
    String? adminRedirect(String location, AppUser? user) => RouteGuards.admin(
      uri: Uri.parse(location),
      authResolved: true,
      user: user,
    );

    test('non-admins are kept on the admin login', () {
      expect(adminRedirect('/admin', null), RoutePaths.adminLogin);
      expect(adminRedirect('/admin', customer), RoutePaths.adminLogin);
      expect(adminRedirect('/admin/login', customer), isNull);
    });

    test('agents and customers cannot open any admin section', () {
      for (final path in [
        RoutePaths.adminDashboard,
        RoutePaths.adminUsers,
        RoutePaths.adminProperties,
        RoutePaths.adminVerification,
        RoutePaths.adminSubscriptions,
        RoutePaths.adminAds,
        RoutePaths.adminSettings,
      ]) {
        expect(adminRedirect(path, agent), RoutePaths.adminLogin, reason: path);
        expect(adminRedirect(path, customer), RoutePaths.adminLogin);
        expect(adminRedirect(path, null), RoutePaths.adminLogin);
        expect(adminRedirect(path, admin), isNull);
      }
    });

    test('admins go to the dashboard', () {
      expect(adminRedirect('/admin/login', admin), RoutePaths.adminDashboard);
      expect(adminRedirect('/admin', admin), isNull);
    });
  });
}
