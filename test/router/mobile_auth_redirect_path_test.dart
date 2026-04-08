library;

import 'package:flutter_test/flutter_test.dart';

import 'package:clubso/core/router/app_router.dart';
import 'package:clubso/core/router/route_names.dart';

void main() {
  group('canStayLoggedOutOnMobilePath', () {
    test('allows login path', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.login,
        isMaintenancePath: false,
      );
      expect(allowed, isTrue);
    });

    test('allows forgot-password path', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.forgotPassword,
        isMaintenancePath: false,
      );
      expect(allowed, isTrue);
    });

    test('allows ui-catalog path', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.uiCatalog,
        isMaintenancePath: false,
      );
      expect(allowed, isTrue);
    });

    test('allows maintenance when maintenance route is active', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.maintenance,
        isMaintenancePath: true,
      );
      expect(allowed, isTrue);
    });

    test('rejects registration path', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.register,
        isMaintenancePath: false,
      );
      expect(allowed, isFalse);
    });

    test('rejects verify-otp path when no pending 2FA state exists', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.verifyOtp,
        isMaintenancePath: false,
      );
      expect(allowed, isFalse);
    });

    test('rejects app home path', () {
      final allowed = canStayLoggedOutOnMobilePath(
        path: RoutePaths.home,
        isMaintenancePath: false,
      );
      expect(allowed, isFalse);
    });
  });
}
