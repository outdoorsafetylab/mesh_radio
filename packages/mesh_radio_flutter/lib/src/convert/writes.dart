/// Hand-written: turns Dija's own write requests (package:mesh_radio_api)
/// into the generated messages handed to the radio, and reads channels
/// and share links as Dija's types.
///
/// Built exactly as the app built them before the move, field for field:
/// a field set to its default still goes on the wire, so which fields are
/// set matters, not only their values (so the bytes stay the
/// same).
library;

import 'dart:convert';

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/admin.pb.dart';
import '../meshtastic/apponly.pb.dart';
import '../meshtastic/channel.pb.dart' as wire;
import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/module_config.pb.dart';
import 'enums.dart';
import 'readonly.dart';

extension ChannelSettingsToDija on wire.ChannelSettings {
  /// Kept as the base: written back, only what Dija changed differs.
  ChannelSettings toDija() => ChannelSettings.read(
    name: name,
    key: psk,
    positionPrecision: moduleSettings.positionPrecision,
    base: this,
  );
}

extension ChannelToDija on wire.Channel {
  /// Kept as the base, as [ChannelSettingsToDija.toDija].
  ChannelSlot toDija() => ChannelSlot.read(
    index: index,
    role: role.toDija(),
    settings: settings.toDija(),
    base: this,
    roleName: role.name,
  );
}

Never _foreign(Object base) =>
    throw ArgumentError.value(base, 'base', 'not read by this implementation');

extension ChannelSettingsToWire on ChannelSettings {
  /// One read or a profile's: a copy of it, with only the precision
  /// changed when Dija changed it. One Dija made: its name, key and
  /// precision.
  wire.ChannelSettings toWire() {
    final b = base;
    if (b == null) {
      return wire.ChannelSettings(
        name: name,
        psk: key,
        moduleSettings: wire.ModuleSettings(
          positionPrecision: positionPrecision,
        ),
      );
    }
    if (b is! wire.ChannelSettings) _foreign(b);
    final c = b.deepCopy();
    if (precisionChanged) {
      c.ensureModuleSettings().positionPrecision = positionPrecision;
    }
    return c;
  }
}

extension ChannelSlotToWire on ChannelSlot {
  /// One read: a copy of it, with its settings replaced only when Dija
  /// replaced them. One Dija made: the slot, its role and, unless off, its
  /// settings.
  wire.Channel toWire() {
    final b = base;
    if (b == null) {
      return role == ChannelSlotRole.off
          ? wire.Channel(index: index, role: wire.Channel_Role.DISABLED)
          : wire.Channel(
              index: index,
              role: role.toWire(),
              settings: settings.toWire(),
            );
    }
    if (b is! wire.Channel) _foreign(b);
    final c = b.deepCopy();
    if (settingsChanged) c.settings = settings.toWire();
    return c;
  }
}

/// The [ChannelHash] radios compute: the name's bytes and the key's, all
/// XORed together.
int channelHashOf(String name, List<int> key) {
  var h = 0;
  for (final b in utf8.encode(name)) {
    h ^= b;
  }
  for (final b in key) {
    h ^= b;
  }
  return h;
}

/// The request for slot [index] as the radio holds it.
AdminMessage slotReadRequest(int index) =>
    AdminMessage(getChannelRequest: index + 1);

extension BandProfileOf on Config_LoRaConfig {
  /// This band settings as a profile's, whole.
  BandProfile asProfile() => BandProfile(toDija());
}

Config_LoRaConfig _bandOf(BandSettings s) {
  final b = s.base;
  if (b is Config_LoRaConfig) return b;
  return b == null
      ? throw ArgumentError.value(s, 'band', 'not read by an implementation')
      : _foreign(b);
}

/// How the frequency settings [got] differ from [want]: what decides
/// whether two radios hear each other. The modem's own parameters count
/// only without a preset, which overrides them.
List<String> frequencyDiffsOf(Config_LoRaConfig got, Config_LoRaConfig want) =>
    [
      if (got.region != want.region) 'region ${got.region.name}',
      if (got.usePreset != want.usePreset)
        got.usePreset ? 'preset on' : 'preset off',
      if (want.usePreset && got.modemPreset != want.modemPreset)
        'preset ${got.modemPreset.name}',
      if (got.channelNum != want.channelNum) 'slot ${got.channelNum}',
      if (got.overrideFrequency != want.overrideFrequency)
        'frequency ${got.overrideFrequency}',
      if (got.frequencyOffset != want.frequencyOffset)
        'offset ${got.frequencyOffset}',
      if (!want.usePreset) ...[
        if (got.bandwidth != want.bandwidth) 'bandwidth ${got.bandwidth}',
        if (got.spreadFactor != want.spreadFactor) 'spread ${got.spreadFactor}',
        if (got.codingRate != want.codingRate) 'coding ${got.codingRate}',
      ],
    ];

/// The region's field number in the radio's band settings (`region = 7`
/// in config.proto).
const _loraRegionField = 7;

/// The region the radio calls [name] (`TW`, `JP`, ...). Throws
/// [ArgumentError] for a name it has none of, and for `UNSET`, which is
/// no region to move a band to. It goes by the generated enum names: a
/// build that leaves them out (`protobuf.omit_enum_names`) has none, and
/// every name is refused there, the empty one first.
Config_LoRaConfig_RegionCode regionCodeNamed(String name) {
  if (name.isEmpty) {
    throw ArgumentError.value(name, 'regionName', 'no region name');
  }
  for (final r in Config_LoRaConfig_RegionCode.values) {
    if (r.name == name && r != Config_LoRaConfig_RegionCode.UNSET) return r;
  }
  throw ArgumentError.value(name, 'regionName', 'no such region');
}

/// What [w] leaves on a radio whose band [read] holds, as Dija's settings
/// with this implementation's record.
BandSettings bandAfterOf(ProfileBand w, BandSettings? read) =>
    w.toWire(read == null ? null : _bandOf(read)).toDija();

/// [frequencyDiffsOf] on Dija's band settings, each read by this
/// implementation.
List<String> bandFrequencyDiffs(BandSettings got, BandSettings want) =>
    frequencyDiffsOf(_bandOf(got), _bandOf(want));

extension BandProfileToWire on BandProfile {
  /// The profile's band settings as parsed: not a copy.
  Config_LoRaConfig get wireBand =>
      base is Config_LoRaConfig ? base as Config_LoRaConfig : _foreign(base);
}

/// A channel-share link: everything after `#` is the set, base64url with
/// its padding stripped. Throws [FormatException] when it is not one.
ChannelShare channelShareFromUrl(String url) {
  var b64 = url.substring(url.indexOf('#') + 1);
  b64 += '=' * ((4 - b64.length % 4) % 4);
  final ChannelSet set;
  try {
    set = ChannelSet.fromBuffer(base64Url.decode(b64));
  } on FormatException {
    rethrow;
  } catch (e) {
    // Decodes as base64 but not as a channel set (cut short, say): the
    // same promise as any other unreadable link.
    throw FormatException('not a channel-share link: $e');
  }
  return ChannelShare([
    for (final c in set.settings) c.toDija(),
  ], set.loraConfig.asProfile());
}

/// The settings sections as read from the radio: the base each field edit
/// starts from. A section not read cannot be edited (written from
/// nothing, it would reset the rest of it).
class ReadSections {
  const ReadSections({
    this.band,
    this.device,
    this.power,
    this.position,
    this.bluetooth,
    this.uplink,
    this.alerts,
  });

  final Config_LoRaConfig? band;
  final Config_DeviceConfig? device;
  final Config_PowerConfig? power;
  final Config_PositionConfig? position;
  final Config_BluetoothConfig? bluetooth;
  final ModuleConfig_MQTTConfig? uplink;
  final ModuleConfig_ExternalNotificationConfig? alerts;
}

T _read<T>(T? section, String name) =>
    section ?? (throw StateError('$name settings not read: nothing to edit'));

extension DeviceEdited on Config_DeviceConfig {
  Config_DeviceConfig edited(DeviceEdit e) {
    final d = deepCopy();
    if (e.role case final r?) {
      d.role = r.toWire() ?? (throw ArgumentError.value(r, 'role'));
    }
    if (e.timeZone case final tz?) d.tzdef = tz;
    return d;
  }
}

extension PowerEdited on Config_PowerConfig {
  Config_PowerConfig edited(PowerEdit e) {
    final p = deepCopy();
    if (e.powerSaving case final on?) p.isPowerSaving = on;
    return p;
  }
}

final _fixTime = Config_PositionConfig_PositionFlags.TIMESTAMP.value;

/// What a factory reset sets: altitude, its sea-level form, speed,
/// heading, dilution, satellites.
final _factoryFlags = [
  Config_PositionConfig_PositionFlags.ALTITUDE,
  Config_PositionConfig_PositionFlags.ALTITUDE_MSL,
  Config_PositionConfig_PositionFlags.SPEED,
  Config_PositionConfig_PositionFlags.HEADING,
  Config_PositionConfig_PositionFlags.DOP,
  Config_PositionConfig_PositionFlags.SATINVIEW,
].fold(0, (a, f) => a | f.value);

extension PositionEdited on Config_PositionConfig {
  Config_PositionConfig edited(PositionEdit e) {
    final p = deepCopy();
    if (e.broadcastSecs case final s?) p.positionBroadcastSecs = s;
    if (e.gpsUpdateSecs case final s?) p.gpsUpdateInterval = s;
    if (e.sendsFixTime case final on?) {
      final flags = positionFlags;
      p.positionFlags = on
          ? (flags == 0 ? _factoryFlags : flags) | _fixTime
          : flags & ~_fixTime;
    }
    if (e.fixedPosition case final on?) p.fixedPosition = on;
    if (e.gpsMode case final m?) p.gpsMode = m.toWire();
    return p;
  }
}

extension BandEdited on Config_LoRaConfig {
  Config_LoRaConfig edited(BandEdit e) {
    final l = deepCopy();
    if (e.uploadConsent case final on?) l.configOkToMqtt = on;
    if (e.hops case final h?) l.hopLimit = h;
    return l;
  }
}

extension BluetoothEdited on Config_BluetoothConfig {
  Config_BluetoothConfig edited(BluetoothEdit e) {
    final b = deepCopy();
    if (e.pairing case final m?) b.mode = m.toWire();
    if (e.fixedPin case final pin?) b.fixedPin = pin;
    return b;
  }
}

extension UplinkEdited on ModuleConfig_MQTTConfig {
  ModuleConfig_MQTTConfig edited(UplinkEdit e) {
    final m = deepCopy();
    if (e.enabled case final on?) m.enabled = on;
    return m;
  }
}

extension MessageAlertEdited on ModuleConfig_ExternalNotificationConfig {
  ModuleConfig_ExternalNotificationConfig edited(MessageAlertEdit e) {
    final n = deepCopy();
    if (e.messageBuzzer case final on?) n.alertMessageBuzzer = on;
    if (e.bellBuzzer case final on?) n.alertBellBuzzer = on;
    if (e.messageLight case final on?) n.alertMessage = on;
    if (e.bellLight case final on?) n.alertBell = on;
    if (e.messageVibration case final on?) n.alertMessageVibra = on;
    if (e.bellVibration case final on?) n.alertBellVibra = on;
    return n;
  }
}

extension ProfileBandToWire on ProfileBand {
  /// The profile's band settings, then Dija's hops and consent, then the
  /// radio's own value of each kept preference ([read]: the radio's band
  /// settings; none read, none kept).
  Config_LoRaConfig toWire(Config_LoRaConfig? read) {
    final l = profile.wireBand.deepCopy();
    if (uploadConsent case final on?) l.configOkToMqtt = on;
    if (hops case final h?) l.hopLimit = h;
    if (regionName case final name?) {
      l.region = regionCodeNamed(name);
      // A region this protocol version does not know rides along unread;
      // left in, a receiver that knows it would take it over the one set.
      // By number: a build may leave the field names out.
      l.unknownFields.clearField(_loraRegionField);
    }
    if (txPower case final p?) l.txPower = p;
    if (read != null) {
      for (final k in keep) {
        switch (k) {
          case KeptPreference.ignoreNetworkMessages:
            l.ignoreMqtt = read.ignoreMqtt;
        }
      }
    }
    return l;
  }
}

String _nodeId(int node) => '!${node.toRadixString(16).padLeft(8, '0')}';

/// [w] as the one message that carries it, field edits made on [read].
AdminMessage adminMessageFor(
  SettingsWrite w, [
  ReadSections read = const ReadSections(),
]) => switch (w) {
  DeviceEdit() => AdminMessage(
    setConfig: Config(device: _read(read.device, 'device').edited(w)),
  ),
  PowerEdit() => AdminMessage(
    setConfig: Config(power: _read(read.power, 'power').edited(w)),
  ),
  PositionEdit() => AdminMessage(
    setConfig: Config(position: _read(read.position, 'position').edited(w)),
  ),
  BandEdit() => AdminMessage(
    setConfig: Config(lora: _read(read.band, 'band').edited(w)),
  ),
  BluetoothEdit() => AdminMessage(
    setConfig: Config(bluetooth: _read(read.bluetooth, 'bluetooth').edited(w)),
  ),
  UplinkEdit() => AdminMessage(
    setModuleConfig: ModuleConfig(mqtt: _read(read.uplink, 'uplink').edited(w)),
  ),
  MessageAlertEdit() => AdminMessage(
    setModuleConfig: ModuleConfig(
      externalNotification: _read(read.alerts, 'alert').edited(w),
    ),
  ),
  ChannelWrite(:final slot) => AdminMessage(setChannel: slot.toWire()),
  ProfileBand() => AdminMessage(setConfig: Config(lora: w.toWire(read.band))),
  RenameRadio(:final longName, :final shortName) => AdminMessage(
    setOwner: User(longName: longName, shortName: shortName),
  ),
  ClearHeldPosition() => AdminMessage(removeFixedPosition: true),
  AddContact() => AdminMessage(
    addContact: SharedContact(
      nodeNum: w.node,
      user: User(
        id: _nodeId(w.node),
        longName: w.longName,
        shortName: w.shortName,
        publicKey: w.key,
      ),
    ),
  ),
  RemoveFavourite(:final node) => AdminMessage(removeFavoriteNode: node),
  ShutDown(:final after) => AdminMessage(shutdownSeconds: after.inSeconds),
  SetClock(:final time) => AdminMessage(
    setTimeOnly: time.millisecondsSinceEpoch ~/ 1000,
  ),
  AnnounceAgain() => throw ArgumentError.value(
    w,
    'write',
    'not an admin message: see announceAgainMessage',
  ),
};

/// [b] as the messages that carry it, in order: opened and committed
/// around it when its writes go together. Each write of a section is made
/// on what the one before it in the batch wrote of that section, else on
/// [read]: two edits of one section both hold, the later one not undoing
/// the earlier.
List<AdminMessage> adminMessagesFor(
  SettingsBatch b, [
  ReadSections read = const ReadSections(),
]) {
  var base = read;
  final out = [if (b.together) AdminMessage(beginEditSettings: true)];
  for (final w in b.writes) {
    final m = adminMessageFor(w, base);
    base = base._after(m);
    out.add(m);
  }
  if (b.together) out.add(AdminMessage(commitEditSettings: true));
  return out;
}

extension on ReadSections {
  /// These sections, with whatever [m] writes in place of each.
  ReadSections _after(AdminMessage m) {
    final c = m.hasSetConfig() ? m.setConfig : null;
    final mod = m.hasSetModuleConfig() ? m.setModuleConfig : null;
    return ReadSections(
      band: c != null && c.hasLora() ? c.lora : band,
      device: c != null && c.hasDevice() ? c.device : device,
      power: c != null && c.hasPower() ? c.power : power,
      position: c != null && c.hasPosition() ? c.position : position,
      bluetooth: c != null && c.hasBluetooth() ? c.bluetooth : bluetooth,
      uplink: mod != null && mod.hasMqtt() ? mod.mqtt : uplink,
      alerts: mod != null && mod.hasExternalNotification()
          ? mod.externalNotification
          : alerts,
    );
  }
}

/// [AnnounceAgain] as it goes to the radio: not an admin message, a
/// message straight to the radio on the link.
ToRadio announceAgainMessage() => ToRadio(heartbeat: Heartbeat(nonce: 1));

/// The download id the radio reserves for its node records only, its own
/// first, with no settings: [nodeRecordsRequestMessage], ended by
/// [NodeRecordsDone].
const nodeRecordsOnlyId = 69421;

/// Download ids the radio reads as a request of its own rather than a
/// settings read: [nodeRecordsOnlyId], and one for everything but the node
/// records.
const reservedDownloadIds = {69420, nodeRecordsOnlyId};

/// A download of the node records only ([nodeRecordsOnlyId]).
ToRadio nodeRecordsRequestMessage() => ToRadio(wantConfigId: nodeRecordsOnlyId);

/// An empty heartbeat: the radio answers with a queue record that decoding
/// gives no event for. Not [announceAgainMessage]'s, whose value makes it transmit.
ToRadio keepaliveMessage() => ToRadio(heartbeat: Heartbeat());
