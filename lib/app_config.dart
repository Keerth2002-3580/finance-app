enum AppType { customer, staff, admin }

class AppConfig {
  static AppType type = AppType.customer;

  static String get appName {
    switch (type) {
      case AppType.customer: return "NF Finance - Investor";
      case AppType.staff: return "NF Finance - Staff Console";
      case AppType.admin: return "NF Finance - Admin Panel";
    }
  }

  static bool get isCustomer => type == AppType.customer;
  static bool get isStaff => type == AppType.staff;
  static bool get isAdmin => type == AppType.admin;
}
