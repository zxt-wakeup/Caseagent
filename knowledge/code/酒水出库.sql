--odps sql 
--********************************************************************--
--创建时间:2023-03-22 17:50:21
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH table AS 
    (SELECT 
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,IF (DATEDIFF(TO_DATE('20230312','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=7,2,1) AS type
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN '2023-02-27 08:00:00'
    AND '2023-03-13 08:00:00'
    GROUP BY 
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,IF (DATEDIFF(TO_DATE('20230312','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=7,2,1)  
    )
,sale AS 
    (SELECT 
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN '2023-03-13 08:00:00'
    AND '2023-03-20 08:00:00'
    GROUP BY 
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
, table1 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity) rn 
    FROM 
        table
    )
, table2 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity DESC) rn 
    FROM 
        table
    )
, shop AS 
    (SELECT 
        shopid,shopname,material_code,material_name
    FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = 'result' 
    AND shopname LIKE '西安%'
    GROUP BY 
        shopid,shopname,material_code,material_name
        )
-- SELECT a.*,b.sale_quantity,b.rn,b.type,b.busi_date,c.sale_quantity,c.rn,c.type,c.busi_date
-- FROM    
--     shop a
-- INNER JOIN 
--     table1 b
-- ON a.shopid = b.shop_id
-- AND a.material_code = b.material_code
-- INNER JOIN 
--     table2 c
-- ON a.shopid = c.shop_id
-- AND a.material_code = c.material_code
-- AND b.rn = c.rn 
-- AND b.type = c.type
-- where shopname = '西安三十一店' and material_name = '冰峰橙味汽水（330ML*24听/件）';





SELECT 
    a.shopname
    ,a.material_name
    ,ROUND(SUM(IF(b.rn<=2,b.sale_quantity,0))/4,2) AS avg_dailysales_low1
    ,ROUND(SUM(IF(c.rn<=2,c.sale_quantity,0))/4,2) AS avg_dailysales_high1
    ,ROUND(SUM(IF(b.rn<=4,b.sale_quantity,0))/8,2) AS avg_dailysales_low2
    ,ROUND(SUM(IF(c.rn<=3,c.sale_quantity,0))/6,2) AS avg_dailysales_high2
    ,MAX(NVL(d.sale_quantity,0)) sale_quantity20230313
    ,MAX(NVL(e.sale_quantity,0)) sale_quantity20230314
    ,MAX(NVL(f.sale_quantity,0)) sale_quantity20230315
    ,MAX(NVL(g.sale_quantity,0)) sale_quantity20230316
    ,MAX(NVL(h.sale_quantity,0)) sale_quantity20230317
    ,MAX(NVL(i.sale_quantity,0)) sale_quantity20230318
    ,MAX(NVL(j.sale_quantity,0)) sale_quantity20230319
FROM    
    shop a
INNER JOIN 
    table1 b
ON a.shopid = b.shop_id
AND a.material_code = b.material_code
INNER JOIN 
    table2 c
ON a.shopid = c.shop_id
AND a.material_code = c.material_code
AND b.rn = c.rn 
AND b.type = c.type

LEFT JOIN 
    sale d 
ON a.shopid = d.shop_id
AND a.material_code = d.material_code
AND d.busi_date = '20230313' 
LEFT JOIN 
    sale e 
ON a.shopid = e.shop_id
AND a.material_code = e.material_code
AND e.busi_date = '20230314' 
LEFT JOIN 
    sale f 
ON a.shopid = f.shop_id
AND a.material_code = f.material_code
AND f.busi_date = '20230315' 
LEFT JOIN 
    sale g 
ON a.shopid = g.shop_id
AND a.material_code = g.material_code
AND g.busi_date = '20230316' 
LEFT JOIN 
    sale h 
ON a.shopid = h.shop_id
AND a.material_code = h.material_code
AND h.busi_date = '20230317' 
LEFT JOIN 
    sale i 
ON a.shopid = i.shop_id
AND a.material_code = i.material_code
AND i.busi_date = '20230318' 
LEFT JOIN 
    sale j 
ON a.shopid = j.shop_id
AND a.material_code = j.material_code
AND j.busi_date = '20230319' 
GROUP BY 
    a.shopname
    ,a.material_name
;

