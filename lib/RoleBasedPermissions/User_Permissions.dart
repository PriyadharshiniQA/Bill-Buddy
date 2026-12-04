class UserPermission {
  static const int Admin = 1;
    static const int Manager = 2;

  static bool canAccessMasterSettings(int? userTypeId) {
    return userTypeId == Admin || userTypeId== Manager;
  }
}