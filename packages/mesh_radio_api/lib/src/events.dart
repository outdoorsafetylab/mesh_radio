/// What the radio hands over, as Dija's own events: the parts of a settings read, and every packet heard. The
/// implementation decodes the radio's messages into these; the app acts on
/// them and never decodes anything itself.
library;

import 'dart:typed_data';

import 'channels.dart';
import 'enums.dart';
import 'readonly.dart';
import 'sends.dart';

/// One thing the radio handed over.
sealed class RadioEvent {
  const RadioEvent();
}

/// The radio said which node it is, first thing in a settings read.
final class OwnNodeRead extends RadioEvent {
  const OwnNodeRead(this.nodeNum, {this.base});

  final int nodeNum;

  /// The implementation's record of what was read; Dija never looks
  /// inside.
  final Object? base;
}

/// The radio said what it runs and what board it is.
final class DeviceInfoRead extends RadioEvent {
  const DeviceInfoRead({
    required this.firmwareVersion,
    required this.hardware,
    this.base,
  });

  /// As it says it ("2.7.15.567b8ea").
  final String firmwareVersion;
  final RadioHardware hardware;

  /// The implementation's record of what was read; Dija never looks
  /// inside.
  final Object? base;
}

/// One entry of the radio's node list, as a settings read hands them over.
final class NodeEntryRead extends RadioEvent {
  const NodeEntryRead(this.entry);

  final NodeEntry entry;
}

/// One channel slot, as a settings read hands them over.
final class ChannelRead extends RadioEvent {
  const ChannelRead(this.slot);

  /// Read: it keeps the implementation's record ([ChannelSlot.base]).
  final ChannelSlot slot;
}

/// The parts of the settings Dija keeps, one per [SettingsSectionRead].
enum SettingsSection {
  band,
  device,
  power,
  position,
  bluetooth,
  network,

  /// The link to an internet server ([UplinkSettings]).
  uplink,

  /// How the radio alerts on a message (buzzer, light, vibration).
  messageAlerts,
}

/// One part of the settings, as a settings read hands them over. Dija
/// reads it through its own types ([RadioSettings]), made from [base] by
/// the implementation; [base] is also what a field edit starts from
/// ([SettingsEdit]).
final class SettingsSectionRead extends RadioEvent {
  const SettingsSectionRead(this.section, {required this.base});

  final SettingsSection section;

  /// The implementation's record of what was read; Dija never looks
  /// inside, and keeps it in its [SettingsRecords] (link.dart) for the
  /// implementation to read and edit.
  final Object base;
}

/// The radio's own key pair, as a settings read hands it over. Kept in
/// memory only; never logged ([RadioProtocol.redactForLog] blanks the
/// private half).
final class RadioKeysRead extends RadioEvent {
  RadioKeysRead({required List<int> privateKey, required List<int> publicKey})
    : privateKey = List.unmodifiable(privateKey),
      publicKey = List.unmodifiable(publicKey);

  /// Empty when it gave none; Dija keeps only a whole one.
  final List<int> privateKey;
  final List<int> publicKey;
}

/// The end of a settings read, with the id it was asked for by: one asked
/// for by someone else ends with another id.
final class DownloadDone extends RadioEvent {
  const DownloadDone(this.id);

  final int id;
}

/// The end of a node-records-only read ([RadioProtocol.nodeRecordsRequest]):
/// the records before it were the radio's node records, its own first.
final class NodeRecordsDone extends RadioEvent {
  const NodeRecordsDone();
}

/// The radio said it restarted.
final class RadioRebooted extends RadioEvent {
  const RadioRebooted();
}

/// A packet the radio handed over without being able to open it: none of
/// its channels' keys fit. Only who sent it and the channel's one-byte
/// hash ([ChannelHash]) are known.
final class UnreadablePacket extends RadioEvent {
  const UnreadablePacket({
    required this.from,
    required this.channelHash,
    this.heardAt,
  });

  final int from;
  final int channelHash;

  /// When our radio took it off the air, when it says.
  final DateTime? heardAt;
}

/// No hops, no signal, over the air: a path nothing was measured on.
const PacketPath unmeasuredPath = (
  viaNetwork: false,
  hops: null,
  snr: null,
  rssi: null,
);

/// What every packet heard carries, whatever it holds.
class PacketInfo {
  /// The bytes are copied and kept unmodifiable.
  PacketInfo({
    required this.from,
    this.recipient,
    this.channel = 0,
    this.id = 0,
    this.heardAt,
    this.path = unmeasuredPath,
    List<int> raw = const [],
    this.kindName = '',
  }) : raw = Uint8List.fromList(raw).asUnmodifiableView();

  /// The sending radio, by node number.
  final int from;

  /// The one radio it was for; null: everyone on the channel.
  final int? recipient;

  /// The channel slot it came on, from 0.
  final int channel;

  /// The packet's id, as its sender gave it; 0 when it gave none.
  final int id;

  /// When our radio took it off the air, when it says.
  final DateTime? heardAt;

  final PacketPath path;

  /// The whole packet as the radio handed it over: kept with a message on
  /// the phone only, for reading a detail later ([RadioProtocol.pathOfKept]).
  /// Never logged, shared or uploaded.
  final Uint8List raw;

  /// What it holds, as the radio names it: for the logs only.
  final String kindName;
}

/// A packet our radio could open: who sent it, how it came, and what it
/// holds, by its subtype.
sealed class ReceivedPacket extends RadioEvent {
  ReceivedPacket(this.info, List<int> payload)
    : payload = Uint8List.fromList(payload).asUnmodifiableView();

  final PacketInfo info;

  /// What it carries, as carried. Its own copy, which cannot be changed.
  final Uint8List payload;

  int get from => info.from;
  int? get recipient => info.recipient;
  int get channel => info.channel;
  int get id => info.id;
  DateTime? get heardAt => info.heardAt;
  PacketPath get path => info.path;

  /// For everyone on its channel, not for one radio.
  bool get toEveryone => info.recipient == null;
}

/// Read once, when first asked: content that does not decode throws there,
/// each time it is asked, as reading it always did.
class _Lazy<T> {
  _Lazy(this._read);
  _Lazy.of(T value) : _read = (() => value);

  final T Function() _read;
  T? _value;
  bool _done = false;

  T get value {
    if (!_done) {
      _value = _read();
      _done = true;
    }
    return _value as T;
  }
}

/// Words, or what is sent as words: [payload] holds them as sent (whether
/// they are words at all is the app's to tell).
final class IncomingText extends ReceivedPacket {
  IncomingText(super.info, super.payload);
}

/// Dija's own binary content ([AppData], [DirectToNode]), as sent.
final class IncomingAppData extends ReceivedPacket {
  IncomingAppData(super.info, super.payload);
}

/// A node's position broadcast.
final class IncomingPosition extends ReceivedPacket {
  IncomingPosition(PacketInfo info, PositionReport position)
    : _position = _Lazy.of(position),
      super(info, const []);

  /// What an implementation heard: [payload] read as a position when
  /// first asked, by [read].
  IncomingPosition.reading(
    super.info,
    super.payload,
    PositionReport Function() read,
  ) : _position = _Lazy(read);

  final _Lazy<PositionReport> _position;

  /// Throws, each time, when what came does not read as a position.
  PositionReport get position => _position.value;
}

/// A node introducing itself: its names and key.
final class NodeAnnounce extends ReceivedPacket {
  NodeAnnounce(PacketInfo info, NodeNames names)
    : _names = _Lazy.of(names),
      super(info, const []);

  /// As [IncomingPosition.reading].
  NodeAnnounce.reading(super.info, super.payload, NodeNames Function() read)
    : _names = _Lazy(read);

  final _Lazy<NodeNames> _names;

  /// Throws, each time, when what came does not read as one.
  NodeNames get names => _names.value;
}

/// A node's readings: battery and the like.
final class IncomingTelemetry extends ReceivedPacket {
  IncomingTelemetry(PacketInfo info, Telemetry telemetry)
    : _telemetry = _Lazy.of(telemetry),
      super(info, const []);

  /// As [IncomingPosition.reading].
  IncomingTelemetry.reading(
    super.info,
    super.payload,
    Telemetry Function() read,
  ) : _telemetry = _Lazy(read);

  final _Lazy<Telemetry> _telemetry;

  /// Throws, each time, when what came does not read as readings.
  Telemetry get telemetry => _telemetry.value;
}

/// The mesh's report on a packet sent ([DeliveryResult]).
final class IncomingDelivery extends ReceivedPacket {
  IncomingDelivery(PacketInfo info, DeliveryResult result)
    : packetId = result.packetId,
      _result = _Lazy.of(result),
      super(info, const []);

  /// As [IncomingPosition.reading]; [packetId] is known without reading
  /// the report itself.
  IncomingDelivery.reading(
    super.info,
    super.payload, {
    required this.packetId,
    required DeliveryResult Function() read,
  }) : _result = _Lazy(read);

  /// The id of the packet it reports on ([Enqueued.id]).
  final int packetId;

  final _Lazy<DeliveryResult> _result;

  /// Throws, each time, when the report does not read.
  DeliveryResult get result => _result.value;
}

/// Settings and commands between a phone and a radio: our radio answering
/// a read of one channel slot, or one radio's to another.
final class RadioReply extends ReceivedPacket {
  RadioReply(super.info, super.payload, {ChannelSlot? channelAnswer})
    : _channel = _Lazy.of(channelAnswer);

  /// As [IncomingPosition.reading].
  RadioReply.reading(super.info, super.payload, ChannelSlot? Function() read)
    : _channel = _Lazy(read);

  final _Lazy<ChannelSlot?> _channel;

  /// The slot it answers a read of, as read; null when it answers none.
  /// Throws, each time, when what came does not read.
  ChannelSlot? get channelAnswer => _channel.value;
}

/// Anything else heard: a beacon, another app's.
final class OtherPacket extends ReceivedPacket {
  OtherPacket(super.info, this.kind, super.payload);

  /// [MessageKind.beacon] or [MessageKind.other].
  final MessageKind kind;
}
