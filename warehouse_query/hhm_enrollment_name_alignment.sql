WITH c4 AS (SELECT * FROM fiscal_year WHERE name = 'Cohort 4')

SELECT hhm.id, hhm.member_name, hhm_data.member_name, hhm.answer::jsonb ->> 'member_name' FROM house_hold_member hhm
JOIN c4 ON c4.id = hhm.fiscal_year_id
JOIN aim_c4_hhm_survey hhm_data ON hhm_data.id = hhm.id
WHERE hhm.member_name IS DISTINCT FROM hhm_data.member_name;

WITH c4 AS (SELECT * FROM fiscal_year WHERE name = 'Cohort 4')
SELECT hhm.id,
       hhm.member_name,
       hhm_data.member_name as ,
       hhm.answer::jsonb ->> 'member_name',
       hhm_data.j2a_member_first_name,
       hhm.answer::jsonb ->> 'j2a_member_first_name',
       hhm_data.j2a_member_last_name,
       hhm.answer::jsonb ->> 'j2a_member_other_name',
       hhm_data.j2a_member_other_name
FROM house_hold_member hhm
         JOIN c4 ON c4.id = hhm.fiscal_year_id
         JOIN aim_c4_hhm_survey hhm_data ON hhm_data.id = hhm.id
WHERE
    hhm.answer::jsonb ->> 'j2a_member_first_name' IS DISTINCT FROM hhm_data.j2a_member_first_name
   OR hhm.answer::jsonb ->> 'j2a_member_last_name' IS DISTINCT FROM hhm_data.j2a_member_last_name
    OR hhm.answer::jsonb ->> 'member_name' IS DISTINCT FROM hhm_data.member_name
   OR hhm.answer::jsonb ->> 'j2a_member_other_name' IS DISTINCT FROM hhm_data.j2a_member_other_name
   OR hhm.member_name IS DISTINCT FROM hhm_data.member_name;


SELECT member_name,
       hhm.answer::jsonb ->> 'j2a_member_first_name' as j2a_member_first_name,
       hhm.answer::jsonb ->> 'j2a_member_last_name' as j2a_member_last_name,
       ac4e.c3a_first_name,
       ac4e.c3b_second_name

FROM house_hold_member hhm
JOIN aim_c4_enrollment ac4e ON hhm.id = ac4e.item_id
WHERE regexp_replace(TRIM(member_name), '\s+', ' ', 'g')
      IS DISTINCT FROM
      regexp_replace(TRIM(ac4e.c3a_first_name || ' ' || ac4e.c3b_second_name), '\s+', ' ', 'g');





BEGIN;

DROP TABLE temporary.name_fix;
CREATE TABLE temporary.name_fix AS
WITH c4 AS (SELECT id FROM fiscal_year WHERE name = 'Cohort 4'),
     base AS (
         SELECT hhm.id,
                regexp_replace(btrim(hhm.member_name), '\s+', ' ', 'g') AS member_name,
                NULLIF(btrim(hhm.answer), '')::jsonb ->> 'j2a_member_other_name' AS other_name
         FROM house_hold_member hhm
                  JOIN c4 ON c4.id = hhm.fiscal_year_id
         WHERE NULLIF(btrim(hhm.member_name), '') IS NOT NULL
     )
SELECT id,
       member_name,
       btrim(p[1]) AS first_name,
       btrim(p[2]) AS last_name,
       other_name
FROM base,
     LATERAL (SELECT regexp_match(member_name, '^(\S+)\s*(.*)$') AS p) x;
COMMIT;
-- 0) Compute the target values once from house_hold_member
SELECT hhm.member_name,  hhm.answer::jsonb ->>'member_name', f.member_name,
       hhm.answer::jsonb ->>'j2a_member_first_name', f.first_name,
       hhm.answer::jsonb ->>'j2a_member_last_name', f.last_name

FROM house_hold_member hhm
JOIN temporary.name_fix f ON f.id = hhm.id
WHERE  hhm.id = f.id
  AND  NULLIF(btrim(hhm.answer), '') IS NOT NULL
  AND (hhm.member_name                            IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'member_name'           IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'j2a_member_first_name' IS DISTINCT FROM f.first_name
    OR hhm.answer::jsonb ->> 'j2a_member_last_name'  IS DISTINCT FROM f.last_name);


SELECT hhm.*
FROM house_hold_member hhm
JOIN temporary.name_fix f ON f.id = hhm.id
WHERE  hhm.id = f.id
  AND  NULLIF(btrim(hhm.answer), '') IS NOT NULL
  AND (hhm.member_name                            IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'member_name'           IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'j2a_member_first_name' IS DISTINCT FROM f.first_name
    OR hhm.answer::jsonb ->> 'j2a_member_last_name'  IS DISTINCT FROM f.last_name);


-- DROP TABLE bak.house_hold_member_c4_full_backup_23_09_2026;
CREATE TABLE bak.house_hold_member_c4_full_backup_23_09_2026 AS
SELECT hhm.* FROM house_hold_member hhm
JOIN fiscal_year fy ON hhm.fiscal_year_id = fy.id WHERE fy.name = 'Cohort 4';

CREATE TABLE bak.aim_c4_hhm_survey_full_backup_23_09_2026 AS
SELECT * FROM aim_c4_hhm_survey;

-- 1) Align house_hold_member (normalized member_name + answer JSON)
BEGIN;
UPDATE house_hold_member hhm
SET    member_name = f.member_name,
       answer = (
         hhm.answer::jsonb
         || jsonb_build_object(
              'member_name',           f.member_name,
              'j2a_member_first_name', f.first_name,
              'j2a_member_last_name',  f.last_name
            )
       )::text,
    last_modified_by= 'stream fresh',
    last_modified_time= now()
FROM   temporary.name_fix f
WHERE  hhm.id = f.id
  AND  NULLIF(btrim(hhm.answer), '') IS NOT NULL
  AND (hhm.member_name                            IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'member_name'           IS DISTINCT FROM f.member_name
    OR hhm.answer::jsonb ->> 'j2a_member_first_name' IS DISTINCT FROM f.first_name
    OR hhm.answer::jsonb ->> 'j2a_member_last_name'  IS DISTINCT FROM f.last_name);

SELECT * FROM bak.house_hold_member_c4_full_backup_23_09_2026 where id='e175efd025d54625a6411af463a3dc4d'

-- 2) Align aim_c4_hhm_survey to the same values
UPDATE aim_c4_hhm_survey s
SET    member_name           = f.member_name,
       j2a_member_first_name = f.first_name,
       j2a_member_last_name  = f.last_name,
       j2a_member_other_name = f.other_name
FROM   temporary.name_fix f
WHERE  s.id = f.id
  AND (s.member_name           IS DISTINCT FROM f.member_name
    OR s.j2a_member_first_name IS DISTINCT FROM f.first_name
    OR s.j2a_member_last_name  IS DISTINCT FROM f.last_name
    OR s.j2a_member_other_name IS DISTINCT FROM f.other_name);

-- 3) Verify: this should return 0 rows
WITH c4 AS (SELECT id FROM fiscal_year WHERE name = 'Cohort 4')
SELECT hhm.id, hhm.member_name, s.member_name
FROM house_hold_member hhm
JOIN c4 ON c4.id = hhm.fiscal_year_id
JOIN aim_c4_hhm_survey s ON s.id = hhm.id
WHERE hhm.answer::jsonb ->> 'j2a_member_first_name' IS DISTINCT FROM s.j2a_member_first_name
   OR hhm.answer::jsonb ->> 'j2a_member_last_name'  IS DISTINCT FROM s.j2a_member_last_name
   OR hhm.answer::jsonb ->> 'j2a_member_other_name' IS DISTINCT FROM s.j2a_member_other_name
   OR hhm.answer::jsonb ->> 'member_name'           IS DISTINCT FROM s.member_name
   OR hhm.member_name                               IS DISTINCT FROM s.member_name;

COMMIT;  -- or ROLLBACK if step 3 returns rows









CREATE TABLE bak.aim_c4_enrollment_name_alignment_23_09_2026 AS
SELECT ac4e.*
FROM house_hold_member hhm
JOIN aim_c4_enrollment ac4e ON hhm.id = ac4e.item_id
WHERE regexp_replace(TRIM(member_name), '\s+', ' ', 'g')
      IS DISTINCT FROM
      regexp_replace(TRIM(ac4e.c3a_first_name || ' ' || ac4e.c3b_second_name), '\s+', ' ', 'g');

BEGIN;


UPDATE aim_c4_enrollment e
SET    c3a_first_name  = hhm.answer::jsonb ->> 'j2a_member_first_name',
       c3b_second_name = hhm.answer::jsonb ->> 'j2a_member_last_name',
       last_modified_by= 'stream_fresh',
       last_modified_time= now()

FROM   bak.aim_c4_enrollment_name_alignment_23_09_2026 ac4e
JOIN house_hold_member hhm ON hhm.id = ac4e.item_id
WHERE ac4e.id = e.id
RETURNING e.item_id, e.c3a_first_name, e.c3b_second_name;

-- ROLLBACK ;
SELECT ac4e.*
FROM house_hold_member hhm
JOIN aim_c4_enrollment ac4e ON hhm.id = ac4e.item_id
WHERE regexp_replace(TRIM(member_name), '\s+', ' ', 'g')
      IS DISTINCT FROM
      regexp_replace(TRIM(ac4e.c3a_first_name || ' ' || ac4e.c3b_second_name), '\s+', ' ', 'g');

COMMIT;  -- or ROLLBACK




-- 1. BACKUP: snapshot survey rows before touching them
CREATE TABLE bak.survey_name_alignment_23_09_2026 AS
SELECT s.*
FROM survey s
JOIN bak.aim_c4_enrollment_name_alignment_23_09_2026 ac4e ON s.id = ac4e.id;


BEGIN;
-- 2. UPDATE
UPDATE survey s
SET    answer = jsonb_set(
                  jsonb_set(
                    s.answer::jsonb,
                    '{c3a_first_name}',
                    to_jsonb(hhm.answer::jsonb ->> 'j2a_member_first_name')
                  ),
                  '{c3b_second_name}',
                  to_jsonb(hhm.answer::jsonb ->> 'j2a_member_last_name')
                )::text,
       last_modified_by   = 'stream_fresh',
       last_modified_time = now()

FROM   bak.aim_c4_enrollment_name_alignment_23_09_2026 ac4e
JOIN   house_hold_member hhm ON hhm.id = ac4e.item_id
WHERE  ac4e.id = s.id
RETURNING s.id, s.answer::jsonb ->> 'c3a_first_name', s.answer::jsonb ->> 'c3b_second_name';


-- 3. VERIFY: compare new survey values against backup (before) values
SELECT s.id,
       hhm.answer::jsonb ->> 'j2a_member_first_name'  AS old_c3a_first_name,
       s.answer::jsonb     ->> 'c3a_first_name'  AS new_c3a_first_name,
       hhm.answer::jsonb ->> 'j2a_member_last_name' AS old_c3b_second_name,
       s.answer::jsonb     ->> 'c3b_second_name' AS new_c3b_second_name
FROM   survey s
JOIN   bak.aim_c4_enrollment_name_alignment_23_09_2026 ac4e ON s.id = ac4e.id
JOIN   house_hold_member hhm ON hhm.id = ac4e.item_id
WHERE  s.answer::jsonb ->> 'c3a_first_name'  IS DISTINCT FROM hhm.answer::jsonb ->> 'j2a_member_first_name'
   OR  s.answer::jsonb ->> 'c3b_second_name' IS DISTINCT FROM hhm.answer::jsonb ->> 'j2a_member_last_name';

-- ROLLBACK ;
COMMIT;  -- or ROLLBACK