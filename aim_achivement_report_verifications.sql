-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_8996e3ea-365f-47ce-b2e7-ce23941cfd0d
SELECT sum(number_of_hh_surveyed_eligible_participants) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 193305
SELECT count(distinct house_hold_member_id) FROM reporting_schema.aim_c4_hh_data_with_hhm WHERE eligible_for_aim_text = 'Eligible';      -- 193305


-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_48490624-70ec-43fc-a31b-46654d0f96c2
SELECT sum(number_of_participants_enrolled) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 158995
SELECT count(distinct id) FROM reporting_schema.survey_aim_c4_enrollment WHERE fiscal_year = 'Cohort 4';        -- 158995


-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_30d2b82b-c48a-4d04-b7af-5261567e4bc5
SELECT sum(number_of_club_formed) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 1048
SELECT count(distinct group_service_point_id) FROM dm_schema.participant_group_member WHERE fiscal_year_name = 'Cohort 4' AND group_service_point_type_name = 'Club'
AND group_type_name IN ('VYA','AG', 'YW', 'EA');   -- 1048


-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_30d2b82b-c48a-4d04-b7af-5261567e4bc5
SELECT sum(number_of_participants_dropped_out_in_club_groups) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 3381
SELECT count(distinct member_id) FROM dm_schema.participant_group_member
WHERE fiscal_year_name = 'Cohort 4' AND dropped_out = 'yes' AND group_type_name IN ('AG', 'EA', 'VSLA_IPA', 'VYA', 'YW');    -- 3380


-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_efc8f89f-a067-4a89-ad41-2e2e10dea5a0
SELECT sum(number_of_participants_at_risk_of_dropout) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 11260
SELECT count(1) FROM (
SELECT member_id
FROM dm_schema.participant_group_member_session_wise_attendance_details
WHERE fiscal_year_name = 'Cohort 4' AND is_present_text = 'No'
AND event_type_name = 'Club based'
AND is_executed
AND is_curriculum_delivery_session
AND dropped_out = 'no'
AND NOT is_review_session
GROUP BY member_id HAVING count(1)>=3)x;    -- 11255


-- https://binsight.brac.net/admin/CustomModule/_d4ee9ce3-5004-463e-95ef-cb38a24c7e61/custom/_2521e456-9bca-49d3-893c-26cdf6682dfd
SELECT sum(number_of_participant_approved_lh_package) FROM reporting_schema.aim_achievement_report WHERE fiscal_year = 'Cohort 4';        -- 84588
SELECT count(distinct participant_id) FROM reporting_schema.survey_c4_livelihood_option_selection sc4los
WHERE is_active_participant AND "Final approved package" IS NOT NULL AND house_hold_serial_number IS NOT  NULL;


