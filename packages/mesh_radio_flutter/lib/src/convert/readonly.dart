/// Hand-written: reads what the radio reports (generated messages) as
/// Dija's own read-only types (package:mesh_radio_api).
///
/// A number the radio leaves at 0 for "not said" (a time, a signal) reads
/// as null; a field the message marks as absent reads as null too.
library;

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/module_config.pb.dart';
import '../meshtastic/telemetry.pb.dart' as wire show Telemetry;
import 'enums.dart';

DateTime? _epoch(int s) =>
    s != 0 ? DateTime.fromMillisecondsSinceEpoch(s * 1000) : null;

extension PositionToDija on Position {
  PositionReport toDija() => PositionReport(
    hasLocation: hasLatitudeI(),
    lat: latitudeI * 1e-7,
    lon: longitudeI * 1e-7,
    altitude: hasAltitude() ? altitude : null,
    fixTime: _epoch(timestamp),
    sentTime: _epoch(time),
    precisionBits: precisionBits,
    // 0 means kept whole too.
    fullPrecision:
        precisionBits == 0 || precisionBits >= RadioLimits.fullPrecisionBits,
    source: locationSource.toDija(),
    sourceName: locationSource.name,
  );
}

/// A position message's bytes, as Dija reads it. Throws when they are not
/// one.
PositionReport positionReportFromBytes(List<int> bytes) =>
    Position.fromBuffer(bytes).toDija();

extension TelemetryToDija on wire.Telemetry {
  Telemetry toDija() => Telemetry(
    battery: deviceMetrics.hasBatteryLevel()
        ? deviceMetrics.batteryLevel
        : null,
  );
}

/// A telemetry message's bytes, as Dija reads it. Throws when they are not
/// one.
Telemetry telemetryFromBytes(List<int> bytes) =>
    wire.Telemetry.fromBuffer(bytes).toDija();

extension PacketPathOf on MeshPacket {
  PacketPath toPacketPath() => (
    viaNetwork: viaMqtt,
    hops: hopStart != 0 ? hopStart - hopLimit : null,
    snr: rxSnr != 0 ? rxSnr : null,
    rssi: rxRssi != 0 ? rxRssi : null,
  );
}

/// The path of a packet kept as its bytes; null when they do not read
/// back as one.
PacketPath? packetPathFromBytes(List<int> bytes) {
  try {
    return MeshPacket.fromBuffer(bytes).toPacketPath();
  } catch (_) {
    return null;
  }
}

extension UserToDija on User {
  NodeNames toDija() => NodeNames(
    longName: longName,
    shortName: shortName,
    publicKey: publicKey.isEmpty ? null : publicKey,
  );
}

extension NodeInfoToDija on NodeInfo {
  NodeEntry toDija() => NodeEntry(
    num: this.num,
    favorite: isFavorite,
    names: hasUser() ? user.toDija() : null,
    position: hasPosition() ? position.toDija() : null,
    positionViaNetwork: viaMqtt,
    lastHeard: _epoch(lastHeard),
    battery: deviceMetrics.hasBatteryLevel()
        ? deviceMetrics.batteryLevel
        : null,
    snr: hasSnr() ? snr : null,
    hopsAway: hasHopsAway() ? hopsAway : null,
  );
}

final _models = {
  HardwareModel.HELTEC_V3: RadioModel.heltecV3,
  HardwareModel.HELTEC_V4: RadioModel.heltecV4,
  HardwareModel.HELTEC_MESH_NODE_T114: RadioModel.heltecT114,
  HardwareModel.HELTEC_WIRELESS_TRACKER: RadioModel.heltecWirelessTracker,
  HardwareModel.RAK4631: RadioModel.rak4631,
  HardwareModel.TRACKER_T1000_E: RadioModel.t1000e,
  HardwareModel.SEEED_WIO_TRACKER_L1: RadioModel.wioTrackerL1,
  HardwareModel.XIAO_NRF52_KIT: RadioModel.xiaoNrf52,
  HardwareModel.T_ECHO: RadioModel.tEcho,
  HardwareModel.TBEAM: RadioModel.tBeam,
  HardwareModel.STATION_G2: RadioModel.stationG2,
  // The number a GAT562 on its maker's firmware says (held for another
  // maker): checked before the other held numbers, which say nothing.
  HardwareModel.M5STACK_RESERVED: RadioModel.gat562MakerFirmware,
};

extension HardwareModelToDija on HardwareModel {
  RadioHardware toDija() {
    if (_models[this] case final m?) return RadioHardware(model: m);
    if (this == HardwareModel.UNSET ||
        this == HardwareModel.PRIVATE_HW ||
        name.endsWith('_RESERVED')) {
      return const RadioHardware();
    }
    return RadioHardware(
      reportedName: name
          .split('_')
          .map((w) => w.length <= 3 ? w : w[0] + w.substring(1).toLowerCase())
          .join(' '),
    );
  }
}

/// The radio itself, from the parts of a read that say who it is. Each may
/// still be missing early in a read.
RadioIdentity radioIdentityOf({
  MyNodeInfo? info,
  DeviceMetadata? metadata,
  List<int>? publicKey,
  PositionReport? ownPosition,
}) => RadioIdentity(
  nodeNum: info?.myNodeNum,
  firmwareVersion: metadata?.firmwareVersion,
  hardware: metadata?.hwModel.toDija(),
  publicKey: publicKey,
  ownPosition: ownPosition,
);

extension BandSettingsOf on Config_LoRaConfig {
  /// Kept as the base, for comparing frequencies
  /// ([frequencyDiffsOf] in writes.dart).
  BandSettings toDija() => BandSettings(
    region: region.toDija(),
    regionName: region.name,
    sending: txEnabled,
    preset: modemPreset.toDija(),
    presetName: modemPreset.name,
    frequencySlot: channelNum,
    hops: hopLimit,
    uploadConsent: configOkToMqtt,
    txPower: txPower,
    base: this,
  );
}

extension DeviceSettingsOf on Config_DeviceConfig {
  DeviceSettings toDija() =>
      DeviceSettings(role: role.toDija(), roleName: role.name, timeZone: tzdef);
}

extension PowerSettingsOf on Config_PowerConfig {
  PowerSettings toDija() => PowerSettings(powerSaving: isPowerSaving);
}

final _fixTimeFlag = Config_PositionConfig_PositionFlags.TIMESTAMP.value;

extension PositionSettingsOf on Config_PositionConfig {
  PositionSettings toDija() => PositionSettings(
    gpsMode: gpsMode.toDija(),
    fixedPosition: fixedPosition,
    broadcastSecs: positionBroadcastSecs,
    gpsUpdateSecs: gpsUpdateInterval,
    sendsFixTime: positionFlags & _fixTimeFlag != 0,
    gpsModeName: gpsMode.name,
  );
}

extension BluetoothSettingsOf on Config_BluetoothConfig {
  BluetoothSettings toDija() => BluetoothSettings(
    enabled: enabled,
    pairing: mode.toDija(),
    fixedPin: fixedPin,
  );
}

extension NetworkSettingsOf on Config_NetworkConfig {
  NetworkSettings toDija() =>
      NetworkSettings(wifi: wifiEnabled, ethernet: ethEnabled);
}

extension UplinkSettingsOf on ModuleConfig_MQTTConfig {
  UplinkSettings toDija() =>
      UplinkSettings(enabled: enabled, viaPhone: proxyToClientEnabled);
}

/// The settings as last read, each part null until it was.
RadioSettings radioSettingsOf({
  Config_LoRaConfig? lora,
  Config_DeviceConfig? device,
  Config_PowerConfig? power,
  Config_PositionConfig? position,
  Config_BluetoothConfig? bluetooth,
  Config_NetworkConfig? network,
  ModuleConfig_MQTTConfig? mqtt,
}) => RadioSettings(
  band: lora?.toDija(),
  device: device?.toDija(),
  power: power?.toDija(),
  position: position?.toDija(),
  bluetooth: bluetooth?.toDija(),
  network: network?.toDija(),
  uplink: mqtt?.toDija(),
);
