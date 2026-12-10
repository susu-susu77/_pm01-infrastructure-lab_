-- Учебные объекты ServicePro. Не изменяет public.tickets.
 BEGIN;
 CREATE SCHEMA IF NOT EXISTS s2_sp;
 CREATE TABLE IF NOT EXISTS s2_sp.work_orders (
   id integer PRIMARY KEY,
   unit_code text NOT NULL,
   equipment text NOT NULL,
   work_type text NOT NULL,
   status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed'))
 );
 INSERT INTO s2_sp.work_orders (id,unit_code,equipment,work_type)
SELECT * FROM (VALUES
   (1, :'unit_code', 'EQ-01', 'Диагностика'),
   (2, :'unit_code', 'EQ-02', 'Обслуживание')
) AS seed(id,unit_code,equipment,work_type)
WHERE NOT EXISTS (SELECT 1 FROM s2_sp.work_orders WHERE unit_code <> :'unit_code')
ON CONFLICT (id) DO NOTHING;
 COMMIT;
