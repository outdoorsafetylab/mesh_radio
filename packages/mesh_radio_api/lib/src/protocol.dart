/// What the app asks of the implementation: reading what the radio hands
/// over, keeping secrets out of the logs, the channel hash, reading the
/// settings as read, building what goes to the radio, and how it travels. Declared here, done
/// by the implementation; the app's startup code makes one and hands it to
/// the rest.
library;

import 'channels.dart';
import 'events.dart';
import 'link.dart';
import 'readonly.dart';
import 'sends.dart';
import 'writes.dart';

/// Which way bytes went, for [RadioProtocol.redactForLog].
enum LogDirection {
  /// Written to the radio.
  toRadio,

  /// Handed over by the radio.
  fromRadio,
}

/// The implementation's side of the protocol, as the app uses it.
abstract interface class RadioProtocol {
  /// One message the radio handed over, as Dija's event; null for one Dija
  /// does not act on. Throws when [bytes] do not decode.
  RadioEvent? decode(List<int> bytes);

  /// What the raw log may keep of [bytes] gone [direction]: the same bytes
  /// with every channel key, the radio's private key, the Wi-Fi and
  /// server passwords and the session key blanked, same length, and the
  /// words of a text to one radio blanked; public keys stay. Null when
  /// there was nothing to hide; empty when the bytes do not decode, since
  /// what they hold cannot be told.
  List<int>? redactForLog(LogDirection direction, List<int> bytes);

  /// [packet]'s content as the event log may keep it: its secrets blanked
  /// as in [redactForLog]; empty when it does not decode.
  List<int> previewForLog(ReceivedPacket packet);

  /// The one-byte hash radios give a channel ([ChannelHash]).
  int channelHash(String name, List<int> key);

  /// The path of a packet kept as [PacketInfo.raw]; null when the bytes do
  /// not read back as one.
  PacketPath? pathOfKept(List<int> raw);

  /// What the channel-share link [url] holds, its channels and band
  /// settings each with the implementation's record ([ChannelSettings.base],
  /// [BandProfile.base]). Throws [FormatException] when it is not one.
  ChannelShare readChannelShare(String url);

  /// How the band settings [got] differ from [want] in what decides
  /// whether two radios hear each other, one short line for each
  /// difference, said as the radio names things; empty when they would.
  /// Both must have been read by this implementation ([BandSettings.base]).
  List<String> frequencyDiffs(BandSettings got, BandSettings want);

  /// The band settings [write] leaves on a radio whose band settings
  /// [read] holds (null: not read, so no [ProfileBand.keep] preference
  /// carried over), with the implementation's record: what a read after
  /// the write is compared with ([frequencyDiffs]). Throws [ArgumentError]
  /// as building [write] does.
  BandSettings bandAfter(ProfileBand write, BandSettings? read);

  /// The settings [read] holds, in Dija's own types: each part null when
  /// its section was not read. Throws [ArgumentError] on a record this
  /// implementation did not make.
  RadioSettings readSettings(SettingsRecords read);

  /// [record], a section's as read, with [edit] made on it: what the radio
  /// holds once the edit is written, for a link that goes on from it before
  /// reading the radio again. [edit] must be of [record]'s section.
  Object editRecord(Object record, SettingsEdit edit);

  /// [slot] as a read of it would hand it over, with the implementation's
  /// record ([ChannelSlot.base]): a slot Dija built itself, kept as the one
  /// it writes. One read already is given back as it is.
  ChannelSlot asRead(ChannelSlot slot);

  /// Slot [index] as the radio's record of a slot never set: what a slot
  /// the last read did not report is taken to hold.
  ChannelSlot unsetSlot(int index);

  /// The message asking the radio for everything it holds (a settings
  /// read), ended by [DownloadDone] with [id]. [id] must not be one the
  /// radio gives another meaning ([isReservedDownloadId]); throws
  /// [ArgumentError] for one.
  List<int> downloadRequest(int id);

  /// Whether the radio gives [id] a meaning of its own as a settings read's
  /// id, so that [downloadRequest] cannot use it: a caller drawing ids at
  /// random draws again.
  bool isReservedDownloadId(int id);

  /// The message asking the radio to introduce itself again
  /// ([AnnounceAgain]): not a settings write, so not a packet either.
  List<int> announceAgain();

  /// The message asking the radio for its node records only, its own
  /// first, without its settings: every node record it holds now, as in a
  /// settings read, including a fix its GPS took after the last read while
  /// no channel shares position. Ended by
  /// [NodeRecordsDone]. Nothing is sent over the air and the link stays as
  /// it is. Read until nothing is left, as for [downloadRequest].
  ///
  /// Seen on the radio firmware versions Dija supports, not promised: over
  /// Bluetooth the radio drops a write that repeats the one before it byte
  /// for byte, without an answer. Two of these in a row must have another
  /// write between them, such as [keepalive].
  List<int> nodeRecordsRequest();

  /// A message asking nothing of the radio: its only answer is a record
  /// [decode] gives no event for. Makes the next write differ from the one
  /// before it (see [nodeRecordsRequest]). Not [announceAgain], which makes
  /// the radio transmit.
  List<int> keepalive();

  /// [request] as a packet with [options]' choices; its urgency is the
  /// link's queue's, not the packet's. Its id is [SendOptions.packetId],
  /// else 0 until the link gives it one.
  OutgoingPacket packet(SendRequest request, SendOptions options);

  /// [write] as the packet to Dija's own radio [radio] that carries it, a
  /// field edit made on [read] ([SettingsEdit]). Not [AnnounceAgain]
  /// ([announceAgain]). Throws [StateError] for a field edit of a section
  /// [read] lacks.
  OutgoingPacket settingsPacket(
    SettingsWrite write,
    SettingsRecords read, {
    required int radio,
  });

  /// [batch] as the packets to Dija's own radio [radio] that carry it, in
  /// order: each write of a section made on what the one before it in the
  /// batch wrote of that section, else on [read]. Throws as
  /// [settingsPacket] does, before any is built.
  List<OutgoingPacket> settingsPackets(
    SettingsBatch batch,
    SettingsRecords read, {
    required int radio,
  });

  /// The packet asking Dija's own radio [radio] what slot [index] holds,
  /// answered by a [RadioReply] with [RadioReply.channelAnswer].
  OutgoingPacket slotRead(int index, {required int radio});

  /// How the messages travel on Bluetooth and on a serial line.
  RadioTransport get transport;
}
