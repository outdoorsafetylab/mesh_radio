/// Channels as Dija writes them into the radio's slots and reads them
/// back.
///
/// A channel read from the radio, or taken from a community profile, keeps
/// the implementation's own record of it ([ChannelSettings.base],
/// [ChannelSlot.base]): written back, it changes only what Dija changed on
/// it, as every edit does ([SettingsEdit]). One Dija makes itself (a trip's, a
/// group's) has none, and is written from its fields alone.
library;

import 'enums.dart';

/// The one-byte hash a radio gives a channel by its name and key: a packet
/// no key here opens comes with only this to say which channel it was on.
/// How it is computed is the implementation's: the app is handed one with
/// the radio, never computes it itself.
typedef ChannelHash = int Function(String name, List<int> key);

/// A channel's settings: its name, its key, and how precise a position the
/// radio shares on it.
class ChannelSettings {
  /// A channel of Dija's own making: its name, key, and the position
  /// precision it shares ([RadioLimits.fullPrecisionBits] the exact spot,
  /// 0 none). The key is copied and kept unmodifiable.
  ChannelSettings({
    required this.name,
    required List<int> key,
    required int positionPrecision,
  }) : key = List.unmodifiable(key),
       _precision = positionPrecision,
       base = null,
       precisionChanged = false;

  /// What an implementation read: a slot's channel, or a profile's.
  /// [base] is its own record of it; Dija never looks inside.
  ChannelSettings.read({
    required this.name,
    required List<int> key,
    required int positionPrecision,
    required Object this.base,
  }) : key = List.unmodifiable(key),
       _precision = positionPrecision,
       precisionChanged = false;

  /// Nothing: what a slot never set holds.
  const ChannelSettings.none()
    : name = '',
      key = const [],
      _precision = 0,
      base = null,
      precisionChanged = false;

  const ChannelSettings._edited(this.name, this.key, this._precision, this.base)
    : precisionChanged = true;

  /// Empty for the unnamed default channel.
  final String name;

  /// Empty when it has none.
  final List<int> key;

  final int _precision;

  /// The position precision the radio shares on it, in bits: 0 none,
  /// [RadioLimits.fullPrecisionBits] the exact spot.
  int get positionPrecision => _precision;

  /// The implementation's record of what was read; null for one Dija made.
  final Object? base;

  /// [withPositionPrecision] was used: the one field written over [base].
  final bool precisionChanged;

  /// The same channel sharing [bits] of precision, and nothing else
  /// changed: read or a profile's, everything else is written back as it
  /// was.
  ChannelSettings withPositionPrecision(int bits) =>
      ChannelSettings._edited(name, key, bits, base);
}

/// One of the radio's channel slots.
class ChannelSlot {
  /// Unused: written, it switches the slot off and clears its channel.
  const ChannelSlot.off(this.index)
    : role = ChannelSlotRole.off,
      settings = const ChannelSettings.none(),
      base = null,
      roleName = null,
      settingsChanged = false;

  /// The radio's main channel, the one it announces itself on.
  const ChannelSlot.main(this.index, this.settings)
    : role = ChannelSlotRole.main,
      base = null,
      roleName = null,
      settingsChanged = false;

  /// An extra channel beside the main one.
  const ChannelSlot.extra(this.index, this.settings)
    : role = ChannelSlotRole.extra,
      base = null,
      roleName = null,
      settingsChanged = false;

  /// As an implementation read it from the radio; [base] is its own record
  /// of it, [roleName] the radio's name for its role.
  const ChannelSlot.read({
    required this.index,
    required this.role,
    required this.settings,
    required Object this.base,
    required String this.roleName,
  }) : settingsChanged = false;

  const ChannelSlot._edited(
    this.index,
    this.role,
    this.settings,
    this.base,
    this.roleName,
  ) : settingsChanged = true;

  /// From 0.
  final int index;
  final ChannelSlotRole role;

  /// [ChannelSettings.none] on a slot switched off by Dija.
  final ChannelSettings settings;

  /// The implementation's record of what was read; null for one Dija made.
  final Object? base;

  /// The role as the radio names it, for saying it as it is (where a slot
  /// read differs from what was written); null for one Dija made.
  final String? roleName;

  /// [withSettings] was used on a slot read.
  final bool settingsChanged;

  /// Not switched off.
  bool get inUse => role != ChannelSlotRole.off;

  /// The same slot holding [s]; read, everything else in it is written
  /// back as it was.
  ChannelSlot withSettings(ChannelSettings s) =>
      ChannelSlot._edited(index, role, s, base, roleName);
}
