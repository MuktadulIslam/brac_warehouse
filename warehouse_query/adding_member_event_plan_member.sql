-- member_id,                           group_id,                           upto_serial
-- 21ebf909917d4cfc86b619810a5d5aca,    1c379895698a4a33aa927886a3a75448,   6


----------------------------View/Verification----------------------------------
WITH epm AS (SELECT *
             FROM event_plan_member
             where fiscal_year_id = 'c97f2800bc114efaa9c08b99234ae801'
               AND member_id IN ('21ebf909917d4cfc86b619810a5d5aca'))

SELECT COALESCE(
               (NULLIF(es.setting, '')::jsonb ->> 'IsReviewSession')::boolean,
               FALSE) AS is_review,
    es.sort_order_in_event,
    epm.id, attendance
FROM epm
         JOIN public.event_plan ep on epm.event_plan_id = ep.id
         JOIN public.event_session_for_user esfu on ep.event_session_for_user_id = esfu.id
         JOIN event_session es ON esfu.event_session_id = es.id
         JOIN event e ON es.event_id = e.id
WHERE e.event_name ILIKE '%Curriculum%';


----------------------------Find those epm ids, which will be used to replicate for the members----------------------------------
WITH epm AS (SELECT *
             FROM event_plan_member
             where fiscal_year_id = 'c97f2800bc114efaa9c08b99234ae801' AND group_id='1c379895698a4a33aa927886a3a75448')

SELECT COALESCE(
               (NULLIF(es.setting, '')::jsonb ->> 'IsReviewSession')::boolean,
               FALSE) AS is_review,
    es.sort_order_in_event,
    epm.id,
    epm.attendance
FROM epm
         JOIN public.event_plan ep on epm.event_plan_id = ep.id
         JOIN public.event_session_for_user esfu on ep.event_session_for_user_id = esfu.id
         JOIN event_session es ON esfu.event_session_id = es.id
         JOIN event e ON es.event_id = e.id
WHERE e.event_name ILIKE '%Curriculum%' AND es.sort_order_in_event < 7;
-- WHERE epm.id IN ('7cb7a0aaa42b4b2e825161be2f1c5a2c', '7ad49a6aeed543c4987e861c467dee34', '38772bbfada64d37b84573e118760ff4');   -- Verify the epm ids


BEGIN;
INSERT INTO event_plan_member (
    id, event_plan_id, member_id, group_id, is_group, attendance, pre_test, post_test,
    survey_answers, member_data_id, create_time, last_modified_time, is_deleted,
    created_by, last_modified_by, answer, meta_data, fiscal_year_id, last_sync_time
)
SELECT
    get_guid() AS id,   -- new PK for each inserted row
    epm.event_plan_id,
    nm.member_id,                            -- the only thing actually changing
    epm.group_id,
    epm.is_group,
    epm.attendance,
    epm.pre_test,
    epm.post_test,
    epm.survey_answers,
    epm.member_data_id,
    now() AS create_time,
    NULL AS last_modified_time,
    epm.is_deleted,
    'stream_fresh',
    'stream_fresh',
    epm.answer,
    epm.meta_data,
    epm.fiscal_year_id,
    epm.last_sync_time
FROM event_plan_member epm
CROSS JOIN (
    VALUES
        ('21ebf909917d4cfc86b619810a5d5aca')
--         ('5f3c34f149514cb7982975b6108df6a1'),
--         ('89592c9dbd404b72982bc2f40e11cad6')
) AS nm(member_id)
WHERE epm.id IN (
    '41acdaf239e5476490083d41fed9c80f', '5248eb2d9b264a59bfbe43a5b7a03fb4', '2ecdefe0bcff420bbeeb1d9a4832a56b', '5f8fe9cce3e34348abc01b4c3528f89c', '87dd70030fda47cfa2cd5fb129185c2f', '9dba425507b4438fa6429076dd7ab8a1'
);
-- ROLLBACK;
COMMIT ;

SELECT id, attendance FROM event_plan_member where id in ('ea5ea9504e464954835f4112d5b9dc4c', '1ad462beee3848219e85cadc1ef9a771')





