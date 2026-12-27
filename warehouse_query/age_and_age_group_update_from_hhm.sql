CREATE TABLE temporary.enrollment_data_update AS
WITH age_group_member AS (SELECT DISTINCT ON (pgm.member_id) pgm.member_id,
                                                             pg.name  as group_name,
                                                             pgt.name as group_type
                          FROM participant_group_member pgm
                                   JOIN participant_group pg ON pg.id = pgm.group_id
                                   JOIN participant_group_type pgt ON pgt.id = pg.participant_group_type_id
                          WHERE pgt.name IN ('AG', 'VYA', 'YW', 'EA')
                          ORDER BY pgm.member_id, pgm.member_addition_date DESC),
e
     hhm_data_need_to_update AS (SELECT hhm.fiscal_year_id,
                                        hhm.id                                    AS hhm_id,
                                        ace.id                                    AS enrollment_id,
                                        -- Combined Mismatch Description Flag --
                                        CASE
                                            WHEN ahs.age IS DISTINCT FROM ace.c4a_participant_age
                                                AND ahs.j3c IS DISTINCT FROM ace.c4b_age_group
                                                THEN 'Age and Age Group Mismatched'
                                            WHEN ahs.age IS DISTINCT FROM ace.c4a_participant_age
                                                THEN 'Age Mismatched'
                                            WHEN ahs.j3c IS DISTINCT FROM ace.c4b_age_group
                                                THEN 'Age Group Mismatched'
                                            ELSE 'Matched'
                                            END                                   AS mismatch_status,
                                        ahs.is_member_enrolled                    AS is_member_enrolled,
                                        hhm.age                                   AS hhm_crrent_age,
                                        ace.c4a_participant_age                   AS enrollment_age,

                                        hhm.census_update_record::jsonb ->> 'age' AS age_before_enrolment,
                                        ace.c4a_participant_age                   AS enrolment_age,
                                        hhm.census_update_record::jsonb ->> 'j3c' AS age_group_before_enrolment,
                                        hhm.answer::jsonb ->> 'j3c'               AS age_group_after_enrolment,
                                        ace.c4b_age_group                         AS enrolment_age_group,
                                        CASE hhm.answer::jsonb ->> 'j3c'
                                            WHEN '1' THEN 'VYA'
                                            WHEN '2' THEN 'AG'
                                            WHEN '3' THEN 'YW'
                                            WHEN '4' THEN 'EA'
                                            END                                   AS current_hhm_age_group,
                                        agm.group_name                            AS current_group_name,
                                        agm.group_type                            AS current_group_type
                                 FROM house_hold_member hhm
                                          JOIN aim_c4_hhm_survey ahs ON ahs.id = hhm.id
                                          JOIN (SELECT DISTINCT ON (item_id) *
                                                FROM aim_c4_enrollment
                                                ORDER BY item_id, last_modified_time DESC) ace ON ace.item_id = hhm.id
                                          LEFT JOIN age_group_member agm ON agm.member_id = hhm.id

                                 WHERE (ahs.age IS DISTINCT FROM ace.c4a_participant_age)
                                   AND ahs.is_member_enrolled = '1'),
     -- WHERE (ahs.j3c IS DISTINCT FROM ace.c4b_age_group and ahs.age IS DISTINCT FROM ace.c4a_participant_age) AND ahs.is_member_enrolled = '1')
-- WHERE (ahs.j3c::text <> ace.c4b_age_group and ahs.age::text <> ace.c4a_participant_age::text) AND ahs.is_member_enrolled = '1')

     final_data AS (SELECT hhm.*,
                           ev.event_names
                    FROM hhm_data_need_to_update hhm
                             LEFT JOIN LATERAL (
                        SELECT string_agg(DISTINCT e.event_name, ', ') AS event_names
                        FROM event_plan_member epm
                                 JOIN event_plan ep ON ep.id = epm.event_plan_id
                                 JOIN event_session_for_user esfu ON esfu.id = ep.event_session_for_user_id
                                 JOIN event_session es ON es.id = esfu.event_session_id
                                 JOIN event e ON e.id = es.event_id
                        WHERE e.event_name ILIKE '%Curriculum%'
                          AND epm.member_id = hhm.hhm_id
                          AND epm.fiscal_year_id = hhm.fiscal_year_id
                        ) ev ON TRUE)

SELECT *
FROM final_data;

-- DROP TABLE temporary.enrollment_data_update;

SELECT * FROM temporary.enrollment_data_update;


CREATE TABLE temporary.enrollment_data_update_final_data AS
SELECT hhm_id,
       hhm_crrent_age as currect_age,
        age_group_after_enrolment as actual_age_group,
        CASE
WHEN COALESCE(hhm_crrent_age::integer,age_before_enrolment::integer) BETWEEN 12 AND 14 THEN '1'
WHEN COALESCE(hhm_crrent_age::integer,age_before_enrolment::integer) BETWEEN 15 AND 17 THEN '2'
WHEN COALESCE(hhm_crrent_age::integer,age_before_enrolment::integer) BETWEEN 18 AND 24 THEN '3'
WHEN COALESCE(hhm_crrent_age::integer,age_before_enrolment::integer) BETWEEN 25 AND 35 THEN '4'
            END as abc
FROM temporary.enrollment_data_update;

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     house_hold_member
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1a. PREVIEW
SELECT hhm.id, hhm.fiscal_year_id,
       hhm.age                     AS cur_age,
       hhm.answer::jsonb ->> 'age' AS cur_answer_age,
       hhm.answer::jsonb ->> 'j3c' AS cur_answer_j3c,
       edufd.currect_age           AS new_age,
       edufd.actual_age_group      AS new_j3c
FROM house_hold_member hhm
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = hhm.id
WHERE (edufd.currect_age IS NOT NULL AND (
            hhm.age IS DISTINCT FROM edufd.currect_age
         OR hhm.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text))
   OR (edufd.actual_age_group IS NOT NULL
         AND hhm.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group);

-- 1b. BACKUP (affected rows only, full row)
CREATE TABLE enrolment_freature.house_hold_member_23_09_2026_2 AS
SELECT hhm.*
FROM house_hold_member hhm
WHERE EXISTS (
    SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
    WHERE edufd.hhm_id = hhm.id
      AND (   (edufd.currect_age IS NOT NULL AND (
                    hhm.age IS DISTINCT FROM edufd.currect_age
                 OR hhm.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text))
           OR (edufd.actual_age_group IS NOT NULL
                 AND hhm.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group)));

SELECT count(*) FROM enrolment_freature.house_hold_member_23_09_2026_2;  -- should equal preview count

-- 1c. UPDATE
BEGIN;

UPDATE house_hold_member hhm
SET age    = COALESCE(edufd.currect_age, hhm.age),
    answer = (
        COALESCE(hhm.answer::jsonb, '{}'::jsonb)
        || jsonb_strip_nulls(jsonb_build_object(
               'age', CASE WHEN jsonb_typeof(hhm.answer::jsonb -> 'age') = 'number'
                           THEN to_jsonb(edufd.currect_age)
                           ELSE to_jsonb(edufd.currect_age::text) END,
               'j3c', edufd.actual_age_group))
    )::text
FROM temporary.enrollment_data_update_final_data edufd
WHERE hhm.id = edufd.hhm_id
  AND (   (edufd.currect_age IS NOT NULL AND (
                hhm.age IS DISTINCT FROM edufd.currect_age
             OR hhm.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text))
       OR (edufd.actual_age_group IS NOT NULL
             AND hhm.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group));
-- UPDATE row count should equal backup count

COMMIT;  -- or ROLLBACK;




-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     aim_c4_hhm_survey
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2a. PREVIEW
SELECT hhm.id, hhm.age AS cur_age, hhm.j3c AS cur_j3c,
       edufd.currect_age, edufd.actual_age_group
FROM aim_c4_hhm_survey hhm
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = hhm.id
WHERE (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
   OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group);

-- 2b. BACKUP
CREATE TABLE enrolment_freature.aim_c4_hhm_survey_23_09_2026_2 AS
SELECT hhm.*
FROM aim_c4_hhm_survey hhm
WHERE EXISTS (
    SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
    WHERE edufd.hhm_id = hhm.id
      AND (   (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
           OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group)));

SELECT count(*) FROM enrolment_freature.aim_c4_hhm_survey_23_09_2026_2;

-- 2c. UPDATE
BEGIN;

UPDATE aim_c4_hhm_survey hhm
SET age = COALESCE(edufd.currect_age, hhm.age),
    j3c = COALESCE(edufd.actual_age_group, hhm.j3c)
FROM temporary.enrollment_data_update_final_data edufd
WHERE hhm.id = edufd.hhm_id
  AND (   (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
       OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group));

COMMIT;  -- or ROLLBACK;




-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     aim_c4_hhm_correction
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3a. PREVIEW
SELECT hhm.id, hhm.item_id, hhm.age AS cur_age, hhm.j3c AS cur_j3c,
       edufd.currect_age AS new_age, edufd.actual_age_group AS new_j3c
FROM aim_c4_hhm_correction hhm
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = hhm.item_id
WHERE (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
   OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group);

-- 3b. BACKUP
CREATE TABLE enrolment_freature.aim_c4_hhm_correction_23_09_2026_2 AS
SELECT hhm.*
FROM aim_c4_hhm_correction hhm
WHERE EXISTS (
    SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
    WHERE edufd.hhm_id = hhm.item_id
      AND (   (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
           OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group)));

SELECT count(*) FROM enrolment_freature.aim_c4_hhm_correction_23_09_2026_2;

-- 3c. UPDATE
BEGIN;

UPDATE aim_c4_hhm_correction hhm
SET age = COALESCE(edufd.currect_age, hhm.age),
    j3c = COALESCE(edufd.actual_age_group, hhm.j3c)
FROM temporary.enrollment_data_update_final_data edufd
WHERE hhm.item_id = edufd.hhm_id
  AND (   (edufd.currect_age      IS NOT NULL AND hhm.age IS DISTINCT FROM edufd.currect_age)
       OR (edufd.actual_age_group IS NOT NULL AND hhm.j3c IS DISTINCT FROM edufd.actual_age_group));

COMMIT;  -- or ROLLBACK;



-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     aim_c4_enrollment
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4a. PREVIEW
SELECT e.id, e.item_id,
       e.c4a_participant_age AS cur_age, e.c4b_age_group AS cur_age_group,
       edufd.currect_age AS new_age, edufd.actual_age_group AS new_age_group
FROM aim_c4_enrollment e
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = e.item_id
WHERE (edufd.currect_age      IS NOT NULL AND e.c4a_participant_age IS DISTINCT FROM edufd.currect_age)
   OR (edufd.actual_age_group IS NOT NULL AND e.c4b_age_group       IS DISTINCT FROM edufd.actual_age_group);

-- 4b. BACKUP
CREATE TABLE enrolment_freature.aim_c4_enrollment_23_09_2026 AS
SELECT e.*
FROM aim_c4_enrollment e
WHERE EXISTS (
    SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
    WHERE edufd.hhm_id = e.item_id
      AND (   (edufd.currect_age      IS NOT NULL AND e.c4a_participant_age IS DISTINCT FROM edufd.currect_age)
           OR (edufd.actual_age_group IS NOT NULL AND e.c4b_age_group       IS DISTINCT FROM edufd.actual_age_group)));

SELECT count(*) FROM enrolment_freature.aim_c4_enrollment_23_09_2026;

-- 4c. UPDATE
BEGIN;

UPDATE aim_c4_enrollment e
SET c4a_participant_age = COALESCE(edufd.currect_age, e.c4a_participant_age),
    c4b_age_group       = COALESCE(edufd.actual_age_group, e.c4b_age_group)
FROM temporary.enrollment_data_update_final_data edufd
WHERE e.item_id = edufd.hhm_id
  AND (   (edufd.currect_age      IS NOT NULL AND e.c4a_participant_age IS DISTINCT FROM edufd.currect_age)
       OR (edufd.actual_age_group IS NOT NULL AND e.c4b_age_group       IS DISTINCT FROM edufd.actual_age_group));

COMMIT;  -- or ROLLBACK;



-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     survey
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4a. PREVIEW
SELECT s.id, s.fiscal_year_id, s.item_id,
       s.answer::jsonb ->> 'age' AS cur_age, s.answer::jsonb ->> 'j3c' AS cur_j3c,
       edufd.currect_age AS new_age, edufd.actual_age_group AS new_j3c
FROM survey s
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = s.item_id
WHERE s.survey_form_id = '7296f18ee5ae46289b23ac64f775cf9f'
  AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text)
       OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group));

SELECT s.id, s.fiscal_year_id, s.item_id,
       s.answer::jsonb ->> 'c4a_participant_age' AS cur_age,
       s.answer::jsonb ->> 'c4b_age_group'       AS cur_age_group,
       edufd.currect_age AS new_age, edufd.actual_age_group AS new_age_group
FROM survey s
JOIN temporary.enrollment_data_update_final_data edufd ON edufd.hhm_id = s.item_id
WHERE s.survey_form_id = '37825c8b915c4020b494e8a85bcc916d'
  AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'c4a_participant_age' IS DISTINCT FROM edufd.currect_age::text)
       OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'c4b_age_group'       IS DISTINCT FROM edufd.actual_age_group));




-- 4b. BACKUP (covers BOTH survey forms, steps 4 and 6)
CREATE TABLE enrolment_freature.survey_23_09_2026 AS
SELECT s.*
FROM survey s
WHERE (s.survey_form_id = '7296f18ee5ae46289b23ac64f775cf9f'
       AND EXISTS (
           SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
           WHERE edufd.hhm_id = s.item_id
             AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text)
                  OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group))))
   OR (s.survey_form_id = '37825c8b915c4020b494e8a85bcc916d'
       AND EXISTS (
           SELECT 1 FROM temporary.enrollment_data_update_final_data edufd
           WHERE edufd.hhm_id = s.item_id
             AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'c4a_participant_age' IS DISTINCT FROM edufd.currect_age::text)
                  OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'c4b_age_group'       IS DISTINCT FROM edufd.actual_age_group))));

SELECT survey_form_id, count(*)
FROM enrolment_freature.survey_23_09_2026
GROUP BY survey_form_id;  -- each count should match its preview (4a / 6a)

-- 4c. UPDATE
BEGIN;

UPDATE survey s
SET answer = (
        COALESCE(s.answer::jsonb, '{}'::jsonb)
        || jsonb_strip_nulls(jsonb_build_object(
               'age', CASE WHEN jsonb_typeof(s.answer::jsonb -> 'age') = 'number'
                           THEN to_jsonb(edufd.currect_age)
                           ELSE to_jsonb(edufd.currect_age::text) END,
               'j3c', edufd.actual_age_group))
    )::text
FROM temporary.enrollment_data_update_final_data edufd
WHERE s.survey_form_id = '7296f18ee5ae46289b23ac64f775cf9f'
  AND s.item_id = edufd.hhm_id
  AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'age' IS DISTINCT FROM edufd.currect_age::text)
       OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'j3c' IS DISTINCT FROM edufd.actual_age_group));


UPDATE survey s
SET answer = (
        COALESCE(s.answer::jsonb, '{}'::jsonb)
        || jsonb_strip_nulls(jsonb_build_object(
               'c4a_participant_age',
                   CASE WHEN jsonb_typeof(s.answer::jsonb -> 'c4a_participant_age') = 'number'
                        THEN to_jsonb(edufd.currect_age)
                        ELSE to_jsonb(edufd.currect_age::text) END,
               'c4b_age_group', edufd.actual_age_group))
    )::text
FROM temporary.enrollment_data_update_final_data edufd
WHERE s.survey_form_id = '37825c8b915c4020b494e8a85bcc916d'
  AND s.item_id = edufd.hhm_id
  AND (   (edufd.currect_age      IS NOT NULL AND s.answer::jsonb ->> 'c4a_participant_age' IS DISTINCT FROM edufd.currect_age::text)
       OR (edufd.actual_age_group IS NOT NULL AND s.answer::jsonb ->> 'c4b_age_group'       IS DISTINCT FROM edufd.actual_age_group));


COMMIT;  -- or ROLLBACK;




