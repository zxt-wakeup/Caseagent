--odps sql 
--********************************************************************--
--创建时间:2025-11-18 16:22:27
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_dish_sale_pocket_basedata_df(
    pos_store_id STRING COMMENT 'pos门店id',
	store_code STRING COMMENT '门店编码',
	 dish_unicode STRING COMMENT '菜品唯一编码',
	 is_dish_code STRING COMMENT '是否dish_code',
	 sale_quantity BIGINT COMMENT '销量',
	 person_cou BIGINT COMMENT '当天就餐人数'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量预测源数据_兜底(算法)');

with new_old_store as (
    select store_code,store_old_code,pos_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)

INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_sale_pocket_basedata_df PARTITION (ds = '${bizdate}')
SELECT 
    a.pos_store_id
    ,c.store_code
    ,a.dish_unicode
    ,a.is_dish_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
    ,MAX(c.person_cou) AS person_cou
FROM 
    (SELECT
        pos_store_id,store_code,mdm_dish_id
        ,NVL(dish_unicode,dish_code) AS dish_unicode
        ,IF(dish_unicode IS NULL,1,0) AS is_dish_code
        ,ds
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N'
    AND is_sale = 'Y'
    AND store_code IS NOT NULL
    AND ds = '${bizdate}'
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) + SUM(free_quantity) + SUM(gift_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN 
    (SELECT 
        COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
        ,COALESCE(t2.store_code,t3.store_code) as store_code
        ,busi_date
        ,ds
        ,SUM(nvl(person_cou,0)) as person_cou
    FROM edw_prd.dwd_trd_pos_bill_di  t1
    left join new_old_store t2
    on t1.store_code = t2.store_code
    left join new_old_store t3
    on t1.store_code = t3.store_old_code
    WHERE ds = '${bizdate}'
    and pay_status = '2'
    GROUP BY 
        COALESCE(t2.pos_store_id,t3.pos_store_id)
        ,COALESCE(t2.store_code,t3.store_code)
        ,busi_date
        ,ds) c 
ON a.ds = c.ds 
AND a.pos_store_id = c.pos_store_id
--WHERE a.store_code = '102365'
GROUP BY 
    a.pos_store_id
    ,c.store_code
    ,a.dish_unicode
    ,a.is_dish_code
    ,a.ds
;