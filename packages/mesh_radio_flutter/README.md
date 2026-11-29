# mesh_radio_flutter

The implementation of [`mesh_radio_api`](https://pub.dev/packages/mesh_radio_api)
that the Dija app uses to talk to a mesh radio: code generated from the
radio's public protocol definitions, and the conversions between that
code and the interface's types.

The app imports only `package:mesh_radio_flutter/mesh_radio_flutter.dart`,
which exports `MeshRadioProtocol`, the implementation of `RadioProtocol`,
and makes one at startup. Everything else is under `lib/src/`.
`package:mesh_radio_flutter/testing.dart` is test support: it turns this
implementation's settings records into the bytes the radio reports them
in, for recording test fixtures. The app never imports it, and it is left
out of the API documentation.

## What is in it, and what we changed

- `protobufs/`: the radio's protocol definitions, unchanged, with their
  own `LICENSE` (GPL-3.0), at the commit given in `NOTICE`. Only the
  definitions, their generator options and the licence are kept; the
  upstream repository's own tooling, CI and packaging files are left out.
- `lib/src/` (all of it but `convert/` and `testing/`): Dart code
  generated from `protobufs/` by `tool/generate.sh`, unchanged. It is
  placed under `lib/src/` so that only the entry library is public.
- `lib/src/convert/`, written by us: maps the interface's types to the
  generated ones and back, reads what the radio hands over as the
  interface's events, keeps keys, passwords and private words out of the
  logs, reads and edits the settings records a link keeps, builds the
  packets for the radio, and gives the Bluetooth identifiers and the
  serial framing.
- `lib/src/testing/`, written by us: the test support above.
- `lib/mesh_radio_flutter.dart` and `lib/testing.dart`: the two public
  libraries.

## Regenerating

`tool/generate.sh` regenerates the code under `lib/src/` from
`protobufs/`. It needs `protoc` and the Dart plugin `protoc-gen-dart`; the
versions this release was generated with are in `NOTICE`. With the same
definitions and tools it reproduces the files as they are.

## Licence

GPL-3.0 (see `LICENSE`), as are the protocol definitions it is generated
from. Copyright of the definitions and of the code generated from them
stays with their authors; the code written for this package is
copyright Outdoor Safety Lab. Third-party files and their licences are
listed in `NOTICE`, with the full texts in `LICENSES/`.

## Contributing

This package is developed with the Dija app. Its public repository holds
one commit per release; outside contributions are not accepted there.
