--odps sql 
--********************************************************************--
--写一个Hive SQL，从订单表 edw_prd.dwd_trd_pos_bill_di 里返回2023年1月份所有 曾经连续7天及以上 订单数在500桌以上 的门店store_code
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base1 AS 
    (SELECT 
        store_code,ds
        ,ROW_NUMBER() OVER(PARTITION BY store_code ORDER BY ds) rn
    FROM 
        edw_prd.dwd_trd_pos_bill_di
    WHERE 
        SUBSTR(ds,1,6) = '202301'
    GROUP BY 
        store_code,ds
    HAVING SUM(busi_table_cou) > 500
    )
, base2 AS 
    (SELECT 
        store_code
    FROM 
        base1
    GROUP BY 
        store_code,ds - rn
    HAVING COUNT(1) >= 7
    )
SELECT 
    store_code 
FROM 
    base2
GROUP BY 
    store_code 

;