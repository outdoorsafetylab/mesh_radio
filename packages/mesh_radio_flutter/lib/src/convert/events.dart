/// Hand-written: reads what the radio hands over (generated messages) as
/// Dija's own events (package:mesh_radio_api).
///
/// What was decoded where the app handled the radio's messages before the
/// move, decoded the same way: the content of a packet (a position, a
/// report, a node's names) is read only when the app first asks for it, so
/// one that does not decode throws where it always did.
library;

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/admin.pb.dart';
import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/module_config.pb.dart';
import 'enums.dart';
import 'readonly.dart';
import 'sends.dart';
import 'writes.dart';

DateTime? _epoch(int s) =>
    s != 0 ? DateTime.fromMillisecondsSinceEpoch(s * 1000) : null;

/// [bytes], one message the radio handed over, as Dija's event; null for
/// one Dija does not act on. Throws when they do not decode.
RadioEvent? radioEventFromBytes(List<int> bytes) =>
    radioEventOf(FromRadio.fromBuffer(bytes));

/// [m] as Dija's event; null for one Dija does not act on.
RadioEvent? radioEventOf(FromRadio m) => switch (m.whichPayloadVariant()) {
  FromRadio_PayloadVariant.myInfo => OwnNodeRead(
    m.myInfo.myNodeNum,
    base: m.myInfo,
  ),
  FromRadio_PayloadVariant.metadata => DeviceInfoRead(
    firmwareVersion: m.metadata.firmwareVersion,
    hardware: m.metadata.hwModel.toDija(),
    base: m.metadata,
  ),
  FromRadio_PayloadVariant.nodeInfo => NodeEntryRead(m.nodeInfo.toDija()),
  FromRadio_PayloadVariant.channel => ChannelRead(m.channel.toDija()),
  FromRadio_PayloadVariant.config => _configEvent(m.config),
  FromRadio_PayloadVariant.moduleConfig => _moduleEvent(m.moduleConfig),
  FromRadio_PayloadVariant.configCompleteId =>
    m.configCompleteId == nodeRecordsOnlyId
        ? const NodeRecordsDone()
        : DownloadDone(m.configCompleteId),
  FromRadio_PayloadVariant.packet => packetEventOf(m.packet),
  FromRadio_PayloadVariant.rebooted => const RadioRebooted(),
  _ => null,
};

RadioEvent? _configEvent(Config c) {
  SettingsSectionRead read(SettingsSection s, Object base) =>
      SettingsSectionRead(s, base: base);
  if (c.hasLora()) return read(SettingsSection.band, c.lora);
  if (c.hasDevice()) return read(SettingsSection.device, c.device);
  if (c.hasPower()) return read(SettingsSection.power, c.power);
  if (c.hasPosition()) return read(SettingsSection.position, c.position);
  if (c.hasBluetooth()) return read(SettingsSection.bluetooth, c.bluetooth);
  if (c.hasNetwork()) return read(SettingsSection.network, c.network);
  if (c.hasSecurity()) {
    return RadioKeysRead(
      privateKey: c.security.privateKey,
      publicKey: c.security.publicKey,
    );
  }
  return null;
}

RadioEvent? _moduleEvent(ModuleConfig c) {
  if (c.hasMqtt()) {
    return SettingsSectionRead(SettingsSection.uplink, base: c.mqtt);
  }
  if (c.hasExternalNotification()) {
    return SettingsSectionRead(
      SettingsSection.messageAlerts,
      base: c.externalNotification,
    );
  }
  return null;
}

/// [p], a packet the radio handed over, as Dija's event: one it could not
/// open, or one it did, by what it holds.
RadioEvent packetEventOf(MeshPacket p) {
  final heardAt = _epoch(p.rxTime);
  if (p.whichPayloadVariant() != MeshPacket_PayloadVariant.decoded) {
    return UnreadablePacket(
      from: p.from,
      channelHash: p.channel,
      heardAt: heardAt,
    );
  }
  final d = p.decoded;
  final info = PacketInfo(
    from: p.from,
    recipient: p.to == broadcastNode ? null : p.to,
    channel: p.channel,
    id: p.id,
    heardAt: heardAt,
    path: p.toPacketPath(),
    raw: p.writeToBuffer(),
    kindName: d.portnum.name,
  );
  final payload = d.payload;
  return switch (d.portnum.toDija()) {
    MessageKind.text => IncomingText(info, payload),
    MessageKind.dijaData => IncomingAppData(info, payload),
    MessageKind.position => IncomingPosition.reading(
      info,
      payload,
      () => positionReportFromBytes(payload),
    ),
    MessageKind.nodeAnnounce => NodeAnnounce.reading(
      info,
      payload,
      () => User.fromBuffer(payload).toDija(),
    ),
    MessageKind.telemetry => IncomingTelemetry.reading(
      info,
      payload,
      () => telemetryFromBytes(payload),
    ),
    MessageKind.deliveryReport => IncomingDelivery.reading(
      info,
      payload,
      packetId: d.requestId,
      read: () => p.toDeliveryResult()!,
    ),
    MessageKind.radioAdmin => RadioReply.reading(info, payload, () {
      final a = AdminMessage.fromBuffer(payload);
      return a.hasGetChannelResponse() ? a.getChannelResponse.toDija() : null;
    }),
    final k => OtherPacket(info, k, payload),
  };
}
