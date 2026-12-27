SELECT member_id,
       epm.id  as epm_id,
       es.name as session_name,
       es.sort_order_in_event,
       ep.is_executed,
       epm.group_id,
       SUM(CASE WHEN rv.is_review THEN 0 ELSE 1 END) OVER (
           PARTITION BY es.event_id
           ORDER BY es.sort_order_in_event, es.id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
           )   AS actual_sort_order,
       CASE
           WHEN epm.attendance::jsonb @> '[{"isPresent": true}]' THEN 1
           ELSE 0
           END as is_present

FROM cohort4_event_plan_member_view epm
         JOIN event_plan ep ON epm.event_plan_id = ep.id
         JOIN event_session_for_user esfu on ep.event_session_for_user_id = esfu.id
         JOIN event_session es ON esfu.event_session_id = es.id
         JOIN event e ON es.event_id = e.id
         CROSS JOIN
     LATERAL (
         SELECT COALESCE(
                        (NULLIF(es.setting, '')::jsonb ->> 'IsReviewSession')::boolean,
                        FALSE
                ) AS is_review
         ) rv
WHERE member_id = '35251594fc6b4ce1a4f94eac73fbb907'
  AND e.event_name ILIKE '%Curriculum%'
  AND NOT rv.is_review