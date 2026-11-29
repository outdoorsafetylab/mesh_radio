/// What Dija sends over the mesh, and what it hears back about it, in
/// Dija's own shapes: the send requests, the
/// options every send takes, what queuing one gives back, the queue as
/// Dija sees it, and the delivery reports.
library;

import 'dart:typed_data';

import 'enums.dart';

/// Something to send over the mesh.
sealed class SendRequest {
  const SendRequest();
}

/// Words on the channel in [channel]'s slot, to everyone on it: a chat
/// message, a distress, the community's test command.
final class ChannelText extends SendRequest {
  const ChannelText(this.channel, this.text);

  /// The channel slot, from 0.
  final int channel;
  final String text;
}

/// Dija's own binary content (a group's, a trip's, a join's, positions in
/// Dija's own format) under the key of the channel in [channel]'s slot:
/// to everyone on it, or to the one radio [recipient].
final class AppData extends SendRequest {
  AppData(this.channel, List<int> bytes, {this.recipient})
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  /// The channel slot, from 0.
  final int channel;

  /// Its own copy, which cannot be changed.
  final Uint8List bytes;

  /// The one radio it is for, by node number; null: everyone on the
  /// channel.
  final int? recipient;
}

/// Dija's own binary content to the one radio [node], encrypted with that
/// radio's own key rather than any channel's: what a join's request,
/// welcome and proof go as.
final class DirectToNode extends SendRequest {
  DirectToNode(this.node, List<int> bytes)
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  final int node;

  /// Its own copy, which cannot be changed.
  final Uint8List bytes;
}

/// A blank position to everyone on the channel in [channel]'s slot: no
/// coordinates and no time, so a radio that hears it keeps no position
/// for this one (「請社群忘記我的位置」).
final class ClearPosition extends SendRequest {
  const ClearPosition(this.channel);

  /// The channel slot, from 0.
  final int channel;
}

/// How one packet goes out. A field left null is left unsaid in the packet,
/// which is not always the same as its default said out loud: callers give
/// exactly what they mean to say.
class SendOptions {
  const SendOptions({
    this.packetId,
    this.hops,
    this.urgent = false,
    this.upload,
    this.wantAck,
  });

  /// The packet's id, when the caller must know it before the send
  /// returns (to note it, or to wait for it); taken from the link's own
  /// source of ids. Null: the link gives it one as it queues it.
  final int? packetId;

  /// How many hops it may take; null: whatever the link gives every
  /// packet for the situation.
  final int? hops;

  /// Goes ahead of everything not urgent still waiting, behind any urgent
  /// one before it (a distress). The gap between packets stays.
  final bool urgent;

  /// Whether this one message may be uploaded to the internet by a gateway
  /// that hears it; null: nothing said. Never uploaded on a network that
  /// allows no uploads, whatever this says.
  final bool? upload;

  /// Ask for a delivery report ([DeliveryResult]); null: nothing said
  /// (none asked).
  final bool? wantAck;
}

/// Why the link would not queue a packet.
enum SendRefusal {
  /// A community network is being written to the radio: a packet on a
  /// community channel would go out under whichever channels the radio
  /// ends up with.
  networkBeingWritten,
}

/// What queuing a packet gave back: its [id], to follow it by (sent, dropped,
/// [DeliveryResult]), and why it was refused when it was. One not refused
/// may still be waiting, or already handed to the radio: the link's queue
/// says which, at any moment.
class Enqueued {
  const Enqueued(this.id, {this.refused});

  final int id;

  /// Null: queued (or, to our own radio, written).
  final SendRefusal? refused;

  bool get queued => refused == null;
}

/// A packet waiting in the link's queue, as Dija picks which to drop.
class QueuedSend {
  const QueuedSend({required this.id, required this.channel, this.recipient});

  final int id;

  /// The channel slot it goes under, from 0.
  final int channel;

  /// The one radio it is for; null: everyone on the channel.
  final int? recipient;

  bool get toEveryone => recipient == null;
}

/// Who reported a packet delivered, for a packet meant for one radio.
enum DeliveryAck {
  /// The radio it was for: it got there.
  recipient,

  /// Another radio, or our own, heard it passed on: on its way, not
  /// known to be there.
  implicit,
}

/// The mesh's report on a packet Dija sent.
class DeliveryResult {
  const DeliveryResult({
    required this.packetId,
    required this.from,
    required this.outcome,
    required this.reason,
  });

  /// The id of the packet it reports on ([Enqueued.id]).
  final int packetId;

  /// The radio that reported, by node number.
  final int from;

  final DeliveryOutcome outcome;

  /// The error as the radio names it (its own word, for the logs), the
  /// "no error" one included.
  final String reason;

  bool get ok => outcome == DeliveryOutcome.ok;

  /// For a packet meant for [recipient]: whether that radio reported it, or
  /// another did.
  DeliveryAck ackFor(int recipient) =>
      from == recipient ? DeliveryAck.recipient : DeliveryAck.implicit;
}
