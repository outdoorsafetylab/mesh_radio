# Changelog

## 0.3.0

- `ProfileBand.regionName` and `ProfileBand.txPower`: a community profile's
  band put on another region, with the transmit power given (the region's
  limit, what the radio keeps).
- `BandSettings.txPower`: the transmit power the radio holds.
- `RadioProtocol.bandAfter`: the band settings a `ProfileBand` write
  leaves, for comparing a read with afterwards.
- Breaking for other implementations of `RadioProtocol`: `bandAfter` must
  be added.

## 0.2.0

- `RadioProtocol.nodeRecordsRequest`: ask the radio for its node records
  only, without its settings, ended by the new event `NodeRecordsDone`.
- `RadioProtocol.keepalive`: a message asking nothing, to put between two
  writes that would otherwise repeat each other.
- `RadioProtocol.isReservedDownloadId`: whether a settings read's id is
  one the radio gives another meaning; `downloadRequest` now throws
  `ArgumentError` for such an id.
- Breaking for other implementations of `RadioProtocol`: the new methods must
  be implemented, and a `switch` over `RadioEvent` must cover
  `NodeRecordsDone`.

## 0.1.0

- First release: the interface the Dija app uses to talk to a mesh radio
  (events, settings as read, settings writes and commands, sends and
  delivery reports, and what the app asks of an implementation).
