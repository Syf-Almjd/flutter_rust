<h1 align="center">flutter_rust</h1>

<p align="center">
  <b>Query Parquet files on-device: a Flutter UI over a Rust core with embedded DuckDB, bridged by flutter_rust_bridge 2.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white" alt="Rust">
  <img src="https://img.shields.io/badge/DuckDB-embedded-FFF000?logo=duckdb&logoColor=black" alt="DuckDB">
  <img src="https://img.shields.io/github/last-commit/Syf-Almjd/flutter_rust" alt="Last commit">
</p>

---

## Why

Analytical SQL over local data is awkward in pure Dart. Here the heavy lifting runs in Rust with DuckDB, and Dart calls it through generated, typed bindings.

## Features

- Import a Parquet file into a DuckDB table
- Run SQL and see columns, rows, row count and execution time (the first 500 rows are displayed)
- Browse tables and columns, and create an index on a column
- The database persists in the app's support directory

## Architecture

```mermaid
flowchart LR
    subgraph Dart["Flutter (Dart)"]
        Home["HomePage"] --> Bindings["Generated bindings<br/>lib/src/rust"]
        Query["QueryPage"] --> Bindings
    end
    Bindings -->|"flutter_rust_bridge (FFI)"| Api["rust/src/api/db.rs"]
    Api --> Duck[("DuckDB")]
    Duck --> Files["Parquet and database files"]
```

## Run it

You need the Flutter SDK, a Rust toolchain from [rustup](https://rustup.rs) and Xcode. The first build compiles DuckDB from source, so it takes several minutes.

```bash
git clone https://github.com/Syf-Almjd/flutter_rust.git
cd flutter_rust
flutter run -d macos
```

After changing the Rust API, regenerate the bindings:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
flutter_rust_bridge_codegen generate
```

## Tests

```bash
cargo test --manifest-path rust/Cargo.toml
flutter test integration_test -d macos
```

## Platform status

| Platform | Status |
| --- | --- |
| macOS | Builds, integration tests pass |
| iOS | Simulator build passes, not run |
| Android, Linux, Windows | Project files present, not built or tested |
| Web | Not supported |

## More projects

- [Ravel](https://github.com/Syf-Almjd/Ravel): zero-trust security gateway for LLM agents
- [agentic-clean-coded](https://github.com/Syf-Almjd/agentic-clean-coded): template where people and AI agents ship together
- [flutter_clean_coded](https://github.com/Syf-Almjd/flutter_clean_coded): feature-first Clean Architecture starter
- [dart_secure](https://github.com/Syf-Almjd/dart_secure): Flutter security toolkit on pub.dev

## Author

**Saif Almajd**, full-stack, Flutter and AI engineer.
[GitHub](https://github.com/Syf-Almjd) | [LinkedIn](https://www.linkedin.com/in/saif-almajd/)
