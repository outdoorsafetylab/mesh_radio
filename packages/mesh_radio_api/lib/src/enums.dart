/// Dija's own names for the choices a radio reports or takes. Only what Dija looks at today; anything else a radio may say
/// arrives as the catch-all of its type.
library;

/// What the radio does on the mesh.
enum RadioRole {
  /// Sends its own messages and position and relays others': what Dija
  /// advises for a radio carried with a phone.
  normal,

  /// Sends its own messages and position, relays nothing.
  sendOnly,

  /// Relays everything first; only for a fixed spot high up.
  priorityRelay,

  /// Sends its own position first and on a schedule; may sleep between.
  tracker,

  /// A tracker meant for a team map app; sleeps like [tracker].
  mapAppTracker,

  /// Any other role a radio may be set to.
  other,
}

/// The band plan the radio is set to.
enum RadioRegion {
  /// None set yet: a radio out of the box, which never transmits.
  unset,

  /// Taiwan's.
  taiwan,

  /// Any other country's or band's.
  other,
}

/// The radio's speed-for-range setting.
enum RadioPreset {
  /// The long-range, faster one most of the mesh uses.
  longRangeFast,

  /// Any other.
  other,
}

/// Whether the radio uses a GPS of its own.
enum RadioGpsMode {
  /// Has one and uses it.
  on,

  /// Has one, switched off.
  off,

  /// Has none.
  absent,
}

/// How a phone pairs with the radio over Bluetooth.
enum BluetoothPairing {
  /// A new code each time, shown on the radio's screen.
  screenCode,

  /// A code the owner set, the same every time.
  fixedCode,

  /// No code: anyone in range can connect.
  noCode,
}

/// Where a position says it came from.
enum PositionSource {
  /// It does not say.
  unknown,

  /// The radio's own GPS.
  ownGps,

  /// Anywhere else: typed in, or handed over by a phone or another device.
  other,
}

/// How a packet Dija sent fared, as the mesh reports it back.
enum DeliveryOutcome {
  /// Got there, or at least onto the air, with no error.
  ok,

  /// The receiver has no channel to read it on.
  noSuchChannel,

  /// It was to be encrypted for a radio whose key the sender does not hold.
  unknownRecipientKey,

  /// Any other error.
  failed,
}

/// What a channel slot on the radio is used for.
enum ChannelSlotRole {
  /// Unused.
  off,

  /// The radio's main channel, the one it announces itself on.
  main,

  /// An extra channel beside the main one.
  extra,
}

/// When the radio's buzzer sounds.
enum BuzzerMode {
  /// Never.
  off,

  /// Only for the radio's own system sounds, not for messages.
  systemSoundsOnly,

  /// Any other setting, under which a message may sound it.
  other,
}

/// What a packet carries, as far as Dija tells packets apart.
enum MessageKind {
  /// Words typed by someone.
  text,

  /// A position.
  position,

  /// A radio introducing itself: its names and key.
  nodeAnnounce,

  /// A report on how a sent packet fared ([DeliveryOutcome]).
  deliveryReport,

  /// Settings and commands between a phone and a radio.
  radioAdmin,

  /// Battery and other readings.
  telemetry,

  /// Dija's own binary content (groups, joins, positions in its own
  /// format).
  dijaData,

  /// A broadcast beacon announcing a mesh.
  beacon,

  /// Anything else.
  other,
}

/// Numeric limits the radios keep to.
abstract final class RadioLimits {
  /// The most hops a packet may be given.
  static const maxHops = 7;

  /// Position precision that keeps every bit: the exact spot. 0 also
  /// means exact.
  static const fullPrecisionBits = 32;
}
