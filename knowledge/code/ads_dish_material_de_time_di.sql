--@exclude_input=cmdm.dim_itm_dish
--odps sql 
--********************************************************************--
--创建时间:2022-12-26 18:53:14
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_dish_material_de_time_di PARTITION (ds = '${today}')
SELECT 
    DISTINCT 
    store_code
    --,a.dish_code
    ,b.material_code
    ,b.material_name
    ,''
    ,''
    ,''
    ,''
    -- ,CAST(NVL(IF(    
    --      NVL(IF(NVL(g.arrival_period,0) = 0,h.arrival_period,g.arrival_period),0) = 0
    --      ,i.arrival_period
    --      ,NVL(IF(NVL(g.arrival_period,0) = 0,h.arrival_period,g.arrival_period),0)
    --  ),0) AS INT) AS leading_time
    ,CAST(e.arrival_period AS INT) AS leading_time
    ,'${today}' AS calc_date
    ,GETDATE()
FROM 
    (SELECT 
        bom_relate_id,dish_code,ds
        ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC,bom_sort desc) rn 
    FROM 
        udi.src_aidish_pro_bom_area_df 
    WHERE
        ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    ) a 
INNER JOIN 
    (SELECT 
        bom_relate_id,material_code,material_name,stock_unit
    FROM 
        udi.src_aidish_pro_bom_stock_consume_df 
    WHERE 
        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
    GROUP BY 
        bom_relate_id,material_name,material_code,stock_unit
    ) b
ON  a.bom_relate_id = b.bom_relate_id
AND a.rn = 1
INNER JOIN
    (SELECT
        store_code,dish_code,MAX(dish_type_parent_code) dish_type_parent_code,MAX(dish_type_parent_name) dish_type_parent_name
        FROM cmdm.dim_itm_dish
        WHERE  
            is_delete = 'N' 
        AND ds = MAX_PT('cmdm.dim_itm_dish')
        -- AND dish_type_parent_name = '酒水'
        GROUP BY 
            store_code,dish_code
        ) c 
ON a.dish_code = c.dish_code
INNER JOIN 
    (SELECT 
        source_code,sap_code
    FROM 
        udi.gyl_t_product_sku_3
    WHERE 
        ds = '${bizdate}'
    ) d 
ON  b.material_code = d.sap_code
INNER JOIN 
    (SELECT 
        sap_shop_code,ps_code
    FROM 
        udi.ods_aidish_td_shop_df
    WHERE ds = '${bizdate}'
    ) f 
ON  c.store_code = f.ps_code
INNER JOIN 
    (SELECT code,short_name,sap_code,arrival_period
    FROM udi.src_gyl_t_base_organization_df 
    WHERE ds = '${bizdate}'
    ) e 
ON  f.sap_shop_code = e.sap_code
-- LEFT JOIN 
--     (SELECT 
--         product_id,customer_id,arrival_period
--     FROM 
--         udi.src_shuhai_t_customer_product_period_rel_df
--     WHERE ds = '${bizdate}'
--     ) g 
-- ON  e.code = g.customer_id AND d.source_code = g.product_id
-- LEFT JOIN 
--     (SELECT 
--         shop_id,arrival_period
--     FROM 
--         udi.src_shuhai_t_shop_df
--     WHERE ds = '${bizdate}'
--     ) h 
-- ON  e.code = h.shop_id
-- LEFT JOIN 
--     (SELECT 
--         company_id,arrival_period
--     FROM 
--         udi.src_shuhai_t_company_df
--     WHERE ds = '${bizdate}'
--     ) i 
-- ON  e.code = i.company_id
-- WHERE --a.dish_code = '13040274'
-- --AND 
-- c.store_code = '107515'
;
