DO $$
DECLARE r record; n bigint;
  v text := 'e2346df8-3904-48c7-a344-da1515dc6ca';
BEGIN
  FOR r IN
    SELECT c.table_schema, c.table_name, c.column_name
    FROM information_schema.columns c
    JOIN information_schema.tables t USING (table_schema, table_name)
    WHERE t.table_type = 'BASE TABLE'
      AND c.table_schema IN ('public', 'customdataset')
      AND c.data_type IN ('text', 'character varying')
  LOOP
    EXECUTE format('SELECT count(*) FROM %I.%I WHERE %I = $1',
                   r.table_schema, r.table_name, r.column_name)
      INTO n USING v;
    IF n > 0 THEN
      RAISE NOTICE '%.%.% -> % row(s)', r.table_schema, r.table_name, r.column_name, n;
    END IF;
  END LOOP;
END $$;