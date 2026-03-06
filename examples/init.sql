-- =============================================
-- Bootstrap: create database and sample table
-- =============================================

CREATE DATABASE IF NOT EXISTS local_db;
USE local_db;

CREATE TABLE IF NOT EXISTS sample_table (
    id   BIGINT,
    name STRING
) USING iceberg;

INSERT INTO sample_table VALUES
    (1, 'Alice'),
    (2, 'Bob'),
    (3, 'Charlie');

SELECT * FROM sample_table;

-- Show Iceberg metadata snapshots
SELECT * FROM local.local_db.sample_table.snapshots;
