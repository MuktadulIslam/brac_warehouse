BEGIN;
ROLLBACK;

UPDATE c4_lh_batch_session_attendance a
SET package_id = b.final_approved_package
FROM c4_livelihood_option_selection b
WHERE  a.member_id = b.item_id AND a.package_id <> b.final_approved_package
  AND b.final_approved_package IS NOT NULL;



SELECT a.member_id, a.package_id, b.final_approved_package
FROM c4_lh_batch_session_attendance a
         LEFT JOIN c4_livelihood_option_selection b ON a.member_id = b.item_id
WHERE a.package_id <> b.final_approved_package
  AND b.final_approved_package IS NOT NULL;



WITH expected_sessions AS (SELECT a.member_id, a.package_id, string_agg(s.id || ':T', ',') member_attendance
                           FROM c4_lh_batch_session_attendance a
                                    JOIN (SELECT * FROM enterprise_c4_training_session ORDER BY session ASC) s
                                         ON s.master_id = a.package_id
                           GROUP BY a.member_id, a.package_id),

     recorded AS (SELECT a.id                                     as attendance_id,
                         a.member_attendance,
                         a.member_id,
                         a.package_id,
                         SPLIT_PART(TRIM(t.token), ':', 1)        AS session_id,
                         UPPER(SPLIT_PART(TRIM(t.token), ':', 2)) AS flag
                  FROM c4_lh_batch_session_attendance a
                           CROSS JOIN LATERAL UNNEST(STRING_TO_ARRAY(COALESCE(a.member_attendance, ''), ',')) AS t (token)
                  WHERE a.is_deleted IS NOT TRUE
                    AND TRIM(t.token) <> ''
                    AND POSITION(':' IN t.token) > 0),

     final_result AS (SELECT r.attendance_id,
                             r.member_id,
                             es.member_attendance as new_member_attendance,
                             r.member_attendance as old_member_attendance
                      FROM expected_sessions es
                               JOIN recorded r ON r.member_id = es.member_id
                      WHERE es.member_attendance NOT ILIKE '%' || r.session_id || '%'
                      GROUP BY r.attendance_id, r.member_id, es.member_attendance, r.member_attendance)


-- SELECT * FROM final_result;
-- COMMIT;
UPDATE c4_lh_batch_session_attendance a
SET member_attendance = b.new_member_attendance
FROM final_result b
WHERE  a.id = b.attendance_id;