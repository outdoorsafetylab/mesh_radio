/// Hand-written: what the link holds and hands over in this
/// implementation's form: the settings
/// as read, read as Dija's types; the packets the link queues; and how the
/// messages travel on Bluetooth and on a serial line.
///
/// Built exactly as the app built them before the move, field for field
/// (so the bytes stay the same).
library;

import 'dart:typed_data';

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/module_config.pb.dart';
import '../meshtastic/portnums.pbenum.dart';
import 'enums.dart';
import 'readonly.dart';
import 'sends.dart';
import 'serial_frames.dart' as serial;
import 'writes.dart';

Never _foreign(Object record) => throw ArgumentError.value(
  record,
  'record',
  'not read by this implementation',
);

T? _section<T>(SettingsRecords read, SettingsSection s) {
  final r = read[s];
  if (r == null || r is T) return r as T?;
  _foreign(r);
}

/// [read] as the sections [adminMessagesFor] edits on.
ReadSections readSectionsOf(SettingsRecords read) => ReadSections(
  band: _section(read, SettingsSection.band),
  device: _section(read, SettingsSection.device),
  power: _section(read, SettingsSection.power),
  position: _section(read, SettingsSection.position),
  bluetooth: _section(read, SettingsSection.bluetooth),
  uplink: _section(read, SettingsSection.uplink),
  alerts: _section(read, SettingsSection.messageAlerts),
);

/// Whether the radio's buzzer sounds on an incoming message, from its
/// message alerts [n] and device section [d]: null when nothing would.
bool? messageRingOf(
  ModuleConfig_ExternalNotificationConfig? n,
  Config_DeviceConfig? d,
) {
  if (n == null || d == null || !n.enabled) return null;
  final buzzer =
      n.outputBuzzer != 0 ||
      n.useI2sAsBuzzer ||
      (n.usePwm && d.buzzerGpio != 0);
  if (!buzzer) return null;
  final buzzerMode = d.buzzerMode.toDija();
  if (buzzerMode == BuzzerMode.off ||
      buzzerMode == BuzzerMode.systemSoundsOnly) {
    return null;
  }
  // Any alert on a message sounds the buzzer: the radio plays it while
  // the light or vibration alert runs, and a bell in a message counts.
  return n.alertMessageBuzzer ||
      n.alertBellBuzzer ||
      n.alertMessage ||
      n.alertBell ||
      n.alertMessageVibra ||
      n.alertBellVibra;
}

/// [read] as Dija reads it.
RadioSettings readSettingsOf(SettingsRecords read) {
  final device = _section<Config_DeviceConfig>(read, SettingsSection.device);
  final s = radioSettingsOf(
    lora: _section(read, SettingsSection.band),
    device: device,
    power: _section(read, SettingsSection.power),
    position: _section(read, SettingsSection.position),
    bluetooth: _section(read, SettingsSection.bluetooth),
    network: _section(read, SettingsSection.network),
    mqtt: _section(read, SettingsSection.uplink),
  );
  return RadioSettings(
    band: s.band,
    device: s.device,
    power: s.power,
    position: s.position,
    bluetooth: s.bluetooth,
    network: s.network,
    uplink: s.uplink,
    messageRing: messageRingOf(
      _section(read, SettingsSection.messageAlerts),
      device,
    ),
  );
}

/// [record] with [edit] made on it.
Object editRecordOf(Object record, SettingsEdit edit) => switch ((
  record,
  edit,
)) {
  (final Config_DeviceConfig r, final DeviceEdit e) => r.edited(e),
  (final Config_PowerConfig r, final PowerEdit e) => r.edited(e),
  (final Config_PositionConfig r, final PositionEdit e) => r.edited(e),
  (final Config_LoRaConfig r, final BandEdit e) => r.edited(e),
  (final Config_BluetoothConfig r, final BluetoothEdit e) => r.edited(e),
  (final ModuleConfig_MQTTConfig r, final UplinkEdit e) => r.edited(e),
  (final ModuleConfig_ExternalNotificationConfig r, final MessageAlertEdit e) =>
    r.edited(e),
  _ => throw ArgumentError.value(edit, 'edit', 'not of the record\'s section'),
};

/// A slot Dija built, as a read would hand it over; one read, as it is.
ChannelSlot asReadOf(ChannelSlot slot) =>
    slot.base == null ? slot.toWire().toDija() : slot;

/// A packet as this implementation builds it, queued by the link.
class MeshOutgoingPacket implements OutgoingPacket {
  MeshOutgoingPacket(this.packet);

  /// What goes to the radio; the link's changes are made on it.
  final MeshPacket packet;

  @override
  int get id => packet.id;

  @override
  set id(int id) => packet.id = id;

  @override
  int get channel => packet.channel;

  @override
  int? get recipient => packet.to == broadcastNode ? null : packet.to;

  @override
  int get hops => packet.hopLimit;

  @override
  set hops(int hops) => packet.hopLimit = hops;

  @override
  void forbidUpload() {
    if (packet.hasDecoded()) packet.decoded.bitfield &= ~okToUploadBit;
  }

  @override
  List<int> toRadio() => ToRadio(packet: packet).writeToBuffer();
}

/// [admin], one settings or command message's bytes, as the packet to our
/// own radio [radio] that carries it.
MeshOutgoingPacket adminPacket(
  List<int> admin, {
  required int radio,
  bool? wantResponse,
}) => MeshOutgoingPacket(
  MeshPacket(
    to: radio,
    decoded: wantResponse == null
        ? Data(portnum: _admin, payload: admin)
        : Data(portnum: _admin, wantResponse: wantResponse, payload: admin),
  ),
);

const _admin = PortNum.ADMIN_APP;

/// The Bluetooth identifiers the radio's publicly documented client
/// interface gives, and the serial framing of serial_frames.dart.
class MeshTransport implements RadioTransport {
  const MeshTransport();

  @override
  String get bluetoothService => '6ba1b218-15a8-461f-9fa8-5dcae273eafd';

  @override
  String get bluetoothToRadio => 'f75c76d2-129e-4dad-a1dd-7866124401e7';

  @override
  String get bluetoothFromRadio => '2c55e69e-4993-11ed-b878-0242ac120002';

  @override
  String get bluetoothFromNum => 'ed9da18c-a800-4f66-a670-aa7547e34453';

  @override
  Uint8List serialFrame(List<int> message) => serial.serialFrame(message);

  @override
  Uint8List get serialWake => serial.serialWake;

  @override
  FrameReader serialReader() => serial.SerialDeframer();
}
