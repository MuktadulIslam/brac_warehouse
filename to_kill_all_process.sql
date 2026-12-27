SELECT
    pg_terminate_backend(pid)
FROM
    pg_stat_activity
WHERE
    -- don't kill my own connection!
    pid <> pg_backend_pid()
    -- don't kill the connections to other databases
    AND datname = 'prod_brac_mne_raw_data';



--------------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------------
SELECT
    schemaname,
    viewname,
    definition
FROM pg_views
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
ORDER BY schemaname, viewname;

-----*---------------
SELECT
    format('DROP VIEW IF EXISTS %I.%I CASCADE;', schemaname, viewname) AS drop_stmt
FROM pg_views
WHERE schemaname NOT IN ('pg_catalog', 'information_schema');


------*---------------------------------
SELECT
    format('DROP MATERIALIZED VIEW IF EXISTS %I.%I CASCADE;', schemaname, matviewname) AS drop_stmt
FROM pg_matviews
WHERE schemaname NOT IN ('pg_catalog', 'information_schema');

DROP VIEW IF EXISTS dm_schema.dim_action_log CASCADE;
DROP VIEW IF EXISTS dm_schema.dim_asset CASCADE;
DROP VIEW IF EXISTS dm_schema.my_second_dbt_model CASCADE;
