<p align="center">
  <a href="https://archivebox.io"><img src="https://archivebox.io/icon.png" width="64" height="64" alt="ArchiveBox"></a>
</p>

<h1 align="center">ArchiveBox/sonic</h1>

<p align="center">
  A fork of <a href="https://github.com/valeriansaliou/sonic/releases/tag/v1.10.2">Sonic 1.10.2</a> that lists indexed document IDs and opens existing ArchiveBox search indexes.
</p>

<p align="center">
  <a href="https://hub.docker.com/r/archivebox/sonic">Docker Hub</a> ·
  <a href="#features">Patches</a> ·
  <a href="#installation">Installation</a> ·
  <a href="PROTOCOL.md">Protocol</a> ·
  <a href="https://github.com/valeriansaliou/sonic">Upstream</a>
</p>

Each ArchiveBox server keeps its own Sonic index. A new node, a missed capture, or a restored backup can leave that index behind the shared collection. Run `archivebox update --index-only` on the node to compare selected snapshots with its local index and add missing documents.

## Features

| Patch | What it changes |
| --- | --- |
| [List object IDs](https://github.com/valeriansaliou/sonic/pull/446) | The `LISTO` ingest command pages through the original IDs stored in a bucket. A client can find missing documents without making a request for every snapshot. |
| [Read legacy counters](https://github.com/ArchiveBox/sonic/commit/5969d01ebc0ab0382684d410c03aa5eab09067ab) | Older Sonic versions wrote the last internal ID as decimal text. The fork reads that value, including four-digit IDs that look like binary counters, and initializes both binary counters together on the first new document. Existing documents remain searchable. |

On an authenticated ingest connection, request a page and pass its cursor to the next request. Stop at `END`.

```text
> LISTO messages inbox LIMIT(2)
< RESULT 3 msg:a msg:b
> LISTO messages inbox LIMIT(2) CURSOR(3)
< RESULT END msg:c
```

The cursor identifies the next unread key. Treat it as opaque. The [Rust client](client/src/ingest.rs) exposes `listo` and `listo_with_options`.

## Installation

ArchiveBox’s Docker image includes Sonic. To run the standalone server on Linux amd64 or arm64, set `SEARCH_BACKEND_PASSWORD` in your shell and start the container.

```sh
docker run -d --name sonic \
    -p 127.0.0.1:1491:1491 \
    -e SEARCH_BACKEND_PASSWORD \
    -v sonic:/var/lib/sonic \
    archivebox/sonic:1.10.2
```

When upgrading from `archivebox/sonic:1.4.9`, stop the old container first and reuse its password and volume at `/var/lib/sonic`. The [image tests](.github/workflows/sonic.yml) write a document with 1.4.9, open the same volume with the new server, add another document, and search for the original.

To build and test the fork locally, run `cargo build --locked --release -p sonic-server --bin sonic` and `cargo test --locked`. See the [configuration reference](CONFIGURATION.md) and [upstream guide](https://github.com/valeriansaliou/sonic/tree/v1.10.2) for server settings and client libraries.

## How fast & lightweight is it?

For 10,000 distinct 32-character IDs on one warm loopback connection, the median of five scans on a local debug build was **7.03 ms** for 20 pages of 500 IDs, compared with **386.03 ms** for 10,000 sequential `COUNTO` requests. Both measurements cover checking IDs. Downloading and indexing missing documents takes additional time.

Sonic is developed by [Valerian Saliou and contributors](https://github.com/valeriansaliou/sonic/graphs/contributors) and distributed under the [Mozilla Public License 2.0](LICENSE.md).
