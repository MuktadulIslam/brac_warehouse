
CREATE OR REPLACE FUNCTION pg_temp.is_json_doc(t text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
  RETURN t ~ '^\s*[\[{]' AND jsonb_typeof(t::jsonb) IN ('object', 'array');
EXCEPTION WHEN others THEN
  RETURN false;   -- invalid JSON
END $$;

-- 2) The scan
CREATE TABLE table_details_with_null_text2 AS
WITH params AS (
    SELECT 'strict $.** ? (@.type() == "string" && @ like_regex "^\\s*null\\s*$" flag "i")'::text AS jp
),
cols AS (
    SELECT c.relname                       AS table_name,
           a.attname                       AS column_name,
           bt.typname IN ('json', 'jsonb') AS is_json_col
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
    JOIN pg_type t      ON t.oid = a.atttypid
    JOIN pg_type bt     ON bt.oid = CASE WHEN t.typtype = 'd' THEN t.typbasetype ELSE t.oid END
    WHERE n.nspname = 'public'
      AND c.relkind IN ('r', 'p')
      AND NOT c.relispartition
      AND bt.typname IN ('text', 'varchar', 'bpchar', 'citext', 'json', 'jsonb')
),

tbl_sql AS (
    SELECT c.table_name,
           format($q$
               SELECT v.column_name, k.match_type,
                      count(*)           AS row_count,
                      sum(m.occ)::bigint AS occurrences
               FROM public.%I AS src
               CROSS JOIN LATERAL (VALUES %s) AS v(column_name, val, is_json_col)
               CROSS JOIN LATERAL (
                   SELECT CASE
                            WHEN NOT v.is_json_col AND lower(btrim(v.val)) = 'null' THEN 'PLAIN_VALUE'
                            WHEN pg_temp.is_json_doc(v.val)                          THEN 'JSON_ATTRIBUTE'
                          END AS match_type
               ) k
               CROSS JOIN LATERAL (
                   SELECT CASE k.match_type
                            WHEN 'PLAIN_VALUE'    THEN 1
                            WHEN 'JSON_ATTRIBUTE' THEN jsonb_array_length(
                                                         jsonb_path_query_array(v.val::jsonb, %L::jsonpath))
                            ELSE 0
                          END AS occ
               ) m
               WHERE m.occ > 0
               GROUP BY v.column_name, k.match_type
           $q$,
           c.table_name,
           string_agg(format('(%L, src.%I::text, %L::boolean)', c.column_name, c.column_name, c.is_json_col), ', '),
           p.jp) AS sql
    FROM cols c
    CROSS JOIN params p
    GROUP BY c.table_name, p.jp
)
SELECT t.table_name,
       x.column_name,
       x.match_type,
       x.row_count,
       x.occurrences
FROM tbl_sql t
CROSS JOIN LATERAL XMLTABLE(
         '/table/row'
         PASSING query_to_xml(t.sql, false, false, '')
         COLUMNS column_name text,
                 match_type  text,
                 row_count   bigint,
                 occurrences bigint
     ) AS x
ORDER BY t.table_name, x.column_name, x.match_type;

SELECT * FROM table_details_with_null_text;



-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     Update
-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION pg_temp.is_json_doc(t text) RETURNS boolean
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
  RETURN t ~ '^\s*[\[{]' AND jsonb_typeof(t::jsonb) IN ('object', 'array');
EXCEPTION WHEN others THEN
  RETURN false;   -- invalid JSON
END $$;

CREATE OR REPLACE FUNCTION pg_temp.try_jsonb(t text) RETURNS jsonb
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
  IF t !~ '^\s*[\[{]' THEN RETURN NULL; END IF;
  RETURN t::jsonb;
EXCEPTION WHEN others THEN
  RETURN NULL;   -- invalid JSON
END $$;


SELECT t.id,
       t.survey_form_id,
       kv ->> 'key' AS null_attribute,
       kv -> 'value' AS value
FROM survey t
CROSS JOIN LATERAL (SELECT pg_temp.try_jsonb(t.answer) AS doc) d
CROSS JOIN LATERAL jsonb_path_query(
    d.doc,
    'strict $.** ? (@.type() == "object").keyvalue() ? (@.value.type() == "string" && @.value like_regex "^\\s*null\\s*$" flag "i")'
) AS kv
WHERE d.doc IS NOT NULL;


-- BEGIN;
-- ROLLBACK;
-- UPDATE survey
-- SET answer = (
--         answer::jsonb || jsonb_build_object('g26', null)
--     )::text
-- --     ,
-- --     last_modified_by = 'stream_fresh',
-- --     last_modified_time = now()
-- -- WHERE id IN ('49873d03dc4e4d418ba396cef24ba2a3');
-- -- WHERE id IN ('12a7f866-b51e-11ee-b7c4-026162208a46');
-- -- WHERE id IN ('0bea1d74cf1d4103bac0282b99bcae84');
-- WHERE id IN ('f1a3ea97c5c84779aa2b59094051bc42', 'aa8ba319a4964200bfb3240a060aca53', 'b00157da8f034e269b807790056f1cd7', 'dc11cf9051c64341970db1afa98b48dc');

-- COMMIT;

-- BEGIN;
-- ROLLBACK;
-- UPDATE draft_survey_form
-- set attribute_display_setting = NULL,
--     last_modified_by = 'stream_fresh',
--     last_modified_time = now()
-- WHERE  lower(btrim(attribute_display_setting)) = 'null';
-- COMMIT;