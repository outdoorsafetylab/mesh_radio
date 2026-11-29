/// For recording test/fixtures/radio_scenarios.json again:
/// this implementation's records, as the bytes the radio sends when it
/// reports them, the form the fixture keeps them in and
/// [MeshRadioProtocol.decode] reads back. Test support only, exported by
/// `testing.dart`, never by the library the app builds with.
library;

import '../convert/protocol.dart' show MeshRadioProtocol;
import '../meshtastic/channel.pb.dart' as wire;
import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/module_config.pb.dart';

Never _foreign(Object record) => throw ArgumentError.value(
  record,
  'record',
  'not a record this implementation made',
);

/// [record], a settings section's record, as the radio reports that
/// section.
List<int> sectionReport(Object record) => switch (record) {
  final Config_LoRaConfig c => FromRadio(config: Config(lora: c)),
  final Config_DeviceConfig c => FromRadio(config: Config(device: c)),
  final Config_PowerConfig c => FromRadio(config: Config(power: c)),
  final Config_PositionConfig c => FromRadio(config: Config(position: c)),
  final Config_BluetoothConfig c => FromRadio(config: Config(bluetooth: c)),
  final Config_NetworkConfig c => FromRadio(config: Config(network: c)),
  final ModuleConfig_MQTTConfig c => FromRadio(
    moduleConfig: ModuleConfig(mqtt: c),
  ),
  final ModuleConfig_ExternalNotificationConfig c => FromRadio(
    moduleConfig: ModuleConfig(externalNotification: c),
  ),
  _ => _foreign(record),
}.writeToBuffer();

/// [record], a channel slot's record, as the radio reports that slot.
List<int> slotReport(Object record) => record is wire.Channel
    ? FromRadio(channel: record).writeToBuffer()
    : _foreign(record);

/// [record], a channel's settings record, as the radio reports a slot
/// holding it.
List<int> channelReport(Object record) => record is wire.ChannelSettings
    ? FromRadio(channel: wire.Channel(settings: record)).writeToBuffer()
    : _foreign(record);
