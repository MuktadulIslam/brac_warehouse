-- ==========================================================================================================================================================================
--     Table Structure
-- ==========================================================================================================================================================================
-- create table house_hold_member_catchment_migrations_list
-- (
--     hhm_id,
--     participant_id,
--     hh_id,
--     current_catchment_id,
--     new_catchment_id,
--     new_club_id,
--     new_group_id,
--     new_vsla_group_id
-- );
--
-- create table house_hold_catchment_migrations_list
-- (
--     hh_id,
--     current_catchment_id,
--     new_catchment_id
-- );

-- $$$$$$$$$$$ For Cohort-4 Those 8 table need to update $$$$$$$$$$$
-- 1. house_hold
-- 2. house_hold_member
-- 3. aim_c4_hh_survey
-- 4. aim_c4_hhm_survey
-- 5. aim_c4_enrollment
-- 6. aim_c4_hhm_correction
-- 7. survey
-- 8. participant_group_member
-- 9. participant_group_exit


-- ==========================================================================================================================================================================
--     Instructions
-- ==========================================================================================================================================================================
-- 1. First create a catchment in that name in 'catchment' table    (If not already created)
-- 2. Then add the new catchment in 'catchment_community_type_mapping' table    (If not already created)
-- 4. Finally map the new catchment with 'branch_office_village_mapping' table  (If not already created)

-- ==========================================================================================================================================================================
-- TO IDENTIFY WHICH MEMBER CAN BE ADDED INTO THE GROUP
-- ==========================================================================================================================================================================
-- CREATE TABLE temporary.abc AS
-- WITH current_counts AS (
--     SELECT pgm.group_id, COUNT(*) AS member_count
--     FROM participant_group_member pgm
--     WHERE pgm.group_id IN (
--         SELECT DISTINCT new_group_id
--         FROM temporary.house_hold_member_catchment_migrations_list
--     )
--     GROUP BY pgm.group_id
-- ),
-- ranked AS (
--     SELECT
--         m.hhm_id,
--         m.is_original,
--         m.new_group_id,
--         COALESCE(c.member_count, 0) AS current_count,
--         ROW_NUMBER() OVER (
--             PARTITION BY m.new_group_id
--             ORDER BY m.is_original DESC NULLS LAST, m.hhm_id
--         ) AS rn
--     FROM temporary.house_hold_member_catchment_migrations_list m
--     LEFT JOIN current_counts c ON c.group_id = m.new_group_id
--     -- WHERE NOT EXISTS (SELECT 1 FROM participant_group_member x
--     --                   WHERE x.group_id = m.new_group_id AND x.<member_col> = m.hhm_id)
-- )
-- SELECT
--     hhm_id,
--     is_original,
--     new_group_id,
--     current_count,
--     rn,
--     GREATEST(35 - current_count, 0) AS available_slots,
--     CASE
--         WHEN rn <= GREATEST(35 - current_count, 0) THEN 'INSERT'
--         ELSE 'MANUAL'
--     END AS action
-- FROM ranked
-- ORDER BY new_group_id, rn;







-- ==========================================================================================================================================================================
--     1. House Hold Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    hh.id,
    hh.house_hold_serial_number,
    hh.catchment_id       AS current_catchment_id_actual,
    m.current_catchment_id AS current_catchment_id_expected,
    m.new_catchment_id,
    hh.answer::jsonb ? 'catchment_id'  AS has_catchment_id_key,
    hh.answer::jsonb ? '_catchment_id' AS has_underscore_catchment_id_key
FROM house_hold hh
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = hh.id AND hh.catchment_id <> m.new_catchment_id
ORDER BY hh.house_hold_serial_number;


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.house_hold_backup_catchment_migration_13_10_2026_muktadul AS
SELECT hh.*
FROM house_hold hh
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = hh.id AND hh.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.house_hold_backup_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE house_hold hh
SET catchment_id = m.new_catchment_id,
    answer = CASE
        WHEN hh.answer::jsonb ? 'catchment_id' THEN
            jsonb_set(
                hh.answer::jsonb,
                '{catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        WHEN hh.answer::jsonb ? '_catchment_id' THEN
            jsonb_set(
                hh.answer::jsonb,
                '{_catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        ELSE hh.answer
    END,
    last_modified_time = now(),
    last_modified_by = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_catchment_migrations_list m
WHERE m.hh_id = hh.id AND hh.catchment_id <> m.new_catchment_id;

-- 4. VALIDATION — run after COMMIT
SELECT hh.id,
       hh.house_hold_serial_number,
       hh.catchment_id,
       hh.answer::jsonb->>'catchment_id'  AS answer_catchment_id,
       hh.answer::jsonb->>'_catchment_id' AS answer_underscore_catchment_id,
       m.new_catchment_id,
       hh.last_modified_time,
       hh.last_modified_by
FROM house_hold hh
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = hh.id AND hh.catchment_id <> m.new_catchment_id;

-- review the affected row count reported by the UPDATE before committing
COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong


-- ==========================================================================================================================================================================
--     2. House Hold Member Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    hhm.id,
    hhm.member_name,
    hhm.catchment_id       AS current_catchment_id_actual,
    m.current_catchment_id AS current_catchment_id_expected,
    m.new_catchment_id,
    m.new_club_id,
    hhm.answer::jsonb ? 'catchment_id'  AS has_catchment_id_key,
    hhm.answer::jsonb ? '_catchment_id' AS has_underscore_catchment_id_key
FROM house_hold_member hhm
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = hhm.id AND hhm.catchment_id <> m.new_catchment_id;

-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.house_hold_member_catchment_migration_13_10_2026_muktadul AS
SELECT hhm.*
FROM house_hold_member hhm
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = hhm.id AND hhm.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.house_hold_member_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE house_hold_member hhm
SET catchment_id = m.new_catchment_id,
    answer = CASE
        WHEN hhm.answer::jsonb ? 'catchment_id' THEN
            jsonb_set(
                hhm.answer::jsonb,
                '{catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        WHEN hhm.answer::jsonb ? '_catchment_id' THEN
            jsonb_set(
                hhm.answer::jsonb,
                '{_catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        ELSE hhm.answer
    END,
    last_modified_time = now(),
    last_modified_by = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_member_catchment_migrations_list m
WHERE m.hhm_id = hhm.id AND hhm.catchment_id <> m.new_catchment_id;


-- 4. VALIDATION — run after COMMIT
SELECT hhm.id,
       hhm.member_name,
       hhm.catchment_id,
       hhm.answer::jsonb->>'catchment_id'  AS answer_catchment_id,
       hhm.answer::jsonb->>'_catchment_id' AS answer_underscore_catchment_id,
       m.new_catchment_id,
       hhm.last_modified_time,
       hhm.last_modified_by
FROM house_hold_member hhm
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = hhm.id AND hhm.catchment_id <> m.new_catchment_id;

-- review the affected row count reported by the UPDATE before committing
COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong


-- ==========================================================================================================================================================================
--    3. aim_c4_hh_survey Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    ahs.id,
    ahs.catchment_id       AS current_catchment_id_actual,
    m.current_catchment_id AS current_catchment_id_expected,
    m.new_catchment_id
FROM aim_c4_hh_survey ahs
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.aim_c4_hh_survey_catchment_migration_13_10_2026_muktadul AS
SELECT ahs.*
FROM aim_c4_hh_survey ahs
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.aim_c4_hh_survey_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE aim_c4_hh_survey ahs
SET catchment_id       = m.new_catchment_id,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_catchment_migrations_list m
WHERE m.hh_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- 4. VALIDATION — run after COMMIT
SELECT ahs.id,
       ahs.catchment_id,
       m.new_catchment_id,
       ahs.last_modified_time,
       ahs.last_modified_by
FROM aim_c4_hh_survey ahs
JOIN temporary.house_hold_catchment_migrations_list m ON m.hh_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- review the affected row count reported by the UPDATE before committing
-- COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong




-- ==========================================================================================================================================================================
--    4. aim_c4_hhm_survey Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    ahs.id,
    ahs.catchment_id       AS current_catchment_id_actual,
    m.current_catchment_id AS current_catchment_id_expected,
    m.new_catchment_id,
    m.new_club_id
FROM aim_c4_hhm_survey ahs
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.aim_c4_hhm_survey_catchment_migration_13_10_2026_muktadul AS
SELECT ahs.*
FROM aim_c4_hhm_survey ahs
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.aim_c4_hhm_survey_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE aim_c4_hhm_survey ahs
SET catchment_id       = m.new_catchment_id,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_member_catchment_migrations_list m
WHERE m.hhm_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- 4. VALIDATION — run after COMMIT
SELECT ahs.id,
       ahs.catchment_id,
       m.new_catchment_id,
       ahs.last_modified_time,
       ahs.last_modified_by
FROM aim_c4_hhm_survey ahs
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahs.id AND ahs.catchment_id <> m.new_catchment_id;


-- review the affected row count reported by the UPDATE before committing
-- COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong




-- ==========================================================================================================================================================================
--    5. aim_c4_enrollment Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    ae.id,
    ae.item_id,
    ae.catchment_id         AS current_catchment_id_actual,
    m.current_catchment_id  AS current_catchment_id_expected,
    m.new_catchment_id
FROM aim_c4_enrollment ae
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id;


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.aim_c4_enrollment_catchment_migration_13_10_2026_muktadul AS
SELECT ae.*
FROM aim_c4_enrollment ae
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.aim_c4_enrollment_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE aim_c4_enrollment ae
SET catchment_id       = m.new_catchment_id,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_member_catchment_migrations_list m
WHERE m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id;


-- 4. VALIDATION — run after COMMIT
SELECT ae.id,
       ae.item_id,
       ae.catchment_id,
       m.new_catchment_id,
       ae.last_modified_time,
       ae.last_modified_by
FROM aim_c4_enrollment ae
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id;

-- review the affected row count reported by the UPDATE before committing
COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong




-- ==========================================================================================================================================================================
--    6. aim_c4_hhm_correction Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT
    ahc.id,
    ahc.item_id,
    ahc.catchment_id        AS current_catchment_id_actual,
    m.current_catchment_id  AS current_catchment_id_expected,
    m.new_catchment_id
FROM aim_c4_hhm_correction ahc
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahc.item_id AND ahc.catchment_id <> m.new_catchment_id;


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.aim_c4_hhm_correction_catchment_migration_13_10_2026_muktadul AS
SELECT ahc.*
FROM aim_c4_hhm_correction ahc
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahc.item_id AND ahc.catchment_id <> m.new_catchment_id;

SELECT * FROM bak.aim_c4_hhm_correction_catchment_migration_20_08_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE aim_c4_hhm_correction ahc
SET catchment_id       = m.new_catchment_id,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_member_catchment_migrations_list m
WHERE m.hhm_id = ahc.item_id AND ahc.catchment_id <> m.new_catchment_id;


-- 4. VALIDATION — run after COMMIT
SELECT ahc.id,
       ahc.item_id,
       ahc.catchment_id,
       m.new_catchment_id,
       ahc.last_modified_time,
       ahc.last_modified_by
FROM aim_c4_hhm_correction ahc
JOIN temporary.house_hold_member_catchment_migrations_list m ON m.hhm_id = ahc.item_id AND ahc.catchment_id <> m.new_catchment_id;

-- review the affected row count reported by the UPDATE before committing
COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong



-- ==========================================================================================================================================================================
--    7. survey Table Update
-- ==========================================================================================================================================================================
-- 1. PREVIEW — check what will change before touching anything
SELECT ae.id,
       ae.item_id,
       ae.catchment_id                      AS current_catchment_id_actual,
       m.current_catchment_id               AS current_catchment_id_expected,
       m.new_catchment_id,
       ae.answer::jsonb ? 'catchment_id'    AS has_catchment_id_key,
       ae.answer::jsonb ? '_catchment_id'   AS has_underscore_catchment_id_key,
       ae.answer::jsonb ->> 'catchment_id'  AS answer_catchment_id,
       ae.answer::jsonb ->> '_catchment_id' AS answer_underscore_catchment_id
FROM survey ae
         JOIN temporary.house_hold_member_catchment_migrations_list m
              ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id
WHERE ae.survey_form_id IN
      ('042129c1b2bd49a78914ba42bc8b3c89', '7296f18ee5ae46289b23ac64f775cf9f', '37825c8b915c4020b494e8a85bcc916d',
       'ffdb498432b7478b8095774438919e8b');


-- 2. BACKUP — snapshot affected rows before mutating
CREATE TABLE bak.survey_catchment_migration_13_10_2026_muktadul AS
SELECT ae.*
FROM survey ae
         JOIN temporary.house_hold_member_catchment_migrations_list m
              ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id
WHERE ae.survey_form_id IN
      ('042129c1b2bd49a78914ba42bc8b3c89', '7296f18ee5ae46289b23ac64f775cf9f', '37825c8b915c4020b494e8a85bcc916d',
       'ffdb498432b7478b8095774438919e8b');

SELECT * FROM bak.survey_catchment_migration_15_09_2026_muktadul;


-- 3. UPDATE
BEGIN;

UPDATE survey ae
SET catchment_id = m.new_catchment_id,
    answer = CASE
        WHEN ae.answer::jsonb ? 'catchment_id' THEN
            jsonb_set(
                ae.answer::jsonb,
                '{catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        WHEN ae.answer::jsonb ? '_catchment_id' THEN
            jsonb_set(
                ae.answer::jsonb,
                '{_catchment_id}',
                to_jsonb(m.new_catchment_id::text),
                true
            )::text

        ELSE ae.answer
    END,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh_catchment_migrations'
FROM temporary.house_hold_member_catchment_migrations_list m
WHERE m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id AND ae.survey_form_id IN
      ('042129c1b2bd49a78914ba42bc8b3c89', '7296f18ee5ae46289b23ac64f775cf9f', '37825c8b915c4020b494e8a85bcc916d', 'ffdb498432b7478b8095774438919e8b');

-- review the affected row count reported by the UPDATE before committing
-- COMMIT;   -- uncomment once verified
-- ROLLBACK; -- use instead if something looks wrong

-- 4. VALIDATION — run after COMMIT
SELECT ae.id,
       ae.item_id,
       ae.catchment_id                      AS current_catchment_id_actual,
       m.current_catchment_id               AS current_catchment_id_expected,
       m.new_catchment_id,
       ae.answer::jsonb ? 'catchment_id'    AS has_catchment_id_key,
       ae.answer::jsonb ? '_catchment_id'   AS has_underscore_catchment_id_key,
       ae.answer::jsonb ->> 'catchment_id'  AS answer_catchment_id,
       ae.answer::jsonb ->> '_catchment_id' AS answer_underscore_catchment_id
FROM survey ae
         JOIN temporary.house_hold_member_catchment_migrations_list m
              ON m.hhm_id = ae.item_id AND ae.catchment_id <> m.new_catchment_id
WHERE ae.survey_form_id IN
      ('042129c1b2bd49a78914ba42bc8b3c89', '7296f18ee5ae46289b23ac64f775cf9f', '37825c8b915c4020b494e8a85bcc916d',
       'ffdb498432b7478b8095774438919e8b');

-- COMMIT;



-- ==========================================================================================================================================================================
--     8. Participant Group Member +  9. Participant Group Exit
-- ==========================================================================================================================================================================
-------------------------------------------------------------------- Step 1: INSERT the new pge rows from pgm   --------------------------------------------------------------------
BEGIN;
INSERT INTO participant_group_exit (
    id,
    group_id,
    member_id,
    exit_time,
    create_time,
    last_modified_time,
    is_deleted,
    exit_reason_id,
    created_by,
    last_modified_by,
    member_type,
    exit_status,
    participant_group_member_data,
    linked_group_id,
    fiscal_year_id,
    last_sync_time,
    rule_ids,
    rules
)
SELECT
    pgm.id::text,
    pgm.group_id,
    pgm.member_id,
    now(),
    now(),
    now(),
    false,
    '0c418d2fdc6243f798053ca7296e46f4',
    'stream_fresh_catchment_migrations',
    'stream_fresh_catchment_migrations',
    pgm.member_type,
    'DropOut',
    to_jsonb(pgm)::text,
    NULL,
    pgm.fiscal_year_id,
    now(),
    NULL,
    NULL
FROM participant_group_member pgm
JOIN temporary.house_hold_member_catchment_migrations_list f ON f.hhm_id = pgm.member_id;

SELECT * FROM participant_group_exit pge
JOIN temporary.house_hold_member_catchment_migrations_list f ON f.hhm_id = pge.member_id;

SELECT * FROM participant_group_member
WHERE member_id IN (
    SELECT hhm_id FROM temporary.house_hold_member_catchment_migrations_list
);

--------------------------------------------------------- Step 2: Deleting from the participant_group_member ---------------------------------------------------------
BEGIN;
DELETE  FROM participant_group_member
WHERE member_id IN (
    SELECT hhm_id FROM temporary.house_hold_member_catchment_migrations_list
);
COMMIT;
-- ROLLBACK;


-------------------------------------------------------------------- Step 3: INSERT the new pgm rows --------------------------------------------------------------------
BEGIN;

INSERT INTO participant_group_member (
    id, member_id, group_id, type, member_answers, member_data_id,
    member_serial, member_addition_date, create_time, last_modified_time,
    is_deleted, created_by, last_modified_by, validation_rule_id,
    member_type, linked_group_type_id, linked_group_id, meta_data,
    fiscal_year_id, approval_status, last_sync_time
)
SELECT
    get_guid(),
    hhm_id,
    new_group_id,
    NULL,
    NULL,
    NULL,
    participant_id,
    now(),                                  -- member_addition_date
    now(),                                  -- create_time
    now(),                                  -- last_modified_time
    false,                                  -- is_deleted
    'stream_fresh_catchment_migrations',
    'stream_fresh_catchment_migrations',
    NULL,
    'HouseHoldMember',
    NULL,
    NULL,
    NULL,
    pg.fiscal_year_id,
    'approved',
    NULL
FROM temporary.house_hold_member_catchment_migrations_list hhmcml
JOIN participant_group pg ON pg.id = hhmcml.new_group_id
WHERE new_group_id IS NOT NULL AND action = 'INSERT';

SELECT
    npgm.id AS new_pgm_id,
    npgm.member_id,
    npgm.group_id,
    pg.catchment_id,
    pg.service_point_id,
    pg.participant_group_type_id,
    npgm.approval_status,
    npgm.create_time
FROM participant_group_member npgm
JOIN temporary.house_hold_member_catchment_migrations_list f ON f.hhm_id = npgm.member_id AND f.new_group_id = npgm.group_id
JOIN participant_group pg ON pg.id = npgm.group_id
WHERE npgm.created_by = 'stream_fresh_catchment_migrations'
ORDER BY npgm.member_id;

COMMIT;