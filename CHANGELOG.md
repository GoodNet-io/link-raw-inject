# Changelog — goodnet-link-raw-inject

L2 composer link plugin that bridges foreign-protocol TCP clients into the
GoodNet kernel by injecting raw message bytes verbatim through
`host_api->inject(GN_INJECT_LAYER_MESSAGE)` and writing handler reply bytes
verbatim to the socket via the `gn.link.tcp` carrier, with no GoodNet framing
on either edge.

All notable changes to this project are documented in this file.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Initial plugin implementing the `raw-v1` protocol layer; accepts foreign TCP
  connections, fires `notify_connect`, and pumps inbound chunks through
  `inject(GN_INJECT_LAYER_MESSAGE)`.
- Two msg-id encoding modes: `config` (all inbound chunks use `default_msg_id`)
  and `stream` (first four bytes of each chunk are read as a big-endian
  `uint32_t` msg-id, remainder is payload).
- Config knobs: `raw_inject.listen`, `raw_inject.default_msg_id`,
  `raw_inject.rate_limit_per_sec`, `raw_inject.max_payload`,
  `raw_inject.encode_msg_id`, `raw_inject.target_ns`.
- gtest suite covering listen, accept/inject, send, stream msg-id encoding,
  disconnect, outbound-dial rejection, and capability flags.
- `send_batch` coalesces multiple frames into a single carrier send.
- `Stats` struct exposing `bytes_in`, `bytes_out`, `frames_in`, `frames_out`,
  and `active_connections` via atomic counters.

### Changed

- Rewritten as an L2 composer over `gn.link.tcp`; the plugin owns no socket
  or asio acceptor — all accept, read, and write operations go through the TCP
  carrier's extension vtable. Removes the asio dependency from the plugin.
- Migrated plugin entry to `GN_LINK_PLUGIN_EX`, collapsing ~344 LOC of
  hand-rolled ABI thunks to a four-line macro declaration.
- `on_registered()` hook auto-binds the TCP carrier acceptor immediately after
  kernel registration, preserving the operator config-driven listen-at-startup
  behaviour without a custom REGISTER body.
- Synthetic-pk kludge removed; each accepted connection receives a
  deterministic non-zero public key derived from the peer URI via four rounds
  of FNV-1a 64-bit, paired with `GN_TRUST_LOOPBACK` trust class.
- `target_ns` config key added; inject forwards to that handler-registry
  namespace instead of hard-coding the protocol id, enabling dispatch to
  arbitrary virtual namespaces.
- Unit tests rewritten against a synthetic in-memory `gn_link_api_t` vtable
  after the L2 composer rewrite removed the real POSIX socket from the plugin.
- Stack-use-after-scope fixed in `test_raw_inject.cpp`: `RawInjectLink`
  shared_ptr now declared after its `host_api` dependencies so LIFO destruction
  does not reach through a dangling vtable pointer.
- Config-driven zstd compression added: `zstd_compress=true` decompresses
  inbound payloads before inject and compresses outbound frames before the
  carrier send. Level controlled by `zstd_level` (default 3); decompressed
  size capped by `zstd_max_decompress` (default 4 MiB).

### Removed

- In-tree sources extracted to the standalone `goodnet-io/link-raw-inject`
  repository; the directory is retained in the monorepo working tree for local
  development via the plugin's own flake.
