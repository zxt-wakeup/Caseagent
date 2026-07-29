--odps sql 
--********************************************************************--
--创建时间:2023-10-09 15:45:36
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--物料移动平均价
WITH price AS 
    (SELECT 
        a.matnr,a.bwkey,NVL(b.verpr,a.verpr) AS verpr,a.peinh
    FROM 
        (SELECT
        CAST(matnr AS INT) AS matnr,bwkey,verpr,peinh
    FROM udi.ods_caiwu_mbew_di
    WHERE   ds = MAX_PT ('udi.ods_caiwu_mbew_di')) a 
    LEFT JOIN 
        (SELECT
        CAST(matnr AS INT) AS matnr,bwkey,verpr,peinh
    FROM udi.ods_caiwu_mbew_di
    WHERE   ds = '${bizdate}') b  
    ON a.matnr = b.matnr AND a.bwkey = b.bwkey
    )
,store AS
    (SELECT  store_code
        ,store_name
        ,pos_store_id
        ,sap_store_id
        ,city_name
        ,code AS customer_code
        ,store_no
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '${bizdate}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '${bizdate}'
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,material_quantity AS 
    (SELECT * FROM alg_prd.dws_dish_use_material_df WHERE ds = '${bizdate}')
,real_material_quantity AS 
    (SELECT 
        a.store_code
        ,a.dish_code
        ,a.dish_unicode
        ,SUM(real_material_quantity * verpr) AS real_material_money
    FROM 
        (SELECT * FROM alg_prd.dws_dish_real_use_material_df WHERE ds = '${bizdate}') a
    INNER JOIN 
        store b 
    ON  a.store_code = b.store_code
    INNER JOIN 
        price c    
    ON  b.sap_store_id = c.bwkey AND a.material_code = c.matnr
    GROUP BY a.store_code,a.dish_code,a.dish_unicode
    )
INSERT OVERWRITE TABLE alg_prd.ads_dish_gross_profit_df PARTITION (ds = '${bizdate}')
SELECT 
    a.adb_time,a.dish_code
    ,MAX(a.dish_price) AS dish_price
    ,SUM(a.sale_quantity) AS sale_quantity
    ,SUM(NVL(a.sale_money,0)) AS sale_money
    ,MAX(c.verpr) AS verpr
    ,SUM(a.material_quantity * c.verpr) AS material_money
    ,1- (SUM(a.material_quantity * c.verpr) / SUM(a.sale_money)) AS gross_margin
    ,a.store_code
    ,SUM(d.real_material_money ) AS real_material_money
    ,1- (SUM(d.real_material_money ) / SUM(a.sale_money)) AS real_gross_margin

    --     a.adb_time,a.dish_code,a.dish_unicode
    -- ,a.dish_price
    -- ,a.sale_quantity
    -- ,NVL(a.sale_money,0)
    -- ,c.verpr
    -- ,a.material_quantity 
    -- ,a.material_quantity * c.verpr
    -- ,a.store_code
    -- ,d.real_material_money
FROM 
    material_quantity a 
LEFT JOIN 
    store b  
ON  a.store_code = b.store_code
LEFT JOIN 
    price c  
ON  b.sap_store_id = c.bwkey AND a.material_code = c.matnr
LEFT JOIN 
    real_material_quantity d 
ON  a.dish_code = d.dish_code AND a.store_code = d.store_code AND a.dish_unicode = d.dish_unicode
-- WHERE a.dish_code
-- = '09010232' 
-- AND a.store_code = '107515'
-- IN ('10020071',
-- '10020075',
-- '09010232',
-- '09010311',
-- '09010009') 
GROUP BY 
    a.adb_time,a.dish_code,a.store_code

;
