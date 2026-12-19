/// Hand-written: this implementation of Dija's [RadioProtocol]. The app's startup code makes the one instance and
/// hands it to the rest.
library;

import 'package:mesh_radio_api/mesh_radio_api.dart';

import '../meshtastic/channel.pb.dart' as wire;
import '../meshtastic/mesh.pb.dart';
import 'events.dart';
import 'link.dart';
import 'log_redact.dart' as redact;
import 'readonly.dart';
import 'sends.dart';
import 'writes.dart';

class MeshRadioProtocol implements RadioProtocol {
  const MeshRadioProtocol();

  @override
  RadioEvent? decode(List<int> bytes) => radioEventFromBytes(bytes);

  @override
  List<int>? redactForLog(LogDirection direction, List<int> bytes) =>
      redact.redactForLog(direction, bytes);

  @override
  List<int> previewForLog(ReceivedPacket packet) =>
      redact.previewForLog(packet);

  @override
  int channelHash(String name, List<int> key) => channelHashOf(name, key);

  @override
  PacketPath? pathOfKept(List<int> raw) => packetPathFromBytes(raw);

  @override
  ChannelShare readChannelShare(String url) => channelShareFromUrl(url);

  @override
  List<String> frequencyDiffs(BandSettings got, BandSettings want) =>
      bandFrequencyDiffs(got, want);

  @override
  BandSettings bandAfter(ProfileBand write, BandSettings? read) =>
      bandAfterOf(write, read);

  @override
  RadioSettings readSettings(SettingsRecords read) => readSettingsOf(read);

  @override
  Object editRecord(Object record, SettingsEdit edit) =>
      editRecordOf(record, edit);

  @override
  ChannelSlot asRead(ChannelSlot slot) => asReadOf(slot);

  @override
  ChannelSlot unsetSlot(int index) => wire.Channel(index: index).toDija();

  @override
  List<int> downloadRequest(int id) {
    if (isReservedDownloadId(id)) {
      throw ArgumentError.value(id, 'id', 'reserved by the radio');
    }
    return ToRadio(wantConfigId: id).writeToBuffer();
  }

  @override
  bool isReservedDownloadId(int id) => reservedDownloadIds.contains(id);

  @override
  List<int> announceAgain() => announceAgainMessage().writeToBuffer();

  @override
  List<int> nodeRecordsRequest() => nodeRecordsRequestMessage().writeToBuffer();

  @override
  List<int> keepalive() => keepaliveMessage().writeToBuffer();

  @override
  OutgoingPacket packet(SendRequest request, SendOptions options) =>
      MeshOutgoingPacket(packetFor(request, options));

  @override
  OutgoingPacket settingsPacket(
    SettingsWrite write,
    SettingsRecords read, {
    required int radio,
  }) => adminPacket(
    adminMessageFor(write, readSectionsOf(read)).writeToBuffer(),
    radio: radio,
  );

  @override
  List<OutgoingPacket> settingsPackets(
    SettingsBatch batch,
    SettingsRecords read, {
    required int radio,
  }) => [
    for (final a in adminMessagesFor(batch, readSectionsOf(read)))
      adminPacket(a.writeToBuffer(), radio: radio),
  ];

  @override
  OutgoingPacket slotRead(int index, {required int radio}) => adminPacket(
    slotReadRequest(index).writeToBuffer(),
    radio: radio,
    wantResponse: true,
  );

  @override
  RadioTransport get transport => const MeshTransport();
}
