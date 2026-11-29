/// Dija's radio protocol implementation, the one public entry point of
/// this package: [MeshRadioProtocol], the implementation of
/// `RadioProtocol` (package:mesh_radio_api) that the app's startup code
/// makes and hands to the rest. Everything else (the generated code and
/// the conversions) is internal, under `lib/src/`.
library;

export 'src/convert/protocol.dart' show MeshRadioProtocol;
