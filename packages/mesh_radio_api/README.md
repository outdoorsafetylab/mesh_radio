# mesh_radio_api

The interface the Dija app uses to talk to a mesh radio, in the app's own
words and types:

- the events a radio hands over (its identity, its node list, its channel
  slots and settings as read, every packet heard);
- the settings as Dija reads them, and the writes and commands it sends:
  field edits made on the settings as read, channels, a community
  profile's band settings, renames, contacts, the clock;
- what Dija sends over the mesh, with its options, and the delivery
  reports it hears back;
- `RadioProtocol`, what the app asks of an implementation: decoding what
  the radio hands over, keeping secrets out of the logs, building what
  goes to the radio, and how messages travel on Bluetooth and on a serial
  line.

This package holds no protocol code. It never imports, and never copies
from, code generated from a radio's protocol definitions: an
implementation of `RadioProtocol` does that work. The app talks to the
radio only through this interface, and is handed one implementation at
startup.

The implementation the Dija app uses is
[`mesh_radio_flutter`](https://pub.dev/packages/mesh_radio_flutter).

## Licence

GPL-3.0, the licence the Dija app is distributed under (see `LICENSE`).
Copyright Outdoor Safety Lab.

## Contributing

This package is developed with the Dija app. Its public repository holds
one commit per release; outside contributions are not accepted there.
