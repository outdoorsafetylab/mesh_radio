/// Hand-written: maps Dija's own enums (package:mesh_radio_api) to the
/// generated protocol enums and back.
///
/// `toDija()` reads a wire value as Dija's; anything Dija does not name
/// becomes the catch-all of its type. `toWire()` goes the other way; a
/// catch-all has no single wire value, so it gives null.
library;

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/channel.pbenum.dart';
import '../meshtastic/config.pbenum.dart';
import '../meshtastic/mesh.pbenum.dart';
import '../meshtastic/portnums.pbenum.dart';

extension RadioRoleFromWire on Config_DeviceConfig_Role {
  RadioRole toDija() => switch (this) {
    Config_DeviceConfig_Role.CLIENT => RadioRole.normal,
    Config_DeviceConfig_Role.CLIENT_MUTE => RadioRole.sendOnly,
    Config_DeviceConfig_Role.ROUTER => RadioRole.priorityRelay,
    Config_DeviceConfig_Role.TRACKER => RadioRole.tracker,
    Config_DeviceConfig_Role.TAK_TRACKER => RadioRole.mapAppTracker,
    _ => RadioRole.other,
  };
}

extension RadioRoleToWire on RadioRole {
  Config_DeviceConfig_Role? toWire() => switch (this) {
    RadioRole.normal => Config_DeviceConfig_Role.CLIENT,
    RadioRole.sendOnly => Config_DeviceConfig_Role.CLIENT_MUTE,
    RadioRole.priorityRelay => Config_DeviceConfig_Role.ROUTER,
    RadioRole.tracker => Config_DeviceConfig_Role.TRACKER,
    RadioRole.mapAppTracker => Config_DeviceConfig_Role.TAK_TRACKER,
    RadioRole.other => null,
  };
}

extension RadioRegionFromWire on Config_LoRaConfig_RegionCode {
  RadioRegion toDija() => switch (this) {
    Config_LoRaConfig_RegionCode.UNSET => RadioRegion.unset,
    Config_LoRaConfig_RegionCode.TW => RadioRegion.taiwan,
    _ => RadioRegion.other,
  };
}

extension RadioRegionToWire on RadioRegion {
  Config_LoRaConfig_RegionCode? toWire() => switch (this) {
    RadioRegion.unset => Config_LoRaConfig_RegionCode.UNSET,
    RadioRegion.taiwan => Config_LoRaConfig_RegionCode.TW,
    RadioRegion.other => null,
  };
}

extension RadioPresetFromWire on Config_LoRaConfig_ModemPreset {
  RadioPreset toDija() => switch (this) {
    Config_LoRaConfig_ModemPreset.LONG_FAST => RadioPreset.longRangeFast,
    _ => RadioPreset.other,
  };
}

extension RadioPresetToWire on RadioPreset {
  Config_LoRaConfig_ModemPreset? toWire() => switch (this) {
    RadioPreset.longRangeFast => Config_LoRaConfig_ModemPreset.LONG_FAST,
    RadioPreset.other => null,
  };
}

extension RadioGpsModeFromWire on Config_PositionConfig_GpsMode {
  RadioGpsMode toDija() => switch (this) {
    Config_PositionConfig_GpsMode.ENABLED => RadioGpsMode.on,
    Config_PositionConfig_GpsMode.DISABLED => RadioGpsMode.off,
    Config_PositionConfig_GpsMode.NOT_PRESENT => RadioGpsMode.absent,
    // The generated enum is a class, so the switch needs a default. It is
    // never reached: every value it defines is named above, and a decoded
    // message keeps a number it does not know aside instead of in the field.
    _ => throw ArgumentError.value(this, 'gps mode'),
  };
}

extension RadioGpsModeToWire on RadioGpsMode {
  Config_PositionConfig_GpsMode toWire() => switch (this) {
    RadioGpsMode.on => Config_PositionConfig_GpsMode.ENABLED,
    RadioGpsMode.off => Config_PositionConfig_GpsMode.DISABLED,
    RadioGpsMode.absent => Config_PositionConfig_GpsMode.NOT_PRESENT,
  };
}

extension BluetoothPairingFromWire on Config_BluetoothConfig_PairingMode {
  BluetoothPairing toDija() => switch (this) {
    Config_BluetoothConfig_PairingMode.RANDOM_PIN =>
      BluetoothPairing.screenCode,
    Config_BluetoothConfig_PairingMode.FIXED_PIN => BluetoothPairing.fixedCode,
    Config_BluetoothConfig_PairingMode.NO_PIN => BluetoothPairing.noCode,
    _ => throw ArgumentError.value(this, 'pairing mode'),
  };
}

extension BluetoothPairingToWire on BluetoothPairing {
  Config_BluetoothConfig_PairingMode toWire() => switch (this) {
    BluetoothPairing.screenCode =>
      Config_BluetoothConfig_PairingMode.RANDOM_PIN,
    BluetoothPairing.fixedCode => Config_BluetoothConfig_PairingMode.FIXED_PIN,
    BluetoothPairing.noCode => Config_BluetoothConfig_PairingMode.NO_PIN,
  };
}

extension PositionSourceFromWire on Position_LocSource {
  PositionSource toDija() => switch (this) {
    Position_LocSource.LOC_UNSET => PositionSource.unknown,
    Position_LocSource.LOC_INTERNAL => PositionSource.ownGps,
    _ => PositionSource.other,
  };
}

extension PositionSourceToWire on PositionSource {
  Position_LocSource? toWire() => switch (this) {
    PositionSource.unknown => Position_LocSource.LOC_UNSET,
    PositionSource.ownGps => Position_LocSource.LOC_INTERNAL,
    PositionSource.other => null,
  };
}

extension DeliveryOutcomeFromWire on Routing_Error {
  DeliveryOutcome toDija() => switch (this) {
    Routing_Error.NONE => DeliveryOutcome.ok,
    Routing_Error.NO_CHANNEL => DeliveryOutcome.noSuchChannel,
    Routing_Error.PKI_UNKNOWN_PUBKEY => DeliveryOutcome.unknownRecipientKey,
    _ => DeliveryOutcome.failed,
  };
}

extension DeliveryOutcomeToWire on DeliveryOutcome {
  Routing_Error? toWire() => switch (this) {
    DeliveryOutcome.ok => Routing_Error.NONE,
    DeliveryOutcome.noSuchChannel => Routing_Error.NO_CHANNEL,
    DeliveryOutcome.unknownRecipientKey => Routing_Error.PKI_UNKNOWN_PUBKEY,
    DeliveryOutcome.failed => null,
  };
}

extension ChannelSlotRoleFromWire on Channel_Role {
  ChannelSlotRole toDija() => switch (this) {
    Channel_Role.DISABLED => ChannelSlotRole.off,
    Channel_Role.PRIMARY => ChannelSlotRole.main,
    Channel_Role.SECONDARY => ChannelSlotRole.extra,
    _ => throw ArgumentError.value(this, 'channel role'),
  };
}

extension ChannelSlotRoleToWire on ChannelSlotRole {
  Channel_Role toWire() => switch (this) {
    ChannelSlotRole.off => Channel_Role.DISABLED,
    ChannelSlotRole.main => Channel_Role.PRIMARY,
    ChannelSlotRole.extra => Channel_Role.SECONDARY,
  };
}

extension BuzzerModeFromWire on Config_DeviceConfig_BuzzerMode {
  BuzzerMode toDija() => switch (this) {
    Config_DeviceConfig_BuzzerMode.DISABLED => BuzzerMode.off,
    Config_DeviceConfig_BuzzerMode.SYSTEM_ONLY => BuzzerMode.systemSoundsOnly,
    _ => BuzzerMode.other,
  };
}

extension BuzzerModeToWire on BuzzerMode {
  Config_DeviceConfig_BuzzerMode? toWire() => switch (this) {
    BuzzerMode.off => Config_DeviceConfig_BuzzerMode.DISABLED,
    BuzzerMode.systemSoundsOnly => Config_DeviceConfig_BuzzerMode.SYSTEM_ONLY,
    BuzzerMode.other => null,
  };
}

extension MessageKindFromWire on PortNum {
  MessageKind toDija() => switch (this) {
    PortNum.TEXT_MESSAGE_APP => MessageKind.text,
    PortNum.POSITION_APP => MessageKind.position,
    PortNum.NODEINFO_APP => MessageKind.nodeAnnounce,
    PortNum.ROUTING_APP => MessageKind.deliveryReport,
    PortNum.ADMIN_APP => MessageKind.radioAdmin,
    PortNum.TELEMETRY_APP => MessageKind.telemetry,
    PortNum.PRIVATE_APP => MessageKind.dijaData,
    PortNum.MESH_BEACON_APP => MessageKind.beacon,
    _ => MessageKind.other,
  };
}

extension MessageKindToWire on MessageKind {
  PortNum? toWire() => switch (this) {
    MessageKind.text => PortNum.TEXT_MESSAGE_APP,
    MessageKind.position => PortNum.POSITION_APP,
    MessageKind.nodeAnnounce => PortNum.NODEINFO_APP,
    MessageKind.deliveryReport => PortNum.ROUTING_APP,
    MessageKind.radioAdmin => PortNum.ADMIN_APP,
    MessageKind.telemetry => PortNum.TELEMETRY_APP,
    MessageKind.dijaData => PortNum.PRIVATE_APP,
    MessageKind.beacon => PortNum.MESH_BEACON_APP,
    MessageKind.other => null,
  };
}
