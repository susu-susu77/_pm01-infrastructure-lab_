-- Учебные объекты TechStore. Не изменяет public.tickets.
 BEGIN;
 CREATE SCHEMA IF NOT EXISTS s2_ts;
 CREATE TABLE IF NOT EXISTS s2_ts.inventory (
   id integer PRIMARY KEY,
   unit_code text NOT NULL,
   sku text NOT NULL,
   product text NOT NULL,
   status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed'))
 );
 INSERT INTO s2_ts.inventory (id,unit_code,sku,product)
SELECT * FROM (VALUES
   (1, :'unit_code', 'SKU-01', 'Клавиатура'),
   (2, :'unit_code', 'SKU-02', 'Монитор')
) AS seed(id,unit_code,sku,product)
WHERE NOT EXISTS (SELECT 1 FROM s2_ts.inventory WHERE unit_code <> :'unit_code')
ON CONFLICT (id) DO NOTHING;
 COMMIT;
