CREATE TABLE temporary.enrollment_data_update AS;
WITH age_group_member AS (SELECT DISTINCT ON (pgm.member_id) pgm.member_id,
                                                             pg.name  as group_name,
                                                             pgt.name as group_type
                          FROM participant_group_member pgm
                                   JOIN participant_group pg ON pg.id = pgm.group_id
                                   JOIN participant_group_type pgt ON pgt.id = pg.participant_group_type_id
                          WHERE pgt.name IN ('AG', 'VYA', 'YW', 'EA')
                          ORDER BY pgm.member_id, pgm.member_addition_date DESC),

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

                                 WHERE (ahs.age IS DISTINCT FROM ace.c4a_participant_age) AND ahs.is_member_enrolled = '1'),
--      WHERE (ahs.j3c IS DISTINCT FROM ace.c4b_age_group and ahs.age IS DISTINCT FROM ace.c4a_participant_age) AND ahs.is_member_enrolled = '1'),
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
SELECT * FROM temporary.enrollment_data_update WHERE current_hhm_age_group <> current_group_type;
SELECT * FROM temporary.enrollment_data_update WHERE current_hhm_age_group <> 'VYA';
SELECT * FROM temporary.enrollment_data_update WHERE current_hhm_age_group = 'VYA';
-- DELETE FROM temporary.enrollment_data_update WHERE current_hhm_age_group = 'VYA';
SELECT * FROM temporary.enrollment_data_update WHERE current_hhm_age_group <> current_group_type;


DROP TABLE temporary.enrollment_data_update_final_data;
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


SELECT
    id,
    c4b_age_group,
    CASE when c4b_age_group = '3' then 'YW' when c4b_age_group = '1' then 'VYA' when c4b_age_group = '4' then 'EA' when c4b_age_group = '2' then 'AG' END AS c4b_age_group_text,
    CASE when e10_aim_support_track = '4' then 'Need BM check'
        when e10_aim_support_track = '6' then 'N/A'
        when e10_aim_support_track = '2' then 'AIM Education: Enrolled or Re-Enrolled, then financial support or AEP'
        when e10_aim_support_track = '1' then 'AIM Education: Financial Support '
        when e10_aim_support_track = '5' then 'Livelihood' END AS e10_aim_support_track_text,
    e10_aim_support_track
    FROM enrolment_freature.aim_c4_enrollment_23_09_2026;

SELECT
    id,
    c4b_age_group,
    CASE when c4b_age_group = '3' then 'YW' when c4b_age_group = '1' then 'VYA' when c4b_age_group = '4' then 'EA' when c4b_age_group = '2' then 'AG' END AS c4b_age_group_text,
    CASE when e10_aim_support_track = '4' then 'Need BM check'
        when e10_aim_support_track = '6' then 'N/A'
        when e10_aim_support_track = '2' then 'AIM Education: Enrolled or Re-Enrolled, then financial support or AEP'
        when e10_aim_support_track = '1' then 'AIM Education: Financial Support '
        when e10_aim_support_track = '5' then 'Livelihood' END AS e10_aim_support_track_text,
    e10_aim_support_track
FROM aim_c4_enrollment where item_id in ('6ffbde1a546d4fde95ab3dd7c6333694', '7dcab6a1e37d44099932d3e515a1bd5a', '498cbbf0950a4e5cba3f183370dd9837');

SELECT
    distinct
    CASE when c4b_age_group = '3' then 'YW' when c4b_age_group = '1' then 'VYA' when c4b_age_group = '4' then 'EA' when c4b_age_group = '2' then 'AG' END AS c4b_age_group_text,
    CASE when e10_aim_support_track = '4' then 'Need BM check'
        when e10_aim_support_track = '6' then 'N/A'
        when e10_aim_support_track = '2' then 'AIM Education: Enrolled or Re-Enrolled, then financial support or AEP'
        when e10_aim_support_track = '1' then 'AIM Education: Financial Support '
        when e10_aim_support_track = '5' then 'Livelihood' END AS e10_aim_support_track_text
FROM aim_c4_enrollment; where item_id in ('6ffbde1a546d4fde95ab3dd7c6333694', '7dcab6a1e37d44099932d3e515a1bd5a', '498cbbf0950a4e5cba3f183370dd9837');


SELECT c4b_age_group, e10_aim_support_track, count(1)  FROM aim_c4_enrollment group by c4b_age_group, e10_aim_support_track;

SELECT id, c4b_age_group, e10_aim_support_track, last_modified_time, last_modified_by  FROM aim_c4_enrollment WHERE c4b_age_group  in ('3', '4') AND e10_aim_support_track IN ('1','2','4');
UPDATE aim_c4_enrollment
SET e10_aim_support_track = '5',
    last_modified_by= 'stream_fresh',
    last_modified_time = now()
WHERE c4b_age_group  in ('3', '4') AND e10_aim_support_track IN ('1','2','4');


SELECT * FROM house_hold_member
