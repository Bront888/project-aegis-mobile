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

  static String authorizedRoute(UserRole role) {
    return RoleDestination.forRole(role);
  }
}
