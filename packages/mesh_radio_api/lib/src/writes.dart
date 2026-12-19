/// What Dija writes to its radio, in Dija's own shapes: settings, channels and commands.
///
/// Settings are written two ways, never mixed:
///
/// - a **field edit** ([SettingsEdit]) starts from the section as read from
///   the radio and changes only the fields it gives; every other field is
///   written back as read, never rebuilt from defaults;
/// - **applying a community profile** ([ProfileBand]) starts from the
///   profile and replaces the radio's band settings with it, carrying over
///   only the personal preferences named in its `keep`.
library;

import 'channels.dart';
import 'enums.dart';
import 'readonly.dart';

/// One write to the radio, alone or in a [SettingsBatch].
sealed class SettingsWrite {
  const SettingsWrite();
}

/// A field edit of one section of the settings: only the fields given
/// (not null) change, on the section as read.
sealed class SettingsEdit extends SettingsWrite {
  const SettingsEdit();
}

/// The device section.
final class DeviceEdit extends SettingsEdit {
  const DeviceEdit({this.role, this.timeZone});

  /// Not [RadioRole.other], which names no single role.
  final RadioRole? role;

  /// The time zone the radio shows local time in, as a POSIX rule
  /// ("CST-8").
  final String? timeZone;
}

/// The power section.
final class PowerEdit extends SettingsEdit {
  const PowerEdit({this.powerSaving});

  final bool? powerSaving;
}

/// The radio's own position section.
final class PositionEdit extends SettingsEdit {
  const PositionEdit({
    this.broadcastSecs,
    this.gpsUpdateSecs,
    this.sendsFixTime,
    this.gpsMode,
    this.fixedPosition,
  });

  /// How often it broadcasts its own position.
  final int? broadcastSecs;

  /// How often it reads its GPS.
  final int? gpsUpdateSecs;

  /// Its broadcasts say when the fix was taken. Turned on for a radio that
  /// reports no position details at all, it gets the ones a factory reset
  /// sets too, so turning it on never takes those away.
  final bool? sendsFixTime;

  final RadioGpsMode? gpsMode;

  /// Sends a position set by hand instead of its GPS's.
  final bool? fixedPosition;
}

/// The band section, for what Dija sets in it besides a profile.
final class BandEdit extends SettingsEdit {
  const BandEdit({this.hops, this.uploadConsent});

  /// How many hops its packets are given.
  final int? hops;

  /// The radio's own consent to having what it sends uploaded by gateways
  /// (its position broadcasts): the user's「同意上傳網路」.
  final bool? uploadConsent;
}

/// The Bluetooth section.
final class BluetoothEdit extends SettingsEdit {
  const BluetoothEdit({this.pairing, this.fixedPin});

  final BluetoothPairing? pairing;

  /// The code under [BluetoothPairing.fixedCode].
  final int? fixedPin;
}

/// The radio's own link to an internet server (a module section).
final class UplinkEdit extends SettingsEdit {
  const UplinkEdit({this.enabled});

  final bool? enabled;
}

/// What the radio does on an incoming message: its buzzer, light and
/// vibration alerts (a module section). A "bell" is the bell character in
/// a message.
final class MessageAlertEdit extends SettingsEdit {
  const MessageAlertEdit({
    this.messageBuzzer,
    this.bellBuzzer,
    this.messageLight,
    this.bellLight,
    this.messageVibration,
    this.bellVibration,
  });

  /// Every alert on a message off; system sounds stay.
  const MessageAlertEdit.silent()
    : messageBuzzer = false,
      bellBuzzer = false,
      messageLight = false,
      bellLight = false,
      messageVibration = false,
      bellVibration = false;

  final bool? messageBuzzer;
  final bool? bellBuzzer;
  final bool? messageLight;
  final bool? bellLight;
  final bool? messageVibration;
  final bool? bellVibration;
}

/// A channel written into its slot.
final class ChannelWrite extends SettingsWrite {
  const ChannelWrite(this.slot);

  final ChannelSlot slot;
}

/// A community profile's band settings, kept whole as the implementation
/// read them from its share link: what applying the profile writes in
/// place of the radio's. Dija reads them as [settings]; [base] is the
/// implementation's own record, which Dija never looks inside.
class BandProfile {
  /// [settings] as an implementation read them, with its record.
  const BandProfile(this.settings);

  final BandSettings settings;

  /// [settings]' record; throws for settings no implementation read.
  Object get base =>
      settings.base ?? (throw StateError('band settings not read'));
}

/// The user's own preferences in the band section, which applying a
/// community profile carries over from the radio.
enum KeptPreference {
  /// 「略過網路訊息」: packets that came in from the internet are not
  /// relayed.
  ignoreNetworkMessages,
}

/// The band settings replaced by a community profile's: the profile's,
/// with [hops] and [uploadConsent] when given (Dija's, for the situation
/// and the user's switch), moved to [regionName] with [txPower] when
/// given, and the radio's own value of each [keep] preference.
final class ProfileBand extends SettingsWrite {
  const ProfileBand(
    this.profile, {
    this.keep = const {},
    this.hops,
    this.uploadConsent,
    this.regionName,
    this.txPower,
  });

  final BandProfile profile;
  final Set<KeptPreference> keep;
  final int? hops;
  final bool? uploadConsent;

  /// The region to put the profile's band on instead of its own, as the
  /// radio names regions ([BandSettings.regionName]); everything else of
  /// the band stays the profile's. Building the write throws
  /// [ArgumentError] for a name the implementation does not know, or for
  /// none set ([RadioRegion.unset]).
  final String? regionName;

  /// The transmit power, in dBm, instead of the profile's: the region's
  /// limit, which is what the radio keeps, so writing the same band again
  /// changes nothing.
  final int? txPower;
}

/// A command to Dija's own radio.
sealed class RadioCommand extends SettingsWrite {
  const RadioCommand();
}

/// The radio's names, as everyone nearby sees them.
final class RenameRadio extends RadioCommand {
  const RenameRadio(this.longName, this.shortName);

  final String longName;
  final String shortName;
}

/// Forget the position the radio holds, and its fixed position if it has
/// one.
final class ClearHeldPosition extends RadioCommand {
  const ClearHeldPosition();
}

/// Keep [node] with its key as a favourite, so a full node list never drops
/// it and messages encrypted for it keep working.
final class AddContact extends RadioCommand {
  AddContact({
    required this.node,
    required this.longName,
    this.shortName,
    required List<int> key,
  }) : key = List.unmodifiable(key);

  final int node;
  final String longName;

  /// As this phone knows it, when it does.
  final String? shortName;
  final List<int> key;
}

/// Take [node] off the radio's favourites; it stays in its node list.
final class RemoveFavourite extends RadioCommand {
  const RemoveFavourite(this.node);

  final int node;
}

/// Switch the radio off after [after].
final class ShutDown extends RadioCommand {
  const ShutDown(this.after);

  final Duration after;
}

/// Set the radio's clock, which a board without a clock chip loses on
/// every restart.
final class SetClock extends RadioCommand {
  const SetClock(this.time);

  final DateTime time;
}

/// Ask the radio to introduce itself (its names and key) to everyone nearby
/// again, as after a rename. Not a settings write: never in a
/// [SettingsBatch].
final class AnnounceAgain extends RadioCommand {
  const AnnounceAgain();
}

/// Writes handed to the radio together. A later field edit of a section
/// already written in the batch is made on that write, not on the section
/// as read: both hold.
class SettingsBatch {
  /// [writes] in order. [together]: applied as one, with a single restart
  /// when any of them needs one; otherwise each is applied on its own as it
  /// arrives (a channel, or the hops, without a restart).
  const SettingsBatch(this.writes, {this.together = true});

  /// Field edits only (the first way).
  const SettingsBatch.edit(List<SettingsEdit> edits, {bool together = true})
    : this(edits, together: together);

  /// Applying a community profile (the second way): its [channels],
  /// then its band settings in place of the radio's, keeping [keep], then
  /// [also] riding on the same restart.
  SettingsBatch.applyProfile(
    BandProfile profile, {
    required List<ChannelSlot> channels,
    Set<KeptPreference> keep = const {},
    int? hops,
    bool? uploadConsent,
    List<SettingsWrite> also = const [],
  }) : this([
         for (final c in channels) ChannelWrite(c),
         ProfileBand(
           profile,
           keep: keep,
           hops: hops,
           uploadConsent: uploadConsent,
         ),
         ...also,
       ]);

  final List<SettingsWrite> writes;
  final bool together;
}

/// What a channel-share link holds: a set of channels for the slots from
/// the first on, and the band settings to go with them. Read by the
/// implementation ([RadioProtocol.readChannelShare]).
class ChannelShare {
  ChannelShare(List<ChannelSettings> channels, this.band)
    : channels = List.unmodifiable(channels);

  final List<ChannelSettings> channels;
  final BandProfile band;
}
