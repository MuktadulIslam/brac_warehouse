----------------------------Member got multiple package-----------------------
SELECT item_id as member_id, count(distinct enterprise) as multiple_package_count
FROM asset_transfer at
         JOIN fiscal_year fy ON at.fiscal_year_id = fy.id
WHERE fy.name = 'Cohort 4'
GROUP BY at.item_id
HAVING count(distinct enterprise) > 1;


---------------------Asset distributed member but not Assigned to any batch-----------------------
WITH regular_members AS (SELECT DISTINCT atr.item_id AS member_id
                         FROM asset_transfer atr
                                  JOIN enterprise e ON e.id = atr.enterprise
                                  JOIN fiscal_year fy ON fy.id = e.fiscal_year_id
                         WHERE fy.name = 'Cohort 4'
                           AND e.enterprise_livelihood_option NOT IN (
                                                                      '432313e2-5df5-465d-acb5-76a5c969bae8',
                                                                      'ba203fd5-e078-4951-9436-39344cff7e33',
                                                                      'bc71602d-ee4f-4042-8a38-f1a570087446')),
     batched_members AS (SELECT DISTINCT btrim(x) AS member_id
                         FROM livelihood_batch_creation lbc
                                  CROSS JOIN LATERAL unnest(string_to_array(lbc.batch_participants, ',')) AS x)
SELECT rm.member_id
FROM regular_members rm
WHERE NOT EXISTS (SELECT 1
                  FROM batched_members bm
                  WHERE bm.member_id = rm.member_id::text);


---------------------Asset distributed member but not Assigned to any batch-----------------------
SELECT * FROM customdataset.c4_livelihood_eligible_participants;
SELECT * FROM custom_dataset WHERE web_query ILIKE '%c4_livelihood_eligible_participants%';

SELECT * FROM survey_form;
SELECT * FROM process where step_config ILIKE '%6f49a098a8d648c78f9a4435153cab27%';
SELECT * FROM
-- IPA - VSLA
-- Non IPA - Age group
--  Education and Livelihood
-- AIM_VSLA for mentor
