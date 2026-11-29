/// Hand-written: turns Dija's own send requests (package:mesh_radio_api)
/// into the packets handed to the radio, and the radio's delivery reports
/// into Dija's.
///
/// Built exactly as the app built them before the move, field for field:
/// an option left null leaves its field unset, and one given sets it even
/// to its default, which still goes on the wire (so the bytes stay
/// the same).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/mesh.pb.dart';
import '../meshtastic/portnums.pbenum.dart';
import 'enums.dart';

/// The address of everyone on a channel.
const broadcastNode = 0xffffffff;

/// The bit of a packet's bitfield that lets a gateway upload it.
const okToUploadBit = 1;

/// [r] as the packet that carries it, with [o]'s choices; urgency is the
/// queue's, not the packet's. The packet holds its own copy of the bytes:
/// nothing done to [r] afterwards reaches it.
MeshPacket packetFor(SendRequest r, [SendOptions o = const SendOptions()]) {
  final bitfield = switch (o.upload) {
    null => null,
    true => okToUploadBit,
    false => 0,
  };
  return switch (r) {
    ChannelText(:final channel, :final text) => MeshPacket(
      id: o.packetId,
      to: broadcastNode,
      channel: channel,
      hopLimit: o.hops,
      wantAck: o.wantAck,
      decoded: Data(
        portnum: PortNum.TEXT_MESSAGE_APP,
        payload: utf8.encode(text),
        bitfield: bitfield,
      ),
    ),
    AppData(:final channel, :final bytes, :final recipient) => MeshPacket(
      id: o.packetId,
      to: recipient ?? broadcastNode,
      channel: channel,
      hopLimit: o.hops,
      wantAck: o.wantAck,
      decoded: Data(
        portnum: PortNum.PRIVATE_APP,
        payload: Uint8List.fromList(bytes),
        bitfield: bitfield,
      ),
    ),
    DirectToNode(:final node, :final bytes) => MeshPacket(
      id: o.packetId,
      to: node,
      hopLimit: o.hops,
      wantAck: o.wantAck,
      pkiEncrypted: true,
      decoded: Data(
        portnum: PortNum.PRIVATE_APP,
        payload: Uint8List.fromList(bytes),
        bitfield: bitfield,
      ),
    ),
    ClearPosition(:final channel) => MeshPacket(
      id: o.packetId,
      to: broadcastNode,
      channel: channel,
      hopLimit: o.hops,
      wantAck: o.wantAck,
      decoded: Data(
        portnum: PortNum.POSITION_APP,
        // Every field left out: no coordinates, and no time, which would
        // only renew the position it is to take away.
        payload: Position().writeToBuffer(),
        bitfield: bitfield,
      ),
    ),
  };
}

extension QueuedSendOf on MeshPacket {
  /// This packet waiting in the queue, as Dija picks which to drop.
  QueuedSend toQueued() => QueuedSend(
    id: id,
    channel: channel,
    recipient: to == broadcastNode ? null : to,
  );
}

extension DeliveryResultOf on MeshPacket {
  /// The delivery report this packet carries, or null when it carries
  /// none. Throws, as decoding does, on a report that does not parse.
  DeliveryResult? toDeliveryResult() {
    if (!hasDecoded() ||
        decoded.portnum.toDija() != MessageKind.deliveryReport) {
      return null;
    }
    final error = Routing.fromBuffer(decoded.payload).errorReason;
    return DeliveryResult(
      packetId: decoded.requestId,
      from: from,
      outcome: error.toDija(),
      reason: error.name,
    );
  }
}
