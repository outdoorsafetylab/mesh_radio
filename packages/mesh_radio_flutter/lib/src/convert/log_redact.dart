/// Hand-written: keeps keys, passwords and private words out of the logs
///. Moved from the app,
/// unchanged: the app asks through RadioProtocol.redactForLog and
/// RadioProtocol.previewForLog, and never decodes anything itself.
library;

import 'package:mesh_radio_api/mesh_radio_api.dart'
    show
        IncomingText,
        LogDirection,
        MessageKind,
        OtherPacket,
        RadioReply,
        ReceivedPacket;
import 'package:protobuf/protobuf.dart';

import '../meshtastic/admin.pb.dart';
import '../meshtastic/channel.pb.dart';
import '../meshtastic/config.pb.dart';
import '../meshtastic/mesh.pb.dart';
import '../meshtastic/mesh_beacon.pb.dart';
import '../meshtastic/module_config.pb.dart';
import '../meshtastic/portnums.pbenum.dart';

/// What the raw log may keep of a packet: the same bytes with every
/// channel key, the radio's private key, the Wi-Fi and MQTT passwords and
/// the admin session key zeroed, same length, so the log still decodes
/// and says how long each was. Found by type wherever they sit, payloads
/// that hold settings included. Null when there was nothing to hide; empty
/// when the bytes do not decode, since what they hold cannot be told.
/// Public keys stay: they are meant to be seen.
List<int>? redactToRadio(List<int> bytes) =>
    _redact(bytes, () => ToRadio.fromBuffer(bytes));

/// [redactToRadio] for what the radio sends.
List<int>? redactFromRadio(List<int> bytes) =>
    _redact(bytes, () => FromRadio.fromBuffer(bytes));

/// [redactToRadio] or [redactFromRadio], by [direction].
List<int>? redactForLog(LogDirection direction, List<int> bytes) =>
    switch (direction) {
      LogDirection.toRadio => redactToRadio(bytes),
      LogDirection.fromRadio => redactFromRadio(bytes),
    };

/// [p]'s content as the event log may keep it, as [payloadForLog] keeps a
/// packet's: settings and commands, and a beacon, have their secrets
/// blanked; a text to one radio is blanked whole, same length; anything
/// else holds none and is kept as it is.
List<int> previewForLog(ReceivedPacket p) {
  // A text to one radio: how long, never its words, as
  // [redactFromRadio] keeps it.
  if (p is IncomingText && !p.toEveryone) return _zeros(p.payload);
  final port = switch (p) {
    RadioReply() => PortNum.ADMIN_APP,
    OtherPacket(kind: MessageKind.beacon) => PortNum.MESH_BEACON_APP,
    _ => null,
  };
  if (port == null) return p.payload;
  return payloadForLog(Data(portnum: port, payload: p.payload));
}

/// A packet's payload as the event log may keep it ([redactToRadio]).
List<int> payloadForLog(Data d) {
  try {
    final copy = d.deepCopy();
    return _walk(copy) ? copy.payload : d.payload;
  } catch (_) {
    return const [];
  }
}

List<int>? _redact(List<int> bytes, GeneratedMessage Function() decode) {
  try {
    final m = decode();
    return _walk(m) ? m.writeToBuffer() : null;
  } catch (_) {
    return const [];
  }
}

/// Zero the secrets in [m] and in everything it holds; true when any.
bool _walk(GeneratedMessage m) {
  var hid = false;
  switch (m) {
    case ChannelSettings() when m.psk.isNotEmpty:
      m.psk = _zeros(m.psk);
      hid = true;
    case Config_SecurityConfig() when m.privateKey.isNotEmpty:
      m.privateKey = _zeros(m.privateKey);
      hid = true;
    case Config_NetworkConfig() when m.wifiPsk.isNotEmpty:
      m.wifiPsk = _stars(m.wifiPsk);
      hid = true;
    case ModuleConfig_MQTTConfig() when m.password.isNotEmpty:
      m.password = _stars(m.password);
      hid = true;
    case AdminMessage() when m.sessionPasskey.isNotEmpty:
      m.sessionPasskey = _zeros(m.sessionPasskey);
      hid = true;
    // A text to one radio, not to everyone: its words are the
    // two people's, not shown on any screen of Dija's; only how long.
    case MeshPacket()
        when m.to != broadcastNum &&
            m.hasDecoded() &&
            m.decoded.portnum == PortNum.TEXT_MESSAGE_APP &&
            m.decoded.payload.isNotEmpty:
      m.decoded.payload = _zeros(m.decoded.payload);
      hid = true;
    case Data():
      final inner = switch (m.portnum) {
        PortNum.ADMIN_APP => AdminMessage.fromBuffer(m.payload),
        PortNum.MESH_BEACON_APP => MeshBeacon.fromBuffer(m.payload),
        _ => null,
      };
      if (inner != null && _walk(inner)) {
        m.payload = inner.writeToBuffer();
        hid = true;
      }
  }
  for (final f in m.info_.fieldInfo.values) {
    if (!f.isRepeated && !f.isMapField && !m.hasField(f.tagNumber)) continue;
    final v = m.getField(f.tagNumber);
    final held = v is Map ? v.values : (v is List ? v : [v]);
    for (final e in held) {
      if (e is GeneratedMessage) hid |= _walk(e);
    }
  }
  return hid;
}

List<int> _zeros(List<int> b) => List.filled(b.length, 0);

/// Who a packet to everyone is to.
const broadcastNum = 0xffffffff;

String _stars(String s) => '*' * s.length;
