SELECT item_id, count(1) FROM aim_c4_enrollment group by item_id having count(1)>1;
SELECT s.item_id, count(1) FROM survey s WHERE survey_form_id='37825c8b915c4020b494e8a85bcc916d' group by s.item_id having count(1)>1;

DROP TABLE temporary.droppable_enrollment_data;
CREATE TABLE temporary.droppable_enrollment_data AS
SELECT * FROM (SELECT *, row_number() over (partition by item_id order by last_modified_time DESC ) r FROM aim_c4_enrollment)x WHERE r<>1;

CREATE TABLE bak.survey_aim_c4_enrollment_dedup_backup_21_09_2026 AS
-- INSERT INTO bak.survey_aim_c4_enrollment_dedup_backup_07_09_2026
SELECT s.* FROM survey s
JOIN temporary.droppable_enrollment_data ded ON s.id = ded.id;

-- INSERT INTO bak.aim_c4_enrollment_dedup_backup
INSERT INTO bak.aim_c4_enrollment_dedup_backup
SELECT s.* FROM aim_c4_enrollment s
JOIN temporary.droppable_enrollment_data ded ON s.id = ded.id;

BEGIN;
DELETE FROM survey s
USING temporary.droppable_enrollment_data ded
WHERE s.id = ded.id;
COMMIT;
--
BEGIN;
DELETE FROM aim_c4_enrollment s
USING temporary.droppable_enrollment_data ded
WHERE s.id = ded.id;
COMMIT;

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------




SELECT item_id, count(1) FROM aim_c4_enrollment group by item_id having count(1)>1;
SELECT item_id, count(1) FROM survey WHERE survey_form_id='37825c8b915c4020b494e8a85bcc916d' group by item_id having count(1)>1;

SELECT count(1) FROM survey WHERE survey_form_id='37825c8b915c4020b494e8a85bcc916d';        -- 157187
SELECT count(1) FROM survey s JOIN aim_c4_enrollment ac4e ON s.id = ac4e.id WHERE survey_form_id='37825c8b915c4020b494e8a85bcc916d';        -- 157100
SELECT count(1) FROM survey s JOIN aim_c4_enrollment ac4e ON s.id = ac4e.id;        -- 157100

INSERT INTO bak.survey_aim_c4_enrollment_dedup_backup_21_09_2026
SELECT s.* FROM survey s left join aim_c4_enrollment ac4e ON s.id = ac4e.id WHERE ac4e.id is null and survey_form_id='37825c8b915c4020b494e8a85bcc916d';
BEGIN;
DELETE FROM survey WHERE id IN (SELECT * FROM temporary.survey_data_delete);
COMMIT;



077ae2ddb64643b79aee5014b4277913
1cee02d89c714848ab6734fb46db10f0
7d0f0a52225d419aa8afd713f38816b7

SELECT item_id, c4a_participant_age, c4b_age_group, has_age_changed FROM aim_c4_enrollment where item_id in ('077ae2ddb64643b79aee5014b4277913', '1cee02d89c714848ab6734fb46db10f0', '7d0f0a52225d419aa8afd713f38816b7');
SELECT * FROM aim_c4_enrollment where item_id in ('077ae2ddb64643b79aee5014b4277913', '7d0f0a52225d419aa8afd713f38816b7');

-- 077ae2ddb64643b79aee5014b4277913    -> '690de4ed8671488ca556ec1617fa5137'
-- 077ae2ddb64643b79aee5014b4277913    -> 'fbb67104d4724e35bc8c2c364d52f131'
SELECT member_id, pg.name, pgt.name, pgm.member_addition_date FROM (SELECT * FROM participant_group_member WHERE member_id = '65603c9858a24900bfa2c9d082f8ebd3') pgm
JOIN participant_group pg ON pg.id = pgm.group_id
JOIN participant_group_type pgt ON pg.participant_group_type_id = pgt.id;

SELECT e.event_name, es.name, epm.attendance  FROM (SELECT * FROM event_plan_member WHERE member_id='65603c9858a24900bfa2c9d082f8ebd3') epm
JOIN event_plan ep ON epm.event_plan_id = ep.id
JOIN event_Session_for_user eSfu ON ep.event_session_for_user_id = eSfu.id
JOIN event_session es ON eSfu.event_session_id = es.id
JOIN event e ON es.event_id = e.id;



SELECT hhm.member_name,
       hhm.answer::jsonb ->> 'j2a_member_first_name',
       hhm.answer::jsonb ->> 'j2a_member_last_name',
       ac4e.c3a_first_name,
       ac4e.c3b_second_name,
       hhm.age,
       ac4e.c4a_participant_age,
       hhm.answer::jsonb ->> 'j3c',
       ac4e.c4b_age_group,
       ac4e.id,
       ac4e.last_modified_time,
       ac4e.last_modified_by
FROM house_hold_member hhm
         JOIN aim_c4_enrollment ac4e ON hhm.id = ac4e.item_id
WHERE hhm.id ='65603c9858a24900bfa2c9d082f8ebd3';

SELECT hhm.member_name,
       hhm.j2a_member_first_name,
       hhm.j2a_member_last_name,
       ac4e.c3a_first_name,
       ac4e.c3b_second_name,
       hhm.age,
       ac4e.c4a_participant_age,
       hhm.j3c,
       ac4e.c4b_age_group,
       ac4e.id,
       ac4e.last_modified_time,
       ac4e.last_modified_by
FROM aim_c4_hhm_survey hhm
         JOIN aim_c4_enrollment ac4e ON hhm.id = ac4e.item_id
WHERE hhm.id ='65603c9858a24900bfa2c9d082f8ebd3';



INSERT INTO bak.aim_c4_enrollment_dedup_backup;
SELECT * FROM bak.aim_c4_enrollment_dedup_backup where id='4eca99a7a3e241bc8fb4a282282de1b4';
INSERT INTO bak.survey_dedup_backup;
SELECT * FROM bak.survey_dedup_backup where id='4eca99a7a3e241bc8fb4a282282de1b4';

BEGIN;
DELETE FROM aim_c4_enrollment where id='4eca99a7a3e241bc8fb4a282282de1b4';
DELETE FROM survey where id='4eca99a7a3e241bc8fb4a282282de1b4';
COMMIT;


SELECT * FROM aim_c4_hhm_survey where id='1cee02d89c714848ab6734fb46db10f0';
SELECT * FROM house_hold_member where id='1cee02d89c714848ab6734fb46db10f0';
BEGIN;
COMMIT;
UPDATE aim_c4_hhm_survey
SET age = 23,
    j11_mothers_first_name= 'Eva ',
    j11_mothers_second_name = 'John Chan''ga ',
    mothers_name= 'Eva John Chan''ga ',
    j2a_member_other_name='Chan''ga ',
    j18 = NULL,
    j2a_member_first_name='Oliva ',
    j2a_member_last_name='John ',
    member_name='Oliva John ',
    last_modified_by='stream_fresh',
    last_modified_time=now()
where id='1cee02d89c714848ab6734fb46db10f0';

BEGIN;
COMMIT;
UPDATE house_hold_member
SET member_name='Oliva John ',
    last_modified_by='stream_fresh',
    last_modified_time=now()
where id='1cee02d89c714848ab6734fb46db10f0';


BEGIN;
UPDATE house_hold_member hhm
SET member_name = COALESCE(
        NULLIF(concat_ws(' ', ac4e.c3a_first_name, ac4e.c3b_second_name), ''),
        hhm.member_name),
    age         = COALESCE(ac4e.c4a_participant_age, hhm.age),
    answer      = (
        hhm.answer::jsonb
            || jsonb_strip_nulls(jsonb_build_object(
                'j2a_member_first_name', ac4e.c3a_first_name,
                'j2a_member_last_name', ac4e.c3b_second_name,
                'j3c', ac4e.c4b_age_group
                                 ))
        )::text,
    last_modified_by='stream_fresh',
    last_modified_time=now()
FROM aim_c4_enrollment ac4e
WHERE hhm.id = ac4e.item_id
  AND hhm.id = '65603c9858a24900bfa2c9d082f8ebd3';


UPDATE aim_c4_hhm_survey hhm
SET member_name           = COALESCE(
                                NULLIF(concat_ws(' ', ac4e.c3a_first_name, ac4e.c3b_second_name), ''),
                                hhm.member_name),
    j2a_member_first_name = COALESCE(ac4e.c3a_first_name, hhm.j2a_member_first_name),
    j2a_member_last_name  = COALESCE(ac4e.c3b_second_name, hhm.j2a_member_last_name),
    age                   = COALESCE(ac4e.c4a_participant_age, hhm.age),
    j3c                   = COALESCE(ac4e.c4b_age_group, hhm.j3c),
    last_modified_by='stream_fresh',
    last_modified_time=now()

FROM aim_c4_enrollment ac4e
WHERE hhm.id = ac4e.item_id
  AND hhm.id = '65603c9858a24900bfa2c9d082f8ebd3';

ROLLBACK;
-- Verify with your original SELECT, then:
COMMIT; -- or ROLLBACK;