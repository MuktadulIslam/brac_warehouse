INSERT INTO participant_group_member (
    id, member_id, group_id, type, member_answers, member_data_id,
    member_serial, member_addition_date, create_time, last_modified_time,
    is_deleted, created_by, last_modified_by, validation_rule_id,
    member_type, linked_group_type_id, linked_group_id, meta_data,
    fiscal_year_id, approval_status, last_sync_time
)
SELECT
    get_guid(),
    r.member_id,
    r.group_id,
    r.type,
    r.member_answers,
    r.member_data_id,
    r.member_serial,
    now(),
    now(),
    now(),                                   -- last_modified_time
    false,                                   -- is_deleted
    'stream_fresh',
    'stream_fresh',                          -- last_modified_by
    r.validation_rule_id,
    r.member_type,
    r.linked_group_type_id,
    r.linked_group_id,
    r.meta_data,
    r.fiscal_year_id,
    'approved',
    NULL                                     -- last_sync_time (NULL so sync picks it up)
FROM participant_group_exit pge
CROSS JOIN LATERAL jsonb_populate_record(
    NULL::participant_group_member,
    pge.participant_group_member_data::jsonb
) AS r
WHERE pge.id = '3ce641f7d73f4068b6e2efe883e48e78';

---------------------------------------------------------------------------------------------------------------------------------------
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
    '23f22b68bb854ba0940a82a69d1eb3af',
    'stream_fresh',
    'stream_fresh',
    pgm.member_type,
    'DropOut',
    to_jsonb(pgm)::text,
    NULL,
    pgm.fiscal_year_id,
    now(),
    NULL,
    NULL
FROM participant_group_member pgm
WHERE id = '9138d3278464410ead8700e6bc928d8d';


BEGIN;
DELETE FROM participant_group_member pgm
WHERE id = '9138d3278464410ead8700e6bc928d8d';

COMMIT;