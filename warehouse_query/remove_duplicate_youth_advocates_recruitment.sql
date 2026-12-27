SELECT * FROM advocacy_monitoring;
SELECT * FROM advocacy_monitoring_staff;
SELECT * FROM advocacy_monitoring_staff;

SELECT member_id, count(1), string_agg(id, ','), string_agg(distinct youth_advocate_ydc_member, ',')
FROM (SELECT id, youth_advocate_ydc_member, unnest(string_to_array(youth_advocates, ',')) as member_id
      FROM youth_advocates_recruitment) x
GROUP BY member_id, youth_advocate_ydc_member
having count(id) > 1;


-- DROP TABLE temporary.youth_advocates_recruitment_duplicate_remove;
CREATE TABLE temporary.youth_advocates_recruitment_duplicate_remove AS
SELECT id, r FROM (SELECT id,
       row_number() over (partition by youth_advocates,youth_advocate_ydc_member order by last_sync_time DESC) r
FROM youth_advocates_recruitment)x WHERE r<>1
ORDER BY id, r;


-----------------------Backup-----------------------------
CREATE TABLE bak.youth_advocates_recruitment_08_09_2026 AS
SELECT yar.* FROM youth_advocates_recruitment yar
JOIN temporary.youth_advocates_recruitment_duplicate_remove r ON yar.id = r.id;

-----------------------Delete-----------------------------
BEGIN;
DELETE FROM youth_advocates_recruitment s
USING temporary.youth_advocates_recruitment_duplicate_remove ded
WHERE s.id = ded.id;
COMMIT;


-- 0e0563d12158458d89a0ad79a44cdde0,"8d1a1660-d954-4252-8d2c-f8724e9b6547,af381beb-9d1e-404c-8683-1e2d58f94cb8"
-- 8dc02e494c3a4ab48554df2e3a872b02,"36e8fcef-ff12-403f-8aa7-27269365eba1,0ca765b0-e417-4b31-b654-bdbc64af6143"
-- a8854fc668f842d782bb489f4857bb41,"f5283749-2153-44b1-9314-37546aa2e618,7165e398-cf77-4b6f-816a-1e48de3d4a5b"
-- f7301f6956804f748375626c7a1bff88,"f5283749-2153-44b1-9314-37546aa2e618,6d63e1f7-d495-48db-8a3d-6c02faaaf7b9"
-- fe81b0680ce34d6d8de40a81e646b1c8,"080fd8d3-c0fa-4fef-a476-8ddf8c051bb1,0ca765b0-e417-4b31-b654-bdbc64af6143"

SELECT id, youth_advocates FROM youth_advocates_recruitment WHERE youth_advocates ILIKE '%0e0563d12158458d89a0ad79a44cdde0%';

INSERT INTO bak.youth_advocates_recruitment_08_09_2026
SELECT yar.* FROM youth_advocates_recruitment yar WHERE id IN ('8d1a1660-d954-4252-8d2c-f8724e9b6547','36e8fcef-ff12-403f-8aa7-27269365eba1', '7165e398-cf77-4b6f-816a-1e48de3d4a5b','6d63e1f7-d495-48db-8a3d-6c02faaaf7b9','080fd8d3-c0fa-4fef-a476-8ddf8c051bb1')
BEGIN;
DELETE FROM youth_advocates_recruitment yar WHERE id IN ('8d1a1660-d954-4252-8d2c-f8724e9b6547','36e8fcef-ff12-403f-8aa7-27269365eba1', '7165e398-cf77-4b6f-816a-1e48de3d4a5b','6d63e1f7-d495-48db-8a3d-6c02faaaf7b9','080fd8d3-c0fa-4fef-a476-8ddf8c051bb1')
COMMIT;


-----------------------Backup-----------------------------
CREATE TABLE bak.youth_advocates_recruitment_survey_data_08_09_2026 AS
SELECT s.*
FROM survey s
WHERE survey_form_id = '02d3f868048d401d958c645914a50600' AND s.id NOT IN (SELECT id FROM youth_advocates_recruitment);

-----------------------Delete-----------------------------
BEGIN;
DELETE FROM survey s
WHERE survey_form_id = '02d3f868048d401d958c645914a50600' AND s.id NOT IN (SELECT id FROM youth_advocates_recruitment);
COMMIT;


SELECT *
FROM survey s
JOIN youth_advocates_recruitment  yar ON yar.id = s.id;

SELECT *
FROM survey s
WHERE survey_form_id = '02d3f868048d401d958c645914a50600' AND s.id NOT IN (SELECT id FROM youth_advocates_recruitment);

SELECT * FROM youth_advocates_recruitment WHERE country_id='3';