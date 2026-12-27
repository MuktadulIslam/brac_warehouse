--################################################################################################################################################################################
--     duplicate evant_plan for groups
--################################################################################################################################################################################
-- CREATE TABLE temporary.event_plan_droppable_list AS
WITH duplicate_ep AS (SELECT es.id                                             AS session_id,
                             es.name                                           AS session_name,
                             COALESCE(
                                        (NULLIF(es.setting, '')::jsonb ->> 'IsReviewSession')::boolean,
                                        FALSE)         AS is_review,
                             ep.group_ids,
                             string_agg(DISTINCT ep.id::text, ',')             AS ep_ids,
                             string_agg(DISTINCT esfu.id::text, ',')           AS esfu_ids,
                             string_agg(DISTINCT esfu.catchment_id::text, ',') AS catchment_ids
                      FROM event_plan ep
                               JOIN event_session_for_user esfu ON ep.event_session_for_user_id = esfu.id
                               JOIN event_session es ON es.id = esfu.event_session_id
                               JOIN event e ON es.event_id = e.id
                               JOIN fiscal_year fy ON e.fiscal_year_id = fy.id AND fy.name = 'Cohort 4'
                      GROUP BY es.id, es.name, ep.group_ids
                      HAVING count(*) > 1)

SELECT *,
       priority <> 1 as is_droppable
FROM (SELECT d.session_id,
             d.session_name,
             d.is_review,
             d.group_ids as                                                                        group_id,
             u.ep_id,
             ep.create_time,
             ep.last_modified_time,
             ep.last_sync_time,
             row_number() over (partition by session_id, d.group_ids ORDER BY ep.create_time DESC) priority
      FROM duplicate_ep d
               CROSS JOIN LATERAL unnest(string_to_array(d.ep_ids, ',')) AS u(ep_id)
               JOIN event_plan ep ON ep.id = u.ep_id) x;



--################################################################################################################################################################################
--     evant_plan_member table update
--################################################################################################################################################################################

-- DROP TABLE IF EXISTS temporary.epm_attendance_merge;
-- CREATE TABLE temporary.epm_attendance_merge AS
WITH base AS (SELECT epm.id                             AS epm_id,
                     epm.fiscal_year_id,
                     epm.event_plan_id,
                     epdl.session_id,
                     epdl.session_name,
                     epm.member_id,
                     epm.attendance,
                     COALESCE(epdl.is_droppable, false) AS is_droppable,
                     epdl.is_review,
                     epdl.priority,
                     epm.attendance::jsonb              AS att

              FROM cohort4_event_plan_member_view epm
                       JOIN temporary.event_plan_droppable_list epdl
                            ON epm.event_plan_id = epdl.ep_id)
--      SELECT count(1) FROM base;     --  34677
        ,
     parsed AS (SELECT b.*,
                       COALESCE((b.att -> 0 ->> 'isPresent')::boolean, false)                       AS main_present,
                       COALESCE((SELECT bool_or((e ->> 'isPresent')::boolean)
                                 FROM jsonb_array_elements(b.att) e
                                 WHERE COALESCE((e ->> 'isReviewSession')::boolean, false)), false) AS review_present
                FROM base b),

     merged AS (SELECT p.*,
                       count(*) OVER w                  AS dup_count,
                       bool_or(NOT is_droppable) OVER w AS has_non_droppable,
                       (bool_or(main_present) OVER w
                           OR bool_or(review_present AND is_droppable) OVER w
                           )                            AS final_present
                FROM parsed p
                WINDOW w AS (PARTITION BY member_id, session_id))

SELECT m.*,
       jsonb_set(m.att, '{0,isPresent}', to_jsonb(m.final_present))::text AS new_attendance,
       CASE
           WHEN m.is_droppable THEN 'DELETE'
           WHEN NOT is_droppable -- only non-droppable plans
               AND dup_count > 1 -- only members with duplicate sessions
               AND main_present IS DISTINCT FROM final_present -- only rows that changed
               THEN 'UPDATE'
           WHEN m.att IS NULL OR jsonb_array_length(m.att) = 0 THEN 'MANUAL' -- can't patch empty attendance
           ELSE 'KEEP'
           END                                                            AS action
FROM merged m;
-- SELECT * FROM temporary.epm_attendance_merge WHERE action = 'UPDATE';


-------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     Backup
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- BEGIN;
CREATE TABLE bak.event_plan_member_attendance_merge_15_15_2026 AS
SELECT epm.*,
       m.action AS merge_action
FROM event_plan_member epm
         JOIN temporary.epm_attendance_merge m
              ON m.epm_id = epm.id
                  AND m.fiscal_year_id = epm.fiscal_year_id
WHERE m.action IN ('UPDATE', 'DELETE');

-- Check the backup
SELECT merge_action, count(*)
FROM bak.event_plan_member_attendance_merge_15_15_2026
GROUP BY merge_action;
-- COMMIT;


-------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     Update
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
BEGIN;
UPDATE event_plan_member epm
SET attendance         = m.new_attendance,
    last_modified_time = now(),
    last_modified_by   = 'stream_fresh'
FROM temporary.epm_attendance_merge m
WHERE epm.id = m.epm_id
  AND epm.fiscal_year_id = m.fiscal_year_id
  AND m.action = 'UPDATE';

-------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     Delete
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
DELETE
FROM event_plan_member epm
    USING temporary.epm_attendance_merge m
WHERE epm.id = m.epm_id
  AND epm.fiscal_year_id = m.fiscal_year_id
  AND m.action = 'DELETE';
-- ROLLBACK;
COMMIT;

-------------------------------------------------------------------------------------------------------------------------------------------------------------------
--     Checking
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
WITH base AS (SELECT epm.id                             AS epm_id,
                     epm.fiscal_year_id,
                     epm.event_plan_id,
                     epdl.session_id,
                     epdl.session_name,
                     epm.member_id,
                     epm.attendance,
                     COALESCE(epdl.is_droppable, false) AS is_droppable,
                     epdl.is_review,
                     epdl.priority,
                     epm.attendance::jsonb              AS att

              FROM cohort4_event_plan_member_view epm
                       JOIN temporary.event_plan_droppable_list epdl
                            ON epm.event_plan_id = epdl.ep_id)
--      SELECT count(1) FROM base;     --  34677
        ,
     parsed AS (SELECT b.*,
                       COALESCE((b.att -> 0 ->> 'isPresent')::boolean, false)                       AS main_present,
                       COALESCE((SELECT bool_or((e ->> 'isPresent')::boolean)
                                 FROM jsonb_array_elements(b.att) e
                                 WHERE COALESCE((e ->> 'isReviewSession')::boolean, false)), false) AS review_present
                FROM base b),

     merged AS (SELECT p.*,
                       count(*) OVER w                  AS dup_count,
                       bool_or(NOT is_droppable) OVER w AS has_non_droppable,
                       (bool_or(main_present) OVER w
                           OR bool_or(review_present AND is_droppable) OVER w
                           )                            AS final_present
                FROM parsed p
                WINDOW w AS (PARTITION BY member_id, session_id))

SELECT m.*

FROM merged m
WHERE m.is_droppable
   OR (
    NOT is_droppable -- only non-droppable plans
        AND dup_count > 1 -- only members with duplicate sessions
        AND main_present IS DISTINCT FROM final_present); -- only rows that changed




--################################################################################################################################################################################
--     evant_plan table update
--################################################################################################################################################################################
CREATE TABLE bak.event_plan_duplicate_remove_15_11_2026 AS
SELECT ep.* FROM event_plan ep
    WHERE ep.id IN (SELECT ep_id FROM temporary.event_plan_droppable_list epdl WHERE is_droppable);      -- 654

BEGIN;
DELETE FROM event_plan ep
    WHERE ep.id IN (SELECT ep_id FROM temporary.event_plan_droppable_list epdl WHERE is_droppable);      -- 654
ROLLBACK;
-- COMMIT;

