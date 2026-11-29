/// What the link to the radio holds and hands over in the
/// implementation's own form, which Dija keeps and passes back without
/// looking inside: the settings as
/// read, the packets waiting for the air, and how the messages travel on
/// Bluetooth and on a serial line.
library;

import 'dart:typed_data';

import 'events.dart';

/// The settings sections as read from the radio, each as the
/// implementation's record ([SettingsSectionRead.base]): what a field
/// edit starts from ([SettingsEdit]), and what Dija reads them through
/// (`RadioProtocol.readSettings`). Dija never looks inside a record.
class SettingsRecords {
  /// [records] by section; a section given null is left out, as not read.
  SettingsRecords([Map<SettingsSection, Object?> records = const {}])
    : _records = Map.unmodifiable({
        for (final MapEntry(:key, :value) in records.entries) key: ?value,
      });

  final Map<SettingsSection, Object> _records;

  /// [section]'s record; null when it was not read.
  Object? operator [](SettingsSection section) => _records[section];

  /// [section] was read.
  bool has(SettingsSection section) => _records.containsKey(section);

  /// The sections read.
  Iterable<SettingsSection> get sections => _records.keys;
}

/// A packet the implementation built for the radio ([SendRequest], a
/// settings write, a read of a slot), as the link queues and hands it
/// over. Dija reads only what it queues by, and makes the few changes the
/// link has always made before handing it over; everything else is the
/// implementation's.
abstract interface class OutgoingPacket {
  /// Its id; 0 until it is given one.
  int get id;
  set id(int id);

  /// The channel slot it goes under, from 0.
  int get channel;

  /// The one radio it is for; null: everyone on the channel.
  int? get recipient;

  /// How many hops it may take; 0 while it names none.
  int get hops;
  set hops(int hops);

  /// No gateway that hears it may upload it, whatever it said before: on a
  /// network that allows no uploads.
  void forbidUpload();

  /// The bytes of the message that hands it to the radio.
  List<int> toRadio();
}

/// Cuts what comes in on a serial line into the radio's messages, however
/// the bytes are split between reads.
abstract interface class FrameReader {
  /// The messages completed by [bytes].
  List<Uint8List> add(List<int> bytes);

  /// Forget a partial message (the line was closed or reopened).
  void reset();
}

/// How the radio's messages travel on each kind of link: declared here,
/// given by the implementation (the identifiers and the framing are the
/// protocol's, not Dija's).
abstract interface class RadioTransport {
  /// The Bluetooth service a radio offers, which a scan looks for.
  String get bluetoothService;

  /// The characteristic messages to the radio are written to.
  String get bluetoothToRadio;

  /// The characteristic messages from the radio are read from, one each
  /// read, until it gives an empty one.
  String get bluetoothFromRadio;

  /// The characteristic that tells there is something to read.
  String get bluetoothFromNum;

  /// [message] framed for a serial line. Throws [ArgumentError] when it is
  /// longer than a frame holds.
  Uint8List serialFrame(List<int> message);

  /// What wakes a radio whose serial side is asleep, written before the
  /// first message.
  Uint8List get serialWake;

  /// A reader for what comes in on a serial line.
  FrameReader serialReader();
}
