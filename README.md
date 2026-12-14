<h1 align="center">flutter_rust</h1>

<p align="center">
  <b>Prototype: a Flutter UI over a Rust core that embeds DuckDB, bridged with flutter_rust_bridge, for importing Parquet files and running SQL on-device.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-Dart%203.5%2B-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Rust-edition%202024-000000?logo=rust&logoColor=white" alt="Rust">
  <img src="https://img.shields.io/badge/DuckDB-embedded-FFF000?logo=duckdb&logoColor=black" alt="DuckDB">
  <img src="https://img.shields.io/badge/status-work%20in%20progress-orange" alt="Status: work in progress">
  <img src="https://img.shields.io/github/last-commit/Syf-Almjd/flutter_rust" alt="Last commit">
</p>

---

> **Status: work in progress, does not build yet.** This repository is an early exploration of calling Rust (and an embedded DuckDB engine) from Flutter. The pieces below exist as source code, but they are not yet wired together into a runnable app. See [Current state](#current-state).

## What it explores

Analytical SQL on local data is awkward to do in pure Dart. This project sketches an approach: keep the heavy lifting in Rust with the [`duckdb`](https://crates.io/crates/duckdb) crate, expose a small API to Dart through [`flutter_rust_bridge`](https://pub.dev/packages/flutter_rust_bridge), and build a Flutter UI to import Parquet files, browse tables and run queries.

## Intended features (as written in the source)

- Initialize a DuckDB database (Rust `init_database`)
- Import a Parquet file into a table (`import_parquet_file`, using DuckDB `read_parquet`)
- Run arbitrary SQL and return column names, rows, row count and execution time (`run_query`)
- List tables and indices, and create an index on a column (`get_all_tables`, `get_all_indices`, `create_table_index`)
- Flutter screens: a home page (initialize, pick and import a Parquet file with `file_picker`, list tables) and a SQL query page (editor, result `DataTable`, schema/index browser)

## Architecture

```mermaid
flowchart LR
    subgraph Flutter["Flutter (Dart)"]
        Home["HomePage"]
        Query["QueryPage"]
        Svc["DBService (singleton)"]
        Home --> Svc
        Query --> Svc
    end

    Svc -->|"flutter_rust_bridge (FFI)"| Api["native/src/api.rs"]

    subgraph Rust["Rust crate: native"]
        Api --> Db["native/src/db.rs"]
        Db --> Duck[("DuckDB connection")]
    end

    Duck --> Files["Parquet files / .db file"]
```

### Project structure

```text
flutter_rust/
├── lib/
│   ├── main.dart                # currently still the default Flutter counter template
│   ├── database/db_service.dart # Dart wrapper around the generated bridge API
│   └── ui/                      # home_page.dart, query_page.dart
├── native/                      # Rust crate (staticlib + cdylib)
│   ├── Cargo.toml               # duckdb, arrow, parquet, flutter_rust_bridge, anyhow, serde
│   └── src/                     # api.rs (bridge surface), db.rs (DuckDB logic), lib.rs
├── flutter_rust_bridge.yaml     # codegen config (input: native/src/api.rs)
└── android/ ios/ linux/ macos/ windows/ web/   # Flutter platform runners
```

## Tech stack

| Layer | Technology |
| --- | --- |
| UI | Flutter, Dart (`file_picker`, `path_provider`) |
| Bridge | `flutter_rust_bridge` 1.x |
| Native core | Rust, `duckdb`, `arrow`, `parquet`, `anyhow`, `serde`, `once_cell` |

## Current state

Known gaps found while reviewing the code, so nobody is surprised:

- `lib/main.dart` is the unmodified Flutter counter app; `HomePage` and `QueryPage` are not referenced from it.
- `lib/database/db_service.dart` imports `../ffi.dart` and uses types (`TableInfo`, `IndexInfo`, `QueryResult`) that come from generated bridge code which has not been generated or committed.
- `native/src/api.rs` calls functions (`initialize_db`, `get_tables_info`, ...) and types (`TableInfo`, `IndexInfo`) that do not match what `native/src/db.rs` currently defines, so the Rust crate does not compile as is.
- `test/widget_test.dart` is the default counter test.

## Roadmap

- [ ] Reconcile `api.rs` and `db.rs` (names, signatures, `TableInfo` / `IndexInfo` types)
- [ ] Run `flutter_rust_bridge_codegen` and commit or document the generated bindings
- [ ] Wire `HomePage` into `main.dart`
- [ ] Parameterize or validate table/column names before building SQL strings
- [ ] Add tests and a build guide per platform

## Getting started (once the bridge compiles)

Prerequisites: Flutter SDK, Rust toolchain (`rustup`), and the `flutter_rust_bridge_codegen` CLI matching version 1.x.

```bash
git clone https://github.com/Syf-Almjd/flutter_rust.git
cd flutter_rust
flutter pub get
flutter_rust_bridge_codegen --rust-input native/src/api.rs --dart-output lib/bridge_generated.dart
flutter run
```

These commands follow the repository's `flutter_rust_bridge.yaml` and `pubspec.yaml` but have not been verified end to end because of the gaps above.

## Author

**Saif Almajd** - full-stack, Flutter and AI engineer.
[GitHub](https://github.com/Syf-Almjd) | [LinkedIn](https://www.linkedin.com/in/saif-almajd/)
