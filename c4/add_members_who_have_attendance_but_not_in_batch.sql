DROP TABLE IF EXISTS _orphan_members;
CREATE TEMP TABLE _orphan_members AS;
WITH participants AS MATERIALIZED (
    SELECT b.id AS batch_id, btrim(p.member_id) AS member_id
    FROM livelihood_batch_creation b
    CROSS JOIN LATERAL unnest(string_to_array(b.batch_participants, ',')) AS p(member_id)
    WHERE btrim(p.member_id) <> ''
)

SELECT DISTINCT a.batch_id, a.member_id::text AS member_id
FROM c4_lh_batch_session_attendance a
LEFT JOIN participants p ON p.member_id = a.member_id
WHERE a.member_id IS NOT NULL AND p.batch_id IS NULL;


DROP TABLE IF EXISTS _batch_changes;
CREATE TEMP TABLE _batch_changes AS
WITH add_list AS (
    SELECT batch_id,
           string_agg(member_id, ',' ORDER BY member_id) AS new_members,
           count(*)                                       AS added_count
    FROM _orphan_members
    GROUP BY batch_id
)
SELECT b.id,
       al.added_count,
       b.batch_participants                                        AS old_participants,
       concat_ws(',', NULLIF(btrim(b.batch_participants), ''), al.new_members) AS new_participants,
       b.answer::jsonb ->> 'batch_participants'                    AS old_json_participants
FROM livelihood_batch_creation b
JOIN add_list al ON al.batch_id = b.id;

-- Preview
SELECT c.id,
       c.added_count,
       c.old_participants,
       c.new_participants,
       c.old_json_participants,
       jsonb_set(b.answer::jsonb, '{batch_participants}', to_jsonb(c.new_participants))::text AS new_answer
FROM _batch_changes c
JOIN livelihood_batch_creation b ON b.id = c.id
ORDER BY c.added_count DESC;


BEGIN;

CREATE TABLE bak.livelihood_batch_creation_26_11_2026_muktadul AS
SELECT b.*
FROM livelihood_batch_creation b
WHERE b.id IN (SELECT id FROM _batch_changes);

-- UPDATE livelihood_batch_creation b
-- SET batch_participants = c.new_participants,
--     answer             = jsonb_set(b.answer::jsonb, '{batch_participants}', to_jsonb(c.new_participants))::text,
--     last_modified_by   = 'stream_fresh',
--     last_modified_time = now()
-- FROM _batch_changes c
-- WHERE b.id = c.id;