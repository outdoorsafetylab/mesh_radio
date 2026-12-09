# Changelog

## 0.2.0

- Implements `mesh_radio_api` 0.2.0: the node-records-only request, the
  keepalive, and the end of a node-records read decoded as
  `NodeRecordsDone`; `downloadRequest` refuses the ids the radio reserves.

## 0.1.0

- First release: the implementation of `mesh_radio_api` 0.1.0, with the
  code generated from the radio's protocol definitions under `lib/src/`.
