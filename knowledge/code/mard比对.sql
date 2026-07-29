CREATE TABLE alg_prd_dev.mard_test AS 
SELECT *
FROM mard_old AS a
WHERE NOT EXISTS(
        SELECT 1
        FROM mard AS b  
        WHERE a.werks = b.werks
          AND a.matnr = b.matnr
          AND b.pt = 20240714
)
AND a.pt = 20240714
;
