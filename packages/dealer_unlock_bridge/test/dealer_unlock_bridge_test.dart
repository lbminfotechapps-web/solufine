import 'package:flutter_test/flutter_test.dart';
import 'package:dealer_unlock_bridge/dealer_unlock_bridge.dart';
import 'package:dealer_unlock_bridge/dealer_unlock_bridge_platform_interface.dart';
import 'package:dealer_unlock_bridge/dealer_unlock_bridge_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockDealerUnlockBridgePlatform
    with MockPlatformInterfaceMixin
    implements DealerUnlockBridgePlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final DealerUnlockBridgePlatform initialPlatform = DealerUnlockBridgePlatform.instance;

  test('$MethodChannelDealerUnlockBridge is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelDealerUnlockBridge>());
  });

  test('getPlatformVersion', () async {
    DealerUnlockBridge dealerUnlockBridgePlugin = DealerUnlockBridge();
    MockDealerUnlockBridgePlatform fakePlatform = MockDealerUnlockBridgePlatform();
    DealerUnlockBridgePlatform.instance = fakePlatform;

    expect(await dealerUnlockBridgePlugin.getPlatformVersion(), '42');
  });
}
