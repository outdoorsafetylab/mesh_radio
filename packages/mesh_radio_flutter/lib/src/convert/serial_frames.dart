/// Hand-written, moved from the app:
/// the serial framing is the protocol's, so it is the implementation's
/// ([MeshTransport] in link.dart hands it to the app).
library;

import 'dart:typed_data';

import 'package:mesh_radio_api/mesh_radio_api.dart' show FrameReader;

/// The radio's packets over a serial line (USB), framed as the radio's
/// publicly documented client interface for serial and TCP links says:
/// two start bytes, the length as two bytes (most significant first),
/// then the packet.
/// Anything else on the line (the radio's own log text, before it hears
/// a client) is skipped. Written from the public document only.
const serialStart1 = 0x94;
const serialStart2 = 0xc3;

/// The longest packet the document allows; a longer length means the
/// framing was lost.
const serialMaxPacket = 512;

/// Bytes that wake a radio whose serial line is asleep, sent before the
/// first packet: the second start byte repeated, as the document says.
final serialWake = Uint8List.fromList(List.filled(32, serialStart2));

/// [packet] framed for the line.
Uint8List serialFrame(List<int> packet) {
  if (packet.length > serialMaxPacket) {
    throw ArgumentError('packet longer than $serialMaxPacket bytes');
  }
  return Uint8List.fromList([
    serialStart1,
    serialStart2,
    packet.length >> 8,
    packet.length & 0xff,
    ...packet,
  ]);
}

/// Cuts what comes in from the line into packets, however the bytes are
/// split between reads.
class SerialDeframer implements FrameReader {
  final _buf = BytesBuilder(copy: false);
  Uint8List _pending = Uint8List(0);

  /// The packets completed by [bytes].
  @override
  List<Uint8List> add(List<int> bytes) {
    if (bytes.isEmpty) return const [];
    _buf
      ..add(_pending)
      ..add(bytes);
    var data = _buf.takeBytes();
    final out = <Uint8List>[];
    var i = 0;
    while (true) {
      // Up to the next possible start.
      while (i < data.length && data[i] != serialStart1) {
        i++;
      }
      if (data.length - i < 4) break;
      if (data[i + 1] != serialStart2) {
        i++;
        continue;
      }
      final len = (data[i + 2] << 8) | data[i + 3];
      if (len > serialMaxPacket) {
        // Not a header after all: look again from the next byte.
        i++;
        continue;
      }
      if (data.length - i - 4 < len) break;
      out.add(Uint8List.sublistView(data, i + 4, i + 4 + len));
      i += 4 + len;
    }
    _pending = Uint8List.fromList(Uint8List.sublistView(data, i));
    return out;
  }

  /// Forget a partial packet (the line was closed or reopened).
  @override
  void reset() => _pending = Uint8List(0);
}
