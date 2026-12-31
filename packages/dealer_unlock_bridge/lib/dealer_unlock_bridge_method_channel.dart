import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'dealer_unlock_bridge_platform_interface.dart';

/// An implementation of [DealerUnlockBridgePlatform] that uses method channels.
class MethodChannelDealerUnlockBridge extends DealerUnlockBridgePlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('dealer_unlock_bridge');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
