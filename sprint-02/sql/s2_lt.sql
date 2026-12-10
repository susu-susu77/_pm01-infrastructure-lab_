-- Учебные объекты LogiTrans. Не изменяет public.tickets.
 BEGIN;
 CREATE SCHEMA IF NOT EXISTS s2_lt;
 CREATE TABLE IF NOT EXISTS s2_lt.shipments (
   id integer PRIMARY KEY,
   unit_code text NOT NULL,
   tracking text NOT NULL,
   destination text NOT NULL,
   status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed'))
 );
 INSERT INTO s2_lt.shipments (id,unit_code,tracking,destination)
SELECT * FROM (VALUES
   (1, :'unit_code', 'CARGO-01', 'Склад А'),
   (2, :'unit_code', 'CARGO-02', 'Склад Б')
) AS seed(id,unit_code,tracking,destination)
WHERE NOT EXISTS (SELECT 1 FROM s2_lt.shipments WHERE unit_code <> :'unit_code')
ON CONFLICT (id) DO NOTHING;
 COMMIT;
