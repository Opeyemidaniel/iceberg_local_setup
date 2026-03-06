"""
PySpark example: create, write, and read an Iceberg table using the
local Hadoop catalog configured in spark-defaults.conf.

Run inside the container:
    spark-submit /opt/examples/sample_pyspark.py
  or interactively:
    pyspark          # then paste the code below
"""

from pyspark.sql import SparkSession
from pyspark.sql.types import StructType, StructField, LongType, StringType

spark = SparkSession.builder.getOrCreate()

# ── 1. Create database and table ────────────────────────────────────
spark.sql("CREATE DATABASE IF NOT EXISTS local_db")
spark.sql("USE local_db")

spark.sql("""
    CREATE TABLE IF NOT EXISTS people (
        id   BIGINT,
        name STRING
    ) USING iceberg
""")

# ── 2. Insert data using SQL ────────────────────────────────────────
spark.sql("""
    INSERT INTO people VALUES
        (1, 'Alice'),
        (2, 'Bob'),
        (3, 'Charlie')
""")

# ── 3. Insert data using the DataFrame API ──────────────────────────
schema = StructType([
    StructField("id", LongType()),
    StructField("name", StringType()),
])

data = [(4, "Diana"), (5, "Eve")]
df = spark.createDataFrame(data, schema)
df.writeTo("local_db.people").append()

# ── 4. Read data back ───────────────────────────────────────────────
print("\n=== All rows in local_db.people ===")
spark.table("local_db.people").show()

# ── 5. Query Iceberg metadata ───────────────────────────────────────
print("=== Snapshot history ===")
spark.sql("SELECT * FROM local.local_db.people.snapshots").show(truncate=False)

print("=== Data files ===")
spark.sql("SELECT * FROM local.local_db.people.files").show(truncate=False)

# ── 6. Time-travel example ──────────────────────────────────────────
snapshots = (
    spark.sql("SELECT snapshot_id FROM local.local_db.people.snapshots ORDER BY committed_at")
    .collect()
)

if len(snapshots) >= 2:
    first_snapshot = snapshots[0]["snapshot_id"]
    print(f"\n=== Time-travel to first snapshot ({first_snapshot}) ===")
    spark.sql(f"""
        SELECT * FROM local.local_db.people
        VERSION AS OF {first_snapshot}
    """).show()

spark.stop()
