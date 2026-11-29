#!/bin/sh
# Generates the code under lib/src/ (all of it but lib/src/convert/ and
# lib/src/testing/, which are written by hand) from the protocol
# definitions in protobufs/. Needs protoc and its Dart plugin
# (protoc-gen-dart, from the protoc_plugin package) on PATH. The
# definitions it imports from protoc's own set are found in
# PROTOC_INCLUDE, by default where Homebrew installs protobuf.
#
# Run from anywhere; afterwards `git status` shows no change unless the
# definitions or the tools changed.
set -eu
cd "$(dirname "$0")/.."
INCLUDE="${PROTOC_INCLUDE:-$(brew --prefix protobuf)/include}"
protoc -I protobufs -I "$INCLUDE" \
  --dart_out=lib/src \
  protobufs/meshtastic/*.proto \
  protobufs/nanopb.proto \
  "$INCLUDE/google/protobuf/descriptor.proto"
