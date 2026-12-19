/// What Dija reads from a radio, in Dija's own shapes: immutable values, made by the implementation from what the
/// radio reports. Only what Dija looks at today.
library;

import 'enums.dart';

/// A position as a radio reports it: a node's broadcast, or an entry it
/// holds.
class PositionReport {
  const PositionReport({
    this.hasLocation = false,
    this.lat = 0,
    this.lon = 0,
    this.altitude,
    this.fixTime,
    this.sentTime,
    this.precisionBits = 0,
    this.fullPrecision = true,
    this.source = PositionSource.unknown,
    this.sourceName = '',
  });

  /// Whether it carries a latitude at all; one at 0, 0 still counts here.
  final bool hasLocation;

  /// Degrees; 0 when it carries none.
  final double lat;
  final double lon;

  /// Metres, when it says.
  final int? altitude;

  /// When the GPS fix was taken, when it says.
  final DateTime? fixTime;

  /// When it went out, when it says.
  final DateTime? sentTime;

  /// How many bits of it were kept: fewer is coarser.
  final int precisionBits;

  /// Kept whole: the exact spot, not one cut on purpose. The
  /// implementation says, from [precisionBits] and what the radio's
  /// numbers mean.
  final bool fullPrecision;

  final PositionSource source;

  /// Where it came from as the radio names it, for the logs only: Dija
  /// goes by [source].
  final String sourceName;

  /// A latitude, and not both at 0: somewhere.
  bool get hasCoordinates => hasLocation && (lat != 0 || lon != 0);

  /// The fix time, else when it went out; null with neither.
  DateTime? get fixOrSentTime => fixTime ?? sentTime;
}

/// Battery and other readings a node sends.
class Telemetry {
  const Telemetry({this.battery});

  /// Percent; over 100 is on external power. Null when it does not say.
  final int? battery;
}

/// How a received packet reached this radio. A record so a path kept with
/// a message compares by value.
///
/// `viaNetwork`: from the internet, not over the air. `hops`: relays on
/// the way, when the radio counted. `snr` (dB) and `rssi` (dBm): the
/// signal, when the radio measured one.
typedef PacketPath = ({bool viaNetwork, int? hops, double? snr, int? rssi});

/// A node's names and key, as it introduced itself.
class NodeNames {
  /// The key is copied and kept unmodifiable: a snapshot, never a view of
  /// the caller's list.
  NodeNames({
    required this.longName,
    required this.shortName,
    List<int>? publicKey,
  }) : publicKey = publicKey == null ? null : List.unmodifiable(publicKey);

  /// As it gave them; empty when it gave none.
  final String longName;
  final String shortName;

  /// Null when it gave none.
  final List<int>? publicKey;
}

/// One entry of the node list the radio keeps and hands over when read.
class NodeEntry {
  const NodeEntry({
    required this.num,
    this.favorite = false,
    this.names,
    this.position,
    this.positionViaNetwork = false,
    this.lastHeard,
    this.battery,
    this.snr,
    this.hopsAway,
  });

  /// The node's number.
  final int num;

  /// The radio keeps it as a favourite (never evicted).
  final bool favorite;

  /// Null when the radio holds none for it.
  final NodeNames? names;

  /// The last position the radio holds for it, from whenever; null when
  /// it holds none.
  final PositionReport? position;

  /// That position came in from the internet, not over the air.
  final bool positionViaNetwork;

  /// When the radio last heard it, when it says.
  final DateTime? lastHeard;

  /// Battery percent, when the radio holds one; over 100 is on external
  /// power.
  final int? battery;

  /// The signal it was last heard with (dB), when the radio says.
  final double? snr;

  /// How many relays away it is, when the radio says.
  final int? hopsAway;
}

/// Boards Dija calls by a name of its own.
enum RadioModel {
  heltecV3,
  heltecV4,
  heltecT114,
  heltecWirelessTracker,

  /// What boards built to that design say too.
  rak4631,
  t1000e,
  wioTrackerL1,
  xiaoNrf52,
  tEcho,
  tBeam,
  stationG2,

  /// A GAT562 on its maker's own firmware, which says a number held for
  /// another maker.
  gat562MakerFirmware,
}

/// What a radio says it is.
class RadioHardware {
  const RadioHardware({this.model, this.reportedName});

  /// One Dija has a name for; null otherwise.
  final RadioModel? model;

  /// The board's name as the radio reports it, in words ("Station G3"):
  /// for one not in [RadioModel]. Null when it says nothing true: not set,
  /// a private build, or a number held for some maker.
  final String? reportedName;
}

/// The connected radio itself, as read.
class RadioIdentity {
  /// The key is copied and kept unmodifiable, as in [NodeNames].
  RadioIdentity({
    this.nodeNum,
    this.firmwareVersion,
    this.hardware,
    List<int>? publicKey,
    this.ownPosition,
  }) : publicKey = publicKey == null ? null : List.unmodifiable(publicKey);

  /// Its node number; null before it says.
  final int? nodeNum;

  /// As it says it ("2.7.15.567b8ea"); null before it says.
  final String? firmwareVersion;

  /// Null before it says.
  final RadioHardware? hardware;

  /// Its own public key, when it handed over a whole one.
  final List<int>? publicKey;

  /// Its own entry in the last read: the position it holds, and where
  /// that came from. A snapshot, not live.
  final PositionReport? ownPosition;
}

/// The band settings, as read from the radio or from a community
/// profile's share link.
class BandSettings {
  const BandSettings({
    required this.region,
    required this.regionName,
    required this.sending,
    required this.preset,
    required this.presetName,
    required this.frequencySlot,
    required this.hops,
    required this.uploadConsent,
    this.txPower,
    this.base,
  });

  final RadioRegion region;

  /// The region as the radio names it, for saying it as it is: Dija has no
  /// name of its own for most. Two settings with the same name are on the
  /// same region.
  final String regionName;

  /// Whether the radio transmits at all.
  final bool sending;

  /// The speed and range preset.
  final RadioPreset preset;

  /// The preset as the radio names it, for saying it as it is.
  final String presetName;

  /// Which frequency slot of the band it is on, for saying it as it is.
  final int frequencySlot;

  /// How many hops its packets are given.
  final int hops;

  /// The radio's own consent to having what it sends uploaded by gateways
  /// (its position broadcasts): the user's「同意上傳網路」.
  final bool uploadConsent;

  /// The transmit power the radio holds, in dBm, as it keeps it: a radio
  /// lowers what it is given to its region's limit and keeps that. Null
  /// for settings not read by an implementation.
  final int? txPower;

  /// The implementation's record of what was read, which it compares
  /// frequencies on (`RadioProtocol.frequencyDiffs`); null for settings
  /// not read by one. Dija never looks inside.
  final Object? base;
}

/// The device settings, as read.
class DeviceSettings {
  const DeviceSettings({
    required this.role,
    required this.roleName,
    this.timeZone = '',
  });

  final RadioRole role;

  /// The role as the radio names it, the name the community knows
  /// ("CLIENT"), for one Dija does not name as well.
  final String roleName;

  /// The time zone the radio shows local time in, as a POSIX rule
  /// ("CST-8"); empty when none is set.
  final String timeZone;
}

/// The power settings, as read.
class PowerSettings {
  const PowerSettings({required this.powerSaving});

  /// Sleeps between sends to save power, missing messages meanwhile.
  final bool powerSaving;
}

/// The radio's own position settings, as read.
class PositionSettings {
  const PositionSettings({
    required this.gpsMode,
    required this.fixedPosition,
    required this.broadcastSecs,
    required this.gpsUpdateSecs,
    required this.sendsFixTime,
    this.gpsModeName = '',
  });

  final RadioGpsMode gpsMode;

  /// The GPS state as the radio names it, for the logs only: Dija goes by
  /// [gpsMode].
  final String gpsModeName;

  /// It sends a position set once by hand, not its GPS's.
  final bool fixedPosition;

  /// How often it broadcasts its own position; 0 is the firmware's
  /// default.
  final int broadcastSecs;

  /// How often it reads its GPS; 0 is the firmware's default.
  final int gpsUpdateSecs;

  /// Its broadcasts say when the fix was taken, not only when they went
  /// out.
  final bool sendsFixTime;
}

/// The Bluetooth settings, as read.
class BluetoothSettings {
  const BluetoothSettings({
    required this.enabled,
    required this.pairing,
    required this.fixedPin,
  });

  final bool enabled;
  final BluetoothPairing pairing;

  /// The code under [BluetoothPairing.fixedCode]; 0 is stored for the
  /// firmware's default one.
  final int fixedPin;
}

/// The radio's own network, as read.
class NetworkSettings {
  const NetworkSettings({required this.wifi, required this.ethernet});

  final bool wifi;
  final bool ethernet;
}

/// Its link to an internet server (uploading what it hears and sends), as
/// read.
class UplinkSettings {
  const UplinkSettings({required this.enabled, required this.viaPhone});

  final bool enabled;

  /// Through the connected phone, not a network of the radio's own.
  final bool viaPhone;
}

/// The settings Dija reads, each part null until the radio has reported
/// it.
class RadioSettings {
  const RadioSettings({
    this.band,
    this.device,
    this.power,
    this.position,
    this.bluetooth,
    this.network,
    this.uplink,
    this.messageRing,
  });

  final BandSettings? band;
  final DeviceSettings? device;
  final PowerSettings? power;
  final PositionSettings? position;
  final BluetoothSettings? bluetooth;
  final NetworkSettings? network;
  final UplinkSettings? uplink;

  /// Whether the radio's buzzer sounds on an incoming message: null when
  /// nothing would (no buzzer set up, its alerts off, the buzzer kept to
  /// system sounds), or when what says so (its message alerts and the
  /// device section) was not read. The implementation says, from what the
  /// radio's settings mean.
  final bool? messageRing;
}
