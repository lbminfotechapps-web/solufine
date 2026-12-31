import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'dealer_unlock_bridge_method_channel.dart';

abstract class DealerUnlockBridgePlatform extends PlatformInterface {
  /// Constructs a DealerUnlockBridgePlatform.
  DealerUnlockBridgePlatform() : super(token: _token);

  static final Object _token = Object();

  static DealerUnlockBridgePlatform _instance = MethodChannelDealerUnlockBridge();

  /// The default instance of [DealerUnlockBridgePlatform] to use.
  ///
  /// Defaults to [MethodChannelDealerUnlockBridge].
  static DealerUnlockBridgePlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [DealerUnlockBridgePlatform] when
  /// they register themselves.
  static set instance(DealerUnlockBridgePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
