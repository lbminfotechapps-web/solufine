
import 'dealer_unlock_bridge_platform_interface.dart';

class DealerUnlockBridge {
  Future<String?> getPlatformVersion() {
    return DealerUnlockBridgePlatform.instance.getPlatformVersion();
  }
}
