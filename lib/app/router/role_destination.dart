import '../../features/auth/domain/entities/authenticated_user.dart';

class RoleDestination {
  const RoleDestination._();

  static String forRole(UserRole role) {
    switch (role) {
      case UserRole.patient:
        return '/patient';
      case UserRole.pharmacist:
        return '/pharmacist';
      case UserRole.courier:
        return '/courier';
      case UserRole.admin:
        return '/admin';
    }
  }
}
