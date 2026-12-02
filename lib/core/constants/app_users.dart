class AppUsers {
  static const String savairaUid = 'sPQxkpB0KnN9tgfIjxp0OR1QIHx2';
  static const String user2Uid = '1bLVk1efdESlFlkTjGL70zyuMaN2';

  static const Set<String> allowedUids = {savairaUid, user2Uid};

  static bool isAllowedUid(String? uid) =>
      uid != null && allowedUids.contains(uid);

  static String partnerUidFor(String activeUid) {
    return activeUid == savairaUid ? user2Uid : savairaUid;
  }

  static String defaultDisplayName(String uid) {
    return uid == savairaUid ? 'Savaira' : 'Partner';
  }

  /// Normalizes legacy Phase-2 local string IDs ('savaira' / 'ibrahim')
  /// to real Firebase Auth UIDs during migration.
  static String normalizeUid(String rawUid) {
    if (rawUid == 'savaira' || rawUid == savairaUid) return savairaUid;
    if (rawUid == 'ibrahim' || rawUid == 'user2' || rawUid == user2Uid) {
      return user2Uid;
    }
    return rawUid;
  }
}
