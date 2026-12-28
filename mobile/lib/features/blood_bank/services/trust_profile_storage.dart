import '../models/blood_bank_models.dart';
import 'trust_profile_storage_stub.dart'
    if (dart.library.html) 'trust_profile_storage_web.dart' as impl;

/// Bağışçı güven puanı, no-show sayacı ve kısıtlama tarihini
/// platforma uygun yerel depolamada (Web: localStorage) saklar.
abstract class TrustProfileStorage {
  DonorTrustProfile? load();
  void save(DonorTrustProfile profile);
  void clear();
}

class PlatformTrustProfileStorage implements TrustProfileStorage {
  const PlatformTrustProfileStorage();

  @override
  DonorTrustProfile? load() => impl.loadTrustProfileImpl();

  @override
  void save(DonorTrustProfile profile) => impl.saveTrustProfileImpl(profile);

  @override
  void clear() => impl.clearTrustProfileImpl();
}
