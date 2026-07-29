--@exclude_input=alg_prd.ads_dish_material_stock_usage_di
--odps sql 
--********************************************************************--
--创建时间:2023-09-18 14:52:30
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 计算售价
-- 菜品销售明细门店维度，未汇总前
-- 售价计算方式：（出品金额 - 退菜金额）/（出品数量*规格转换系数 - 退菜数量*规格转换系数）
-- （各折扣段出品金额-退菜金额-赠菜金额-免单金额）/（出品数量-退菜数量）
WITH sale_price AS
(
    SELECT 
        busi_date,
        a.store_code,
        a.store_name,
        dish_type_children_code,
        dish_type_children_name,
        a.dish_code,
        dish_unicode,
        a.dish_name, 
        fact_sale_quantity as sale_quantity,
        fact_pay_money as sale_price
        -- round(fact_pay_money/fact_sale_quantity,2) as sale_price
    FROM 
    (
    SELECT 
    CONCAT(REPLACE(busi_date, '-', ''), '') as busi_date,
    store_code,
    store_name,
    dish_connect_stan_id,
    dish_code,
    dish_name, 
    sum(NVL(pay_money,0)) as fact_pay_money,
    sum(NVL(sale_quantity,0)-NVL(retreat_quantity,0)) as fact_sale_quantity
    -- ROUND(sum(NVL(pay_money,0)-NVL(retreat_money,0))/sum(NVL(sale_quantity,0)-NVL(retreat_quantity,0)),2) as sale_price -- 售价
    FROM 
    edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
    ds='${bizdate}'
    -- and store_code='102244'
    AND store_name  like '%北京%'
    -- and dish_code in ('09010311', '10020071', '10020075', '09010232', '09010009')
    and dish_code in ("03010027","09010232","09060100","70002045","03010013","10020071")
    GROUP by busi_date,store_code,store_name,dish_code,dish_name,dish_connect_stan_id,standard_id,standard_name
    ) a
    JOIN 
    (SELECT
        store_code,dish_type_children_code,mdm_dish_id,ds,dish_type_parent_name,dish_type_children_name,dish_unicode
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND is_sale = 'Y'
      AND dish_type IN ('1','2')
      AND ds = MAX_PT ('cmdm.dim_itm_dish')
    -- and dish_unicode in ('30270','41072','41076','30374','30010')

    ) b
    ON b.mdm_dish_id = a.dish_connect_stan_id and a.store_code=b.store_code
),

store_info as (
    SELECT store_code,pos_store_id,sap_store_id,store_name
    FROM 
    cmdm.dim_pub_store_basic 
    WHERE 
    ds= MAX_PT ('cmdm.dim_pub_store_basic')
    -- and store_name='北京二十七店'
),


total_reduce_sale_info as (
    SELECT 
        shop_id,material_code,a.material_unit
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ROUND(ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)),2) as total_reduce_sale_num_today 
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df
        WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    -- and shop_id = 'C133539BDC000000A60000000016E000'
    -- and material_code = '1000198'
    AND change_type LIKE "%REDUCE%"
    AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code,a.material_unit
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
),

-- 移动平均成本
cost_price  as (
    SELECT 
    -- *
    CAST(bwkey AS INT) as sap_store_code,
    CAST(matnr AS INT) as material_code,
    CAST(verpr AS FLOAT)   as material_cost_price
    FROM 
    udi.ods_caiwu_mbew_di
    WHERE 
    ds=MAX_PT ('udi.ods_caiwu_mbew_di') 
),

--盘点
inventory_count AS ( 
    SELECT
    t1.shop_id,
    t1.inventory_date,
    t1.material_code,
    sorting_inventory, --盘点数
    sum(change_amount) as change_amount --盘差
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code,sorting_inventory
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
        WHERE rn = 1   
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory 
),

-- 理论销售占比
usage_rate as (
    SELECT store_code,dish_unicode,dish_code,material_code,stock_usage,material_usage,ROUND(stock_usage_total,2) as stock_usage_total,round(rate,2) as rate
    FROM 
    alg_prd.ads_dish_material_stock_usage_di 
    WHERE 
    ds='${bizdate}'
)


INSERT OVERWRITE TABLE alg_prd.ads_dish_material_gross_profit_di PARTITION (ds='${bizdate}')
SELECT 
-- *
a.busi_date,a.store_code,b.store_name,b.pos_store_id,b.sap_store_id,a.dish_type_children_code,a.dish_type_children_name,
a.dish_code,a.dish_name,a.dish_unicode,a.sale_quantity,a.sale_price,c.material_code,c.stock_usage,c.stock_usage_total,c.rate,
material_cost_price,total_reduce_sale_num_today,c.material_usage
FROM 
sale_price a
left JOIN 
store_info b
on a.store_code = b.store_code
left JOIN 
usage_rate c
on a.dish_unicode = c.dish_unicode and a.store_code = c.store_code
left JOIN 
cost_price d
on c.material_code = d.material_code and b.sap_store_id=d.sap_store_code
left JOIN 
total_reduce_sale_info e
on e.shop_id = b.pos_store_id and e.material_code=d.material_code and a.busi_date=e.busi_date
;



-- SELECT 
--     a.store_code
--     ,dish_type_children_code
--     ,dish_unicode
-- FROM 
--     (SELECT
--         store_code,dish_type_children_code,mdm_dish_id,ds,dish_type_parent_name,dish_type_children_name,dish_unicode
--     FROM cmdm.dim_itm_dish
--     WHERE is_delete = 'N' 
--       AND is_sale = 'Y'
--       AND dish_type IN ('1','2')
--       AND ds = '${bizdate}'
--     ) a 
-- LEFT JOIN 
--     (SELECT
--         dish_connect_stan_id
--         ,ds
--     FROM (SELECT dish_connect_stan_id,NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0) AS pay_quantity,ds 
--                 FROM edw_prd.dws_trd_dish_sale_shop_di
--                WHERE ds = '${bizdate}' 
--                )
--     GROUP BY dish_connect_stan_id,ds   
--     ) b
-- ON a.ds = b.ds 
-- AND a.mdm_dish_id = b.dish_connect_stan_id
-- LIMIT 10
-- ;