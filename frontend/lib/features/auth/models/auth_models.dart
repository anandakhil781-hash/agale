enum StaffRole {
  superAdmin('SUPER_ADMIN', 'Super Admin'),
  salesManager('SALES_MANAGER', 'Sales / Support'),
  operations('OPERATIONS', 'Operations'),
  teamMember('TEAM_MEMBER', 'Team Member'),
  surveyor('SURVEYOR', 'Field Surveyor'),
  installer('INSTALLER', 'Installer');

  const StaffRole(this.apiValue, this.displayLabel);
  final String apiValue;
  final String displayLabel;

  static StaffRole fromApi(String raw) {
    for (final value in StaffRole.values) {
      if (value.apiValue == raw) return value;
    }
    return StaffRole.teamMember;
  }

  bool get canViewLeads =>
      this == StaffRole.superAdmin || this == StaffRole.salesManager;

  bool get canViewQuotations =>
      this == StaffRole.superAdmin || this == StaffRole.salesManager;

  bool get canManageQuotations =>
      this == StaffRole.superAdmin || this == StaffRole.salesManager;

  bool get canViewNotifications =>
      this == StaffRole.superAdmin ||
      this == StaffRole.salesManager ||
      this == StaffRole.operations;

  bool get canManageAppointments =>
      this == StaffRole.superAdmin || this == StaffRole.salesManager;

  bool get canViewAppointments =>
      this == StaffRole.superAdmin ||
      this == StaffRole.salesManager ||
      this == StaffRole.operations ||
      this == StaffRole.teamMember ||
      this == StaffRole.surveyor;

  bool get canViewOrders =>
      this == StaffRole.superAdmin ||
      this == StaffRole.operations ||
      this == StaffRole.salesManager ||
      this == StaffRole.installer;

  bool get canManageOrders =>
      this == StaffRole.superAdmin || this == StaffRole.operations;

  bool get canViewTeam =>
      this == StaffRole.superAdmin ||
      this == StaffRole.salesManager ||
      this == StaffRole.operations;

  bool get canManageTeam => this == StaffRole.superAdmin;

  bool get isFieldMemberOnly =>
      this == StaffRole.teamMember || this == StaffRole.surveyor;
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: StaffRole.fromApi(json['role'] as String? ?? ''),
    );
  }

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final StaffRole role;
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.user,
  });

  final String accessToken;
  final AuthUser user;
}

enum AuthStatus {
  unauthenticated,
  authenticating,
  authenticated,
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.accessToken,
    this.user,
    this.errorMessage,
  });

  final AuthStatus status;
  final String? accessToken;
  final AuthUser? user;
  final String? errorMessage;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && accessToken != null && user != null;
  bool get isBusy => status == AuthStatus.authenticating;
}
