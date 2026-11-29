/// Test support for Dija's radio protocol implementation, kept apart from
/// the library the app builds with (`mesh_radio_flutter.dart`), which it
/// never imports: this implementation's records as the bytes the radio
/// reports them in, for recording the scenario fixture again.
library;

export 'src/testing/record_reports.dart'
    show channelReport, sectionReport, slotReport;
