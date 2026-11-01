import '../../features/auth/domain/entities/authenticated_user.dart';
import 'role_destination.dart';

class RoleRouteGuard {
  const RoleRouteGuard._();

  static bool canAccess({
    required UserRole role,
    required String route,
  }) {
    return RoleDestination.forRole(role) == route;
  }

  static bool canAccessAuthenticated({
    required AuthenticatedUser? user,
    required String route,
  }) {
    if (user == null) {
      return false;
    }

    return canAccess(role: user.role, route: route);
  }

  static String authorizedRoute(UserRole role) {
    return RoleDestination.forRole(role);
  }
}
