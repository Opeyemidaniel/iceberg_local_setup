# Local Spark + Iceberg Lab

A fully local Apache Spark 3.5 + Apache Iceberg environment running in Docker.
No AWS credentials, no S3, no Glue — everything stays on your machine.

## What's Inside

| Component       | Version | Notes                                   |
|-----------------|---------|-----------------------------------------|
| Apache Spark    | 3.5.3   | Pre-built with Hadoop 3                 |
| Apache Iceberg  | 1.5.2   | `iceberg-spark-runtime-3.5_2.12` JAR    |
| Java            | 17      | Eclipse Temurin                         |
| Python          | 3.x     | For PySpark                             |
| Catalog         | Hadoop  | Local filesystem at `/tmp/iceberg_warehouse` |

## Quick Start

### 1. Build and start the container

```bash
docker compose up -d --build
```

The first build downloads Spark and the Iceberg JAR (~350 MB). Subsequent
starts reuse the cached image.

### 2. Verify the container is running

```bash
docker compose ps
```

### 3. Launch a shell

Pick whichever interface you prefer:

**Spark SQL CLI** (interactive SQL):

```bash
docker exec -it spark-iceberg spark-sql
```

**PySpark** (Python REPL):

```bash
docker exec -it spark-iceberg pyspark
```

**spark-shell** (Scala REPL):

```bash
docker exec -it spark-iceberg spark-shell
```

**Plain bash** (for spark-submit or exploration):

```bash
docker exec -it spark-iceberg bash
```

### 4. Stop the environment

```bash
docker compose down        # stop, keep data
docker compose down -v     # stop AND delete warehouse volume
```

## Catalog Configuration

Everything is pre-configured in `conf/spark-defaults.conf`:

```properties
spark.sql.extensions                   org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions
spark.sql.catalog.local                org.apache.iceberg.spark.SparkCatalog
spark.sql.catalog.local.type           hadoop
spark.sql.catalog.local.warehouse      /tmp/iceberg_warehouse
spark.sql.defaultCatalog               local
```

- **Catalog name:** `local`
- **Type:** Hadoop (pure filesystem, no external metastore)
- **Warehouse path:** `/tmp/iceberg_warehouse` (backed by Docker volume)
- The `local` catalog is set as the default, so you can write `USE local_db`
  instead of `USE local.local_db`.

## Example Walkthrough

### Bootstrap with the included SQL script

```bash
docker exec -it spark-iceberg spark-sql -f /opt/examples/init.sql
```

This creates the `local_db` database, a `sample_table`, inserts three rows,
and runs a query.

### Spark SQL — manual session

```bash
docker exec -it spark-iceberg spark-sql
```

```sql
-- Create a database
CREATE DATABASE IF NOT EXISTS local_db;
USE local_db;

-- Create an Iceberg table
CREATE TABLE IF NOT EXISTS sample_table (
    id   BIGINT,
    name STRING
) USING iceberg;

-- Insert data
INSERT INTO sample_table VALUES (1, 'Alice'), (2, 'Bob'), (3, 'Charlie');

-- Read data
SELECT * FROM sample_table;

-- Iceberg metadata
SELECT * FROM local.local_db.sample_table.snapshots;
SELECT * FROM local.local_db.sample_table.history;

-- Schema evolution
ALTER TABLE sample_table ADD COLUMNS (email STRING);
INSERT INTO sample_table VALUES (4, 'Diana', 'diana@example.com');
SELECT * FROM sample_table;
```

### PySpark — DataFrame API

```bash
docker exec -it spark-iceberg pyspark
```

```python
spark.sql("CREATE DATABASE IF NOT EXISTS local_db")
spark.sql("USE local_db")

spark.sql("""
    CREATE TABLE IF NOT EXISTS people (
        id   BIGINT,
        name STRING
    ) USING iceberg
""")

# SQL insert
spark.sql("INSERT INTO people VALUES (1, 'Alice'), (2, 'Bob')")

# DataFrame insert
from pyspark.sql.types import StructType, StructField, LongType, StringType

schema = StructType([
    StructField("id", LongType()),
    StructField("name", StringType()),
])
df = spark.createDataFrame([(3, "Charlie")], schema)
df.writeTo("local_db.people").append()

# Read back
spark.table("local_db.people").show()
```

### PySpark — full script via spark-submit

```bash
docker exec -it spark-iceberg spark-submit /opt/examples/sample_pyspark.py
```

### spark-shell (Scala)

```bash
docker exec -it spark-iceberg spark-shell
```

```scala
spark.sql("CREATE DATABASE IF NOT EXISTS local_db")
spark.sql("USE local_db")

spark.sql("""
    CREATE TABLE IF NOT EXISTS items (
        id   BIGINT,
        name STRING
    ) USING iceberg
""")

spark.sql("INSERT INTO items VALUES (1, 'Widget'), (2, 'Gadget')")
spark.sql("SELECT * FROM items").show()
```

## Persistence

The warehouse directory `/tmp/iceberg_warehouse` is mounted as a Docker named
volume (`iceberg_warehouse`). Your databases, tables, and data files survive
container restarts.

To see the volume on the host:

```bash
docker volume inspect iceberg_local_setup_iceberg_warehouse
```

To wipe everything and start fresh:

```bash
docker compose down -v
```

## Spark UI

While a Spark application is running (e.g., an active `spark-sql` session),
the Spark UI is available at **http://localhost:4040**.

## Project Structure

```
.
├── Dockerfile                  # Spark 3.5.3 + Iceberg 1.5.2 image
├── docker-compose.yml          # Single-service compose with volume
├── conf/
│   └── spark-defaults.conf     # Hadoop catalog configuration
├── examples/
│   ├── init.sql                # Bootstrap SQL (database + sample table)
│   └── sample_pyspark.py       # Full PySpark example with time-travel
└── README.md
```

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `Table or view not found` | Make sure you ran `USE local_db;` first, or use the fully qualified name `local.local_db.table_name` |
| Spark UI not loading | The UI is only active while a Spark application is running |
| `ClassNotFoundException: ...iceberg...` | Rebuild the image: `docker compose build --no-cache` |
| Slow first query | Normal — the JVM and Spark are warming up on first execution |
| Permission denied on warehouse | Check the volume mount: `docker compose down -v && docker compose up -d` |
