//! DuckDB operations exposed to Dart.

use anyhow::{anyhow, Result};
use duckdb::arrow::util::display::{ArrayFormatter, FormatOptions};
use duckdb::Connection;
use flutter_rust_bridge::frb;
use std::sync::Mutex;
use std::time::Instant;

/// Rows sent to the UI per query. `row_count` still reports the full total.
const MAX_ROWS: usize = 500;

static DB: Mutex<Option<Connection>> = Mutex::new(None);

pub struct QueryResult {
    pub columns: Vec<String>,
    pub rows: Vec<Vec<String>>,
    pub row_count: i64,
    pub execution_time_ms: f64,
}

pub struct ColumnInfo {
    pub name: String,
    pub data_type: String,
    pub nullable: bool,
}

pub struct TableInfo {
    pub name: String,
    pub row_count: i64,
    pub columns: Vec<ColumnInfo>,
}

pub struct IndexInfo {
    pub index_name: String,
    pub table_name: String,
    pub column_names: Vec<String>,
}

#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

/// Opens (or creates) the database file. An empty path gives an in-memory database.
pub fn init_database(db_path: String) -> Result<()> {
    let conn = if db_path.is_empty() {
        Connection::open_in_memory()?
    } else {
        Connection::open(db_path)?
    };
    *DB.lock().map_err(|_| anyhow!("database lock poisoned"))? = Some(conn);
    Ok(())
}

fn with_db<T>(f: impl FnOnce(&Connection) -> Result<T>) -> Result<T> {
    let guard = DB.lock().map_err(|_| anyhow!("database lock poisoned"))?;
    f(guard
        .as_ref()
        .ok_or_else(|| anyhow!("database not initialized"))?)
}

fn ident(name: &str) -> String {
    format!("\"{}\"", name.replace('"', "\"\""))
}

fn literal(value: &str) -> String {
    format!("'{}'", value.replace('\'', "''"))
}

/// Creates a table from a Parquet file and returns the number of rows imported.
pub fn import_parquet_file(file_path: String, table_name: String) -> Result<i64> {
    with_db(|conn| {
        conn.execute_batch(&format!(
            "CREATE TABLE {} AS SELECT * FROM read_parquet({});",
            ident(&table_name),
            literal(&file_path)
        ))?;
        count_rows(conn, &table_name)
    })
}

fn count_rows(conn: &Connection, table: &str) -> Result<i64> {
    let sql = format!("SELECT count(*) FROM {}", ident(table));
    Ok(conn.query_row(&sql, [], |row| row.get(0))?)
}

/// Runs one SQL statement and returns its result as display strings.
pub fn run_query(query: String) -> Result<QueryResult> {
    with_db(|conn| {
        let start = Instant::now();
        let mut stmt = conn.prepare(&query)?;
        let arrow = stmt.query_arrow([])?;
        let columns = arrow
            .get_schema()
            .fields()
            .iter()
            .map(|field| field.name().clone())
            .collect();
        let options = FormatOptions::default().with_null("NULL");
        let mut rows = Vec::new();
        let mut row_count = 0i64;
        for batch in arrow {
            row_count += batch.num_rows() as i64;
            let formatters = batch
                .columns()
                .iter()
                .map(|array| ArrayFormatter::try_new(array.as_ref(), &options))
                .collect::<Result<Vec<_>, _>>()?;
            for i in 0..batch.num_rows().min(MAX_ROWS - rows.len()) {
                rows.push(formatters.iter().map(|f| f.value(i).to_string()).collect());
            }
        }
        Ok(QueryResult {
            columns,
            rows,
            row_count,
            execution_time_ms: start.elapsed().as_secs_f64() * 1000.0,
        })
    })
}

pub fn get_all_tables() -> Result<Vec<TableInfo>> {
    with_db(|conn| {
        let names = conn
            .prepare("SELECT table_name FROM duckdb_tables() ORDER BY table_name")?
            .query_map([], |row| row.get::<_, String>(0))?
            .collect::<Result<Vec<_>, _>>()?;
        names
            .into_iter()
            .map(|name| {
                let columns = conn
                    .prepare(
                        "SELECT column_name, data_type, is_nullable FROM duckdb_columns() \
                         WHERE table_name = ? ORDER BY column_index",
                    )?
                    .query_map([&name], |row| {
                        Ok(ColumnInfo {
                            name: row.get(0)?,
                            data_type: row.get(1)?,
                            nullable: row.get(2)?,
                        })
                    })?
                    .collect::<Result<Vec<_>, _>>()?;
                Ok(TableInfo {
                    row_count: count_rows(conn, &name)?,
                    name,
                    columns,
                })
            })
            .collect()
    })
}

pub fn get_all_indices() -> Result<Vec<IndexInfo>> {
    with_db(|conn| {
        let indices = conn
            .prepare("SELECT index_name, table_name, expressions FROM duckdb_indexes()")?
            .query_map([], |row| {
                let expressions: String = row.get(2)?;
                Ok(IndexInfo {
                    index_name: row.get(0)?,
                    table_name: row.get(1)?,
                    column_names: expressions
                        .trim_matches(|c| c == '[' || c == ']')
                        .split(',')
                        .map(|c| c.trim().trim_matches(|q| q == '"' || q == '\'').to_string())
                        .collect(),
                })
            })?
            .collect::<Result<Vec<_>, _>>()?;
        Ok(indices)
    })
}

pub fn create_table_index(table_name: String, column_name: String) -> Result<()> {
    with_db(|conn| {
        conn.execute_batch(&format!(
            "CREATE INDEX {} ON {} ({});",
            ident(&format!("idx_{table_name}_{column_name}")),
            ident(&table_name),
            ident(&column_name)
        ))?;
        Ok(())
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn imports_parquet_then_queries_and_indexes_it() {
        let file = std::env::temp_dir().join(format!("it's-{}.parquet", std::process::id()));
        let path = file.to_string_lossy().to_string();
        init_database(String::new()).unwrap();
        run_query(format!(
            "COPY (SELECT i AS id, CASE WHEN i = 0 THEN NULL ELSE 'n' || i END AS name, \
             DATE '2026-01-01' AS day FROM range(600) t(i)) TO {} (FORMAT parquet)",
            literal(&path)
        ))
        .unwrap();

        assert_eq!(import_parquet_file(path, "my table".into()).unwrap(), 600);

        let result = run_query("SELECT * FROM \"my table\" ORDER BY id".into()).unwrap();
        assert_eq!(result.columns, ["id", "name", "day"]);
        assert_eq!(result.row_count, 600);
        assert_eq!(result.rows.len(), MAX_ROWS);
        assert_eq!(result.rows[0], ["0", "NULL", "2026-01-01"]);

        create_table_index("my table".into(), "id".into()).unwrap();
        let indices = get_all_indices().unwrap();
        assert_eq!(indices[0].column_names, ["id"]);

        let tables = get_all_tables().unwrap();
        assert_eq!(tables[0].name, "my table");
        assert_eq!(tables[0].columns.len(), 3);
        assert!(run_query("SELECT * FROM missing".into()).is_err());
        std::fs::remove_file(file).unwrap();
    }
}
