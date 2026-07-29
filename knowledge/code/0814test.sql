SELECT MAX(create_time)
FROM udi.ods_chain_scm_pos_order_occupied_df --预占库存MQ
WHERE ds = 20230601
  AND channel = "POS" 
;


SELECT MAX(create_time)
FROM udi.ods_chain_scm_pos_order_release_df --释放库存MQ
WHERE ds = '${bizdate}'
;

SELECT MAX(create_time)
FROM udi.ods_chain_scm_pos_order_consume_df --消耗库存MQ
WHERE channel = 'POS' 
AND ds = '${bizdate}'



SELECT * FROM udi.manual_no_check_store WHERE ds > 0;

							
drop table uat.cs_0830;
CREATE TABLE IF NOT EXISTS uat.cs_0830(
	sap_store_id STRING,
	store_name STRING,
	material_code STRING,
	parent_category_name STRING,
	ds STRING,
	begin_storage STRING,
	out_amount STRING
    ) 
STORED AS ALIORC ;

SELECT * FROM uat.cs_0830;
SELECT COUNT(1) FROM uat.cs_0830;

--周转 = 总期初/总销量，售罄 = （期初<=出库）/条数
SELECT SUBSTR(ds,1,6)
,store_name
,parent_category_name
,SUM(begin_storage) AS "总期初"
,SUM(out_amount) AS "总销量"
,SUM(begin_storage)/SUM(out_amount) AS "周转"
,SUM(IF(begin_storage - out_amount <= 0,1,0)) AS "售罄条数"
,COUNT(1) AS "总条数"
,SUM(IF(begin_storage - out_amount <= 0,1,0))/COUNT(1) AS "售罄"
FROM uat.cs_0830
WHERE begin_storage > 0
  --AND store_name = '西安三十八店'
  AND SUBSTR(ds,1,6) = '202308'
GROUP BY store_name,parent_category_name,SUBSTR(ds,1,6)
;
SELECT store_name
      ,parent_category_name
      ,begin_storage
      ,out_amount
      ,begin_storage - out_amount
FROM uat.cs_0830
WHERE begin_storage > 0
  AND parent_category_name = '火锅底料'
  AND begin_storage - out_amount <= 0
  AND store_name = '西安三十八店'

;


select t1.inventory_date_new as "最新的盘点时间"
        -- ,concat(date_format(replace('${start_time}','-',''),'%Y-%m-%d'),' 08:00:00')
        -- ,concat(date_format(adddate(replace('${end_time}','-',''),1),'%Y-%m-%d'),' 08:00:00')
        ,concat('${start_time}',' ~ ','${end_time}') as "业务时间"
        ,t1.shop_id             AS "门店id"
        ,t1.shop_name           AS "门店名称"
        ,t1.material_code       AS "物料编码"
        ,t1.material_name       AS "物料名称"
        ,t1.material_unit_code  AS "物料单位编码"
        ,t1.material_unit       AS "物料单位"
        ,t1.inventory_num_today as "本期结存"
        ,NVL(t2.inventory_num_last,0) as "上期结存"
        ,t3.open_num_today      AS "本期购进"
        ,t3.sale_quantity as "销售数量"
        ,t3.award_staff as "员工领用_奖励员工"
        ,t3.staff_meal as "员工领用_员工餐"
        ,t3.wm_zt_bussincome as "营收_外卖_自提"
        ,t3.store_sale_bussincome as "营收_门店套餐售卖"
        ,t3.customer_safeguard as "门店领用_低峰期维护顾客活动"
        ,t3.claim_num_total AS "库存流水领用"
        ,t3.allocate_num_total  AS "调拨"
        ,t3.waste_num_total     AS "废弃"
        ,t3.refund_num_total    AS "退货"
        ,t1.material_price      AS "物料成本单价"
        ,t1.category_id AS "二级分类id"
        ,t1.category_name AS "二级分类姓名"
        ,t1.parent_category_id AS "一级分类id"
        ,t1.parent_category_name AS "一级分类姓名"
        ,(NVL(t2.inventory_num_last,0) + t3.open_num_today - t1.inventory_num_today) as "成本用量"
        ,-(NVL(t2.inventory_num_last,0) + t3.open_num_today - t1.inventory_num_today - 
                    ABS(t3.sale_quantity) 
                    - t3.allocate_num_total 
                    - nvl(ABS(t3.claim_num_total),0)
                    - t3.waste_num_total 
                    - t3.refund_num_total) as "酒水差异数据汇总"
        ,t1.dish_code as "菜品编码"
        ,t1.dish_name as "菜品名称"
from(
        select replace('${end_time}','-','') as adb_time -- 开始业务时间
                ,shop_id -- 门店id
                ,shop_name -- 门店名称
                ,material_code -- 物料编码
                ,material_name -- 物料名称
                ,material_unit_code -- 物料单位编码
                ,material_unit -- 物料单位
                ,inventory_date_new -- 最新盘点时间
                ,inventory_num_today -- 本期结存
                ,material_price -- 移动平均成本价
                ,category_id
                ,category_name
                ,parent_category_id
                ,parent_category_name
                ,dish_code
                ,dish_name
        FROM uds.ads_trd_material_inventory_detail_di_v2
        where ds = replace('${end_time}','-','')
)t1
left outer join(        
        -- 本期指标
        select replace('${start_time}','-','') as adb_time -- 结束业务时间
                ,shop_id -- 门店id
                ,material_code -- 物料编码
                ,inventory_num_last -- 上期结存
        from uds.ads_trd_material_inventory_detail_di_v2
        where ds = replace('${start_time}','-','')
)t2
on t1.shop_id = t2.shop_id and t1.material_code = t2.material_code
left outer join(
        -- 上期至本期累计值
        select shop_id -- 门店id
                ,material_code -- 物料编码
                ,sum(open_num_today) as open_num_today -- 本期购进
                ,sum(sale_quantity) as sale_quantity -- 销售出库
                ,sum(NVL(award_staff,0)) as award_staff -- 员工领用
                ,sum(NVL(staff_meal,0)) as staff_meal -- 员工餐
                ,sum(NVL(wm_zt_bussincome,0)) as wm_zt_bussincome -- 外卖自提
                ,sum(NVL(store_sale_bussincome,0)) as store_sale_bussincome -- 门店套餐售卖
                ,sum(NVL(claim_num_total,0)) as claim_num_total -- 库存流水领用汇总
                ,sum(NVL(customer_safeguard,0)) as customer_safeguard -- 维护顾客活动
                ,sum(allocate_num_total) as allocate_num_total -- 调拨出库
                ,sum(waste_num_total) as waste_num_total -- 废弃
                ,sum(refund_num_total) as refund_num_total -- 退货    
        from uds.ads_trd_material_inventory_detail_di_v2
        where ds between replace('${start_time}','-','') and replace('${end_time}','-','')
        group by shop_id,material_code
)t3
on t1.shop_id = t3.shop_id and t1.material_code = t3.material_code
where t2.inventory_num_last != 0 or t3.open_num_today != 0


---查看昨天有今天没有的数据
SELECT store_code,store_name,material_code,material_name,status,recommendnum_1,recommendunit
FROM alg_prd.ads_algo_material_recommend_check_df AS a
WHERE ds = 2025022011
--AND parent_category_name LIKE '%底料%'
AND NOT EXISTS(
            SELECT 1
        FROM alg_prd.ads_algo_material_recommend_check_df AS b
        WHERE b.ds = 2025022111
        --AND b.parent_category_name LIKE '%底料%'
        AND a.store_code = b.store_code
        AND a.material_code = b.material_code
)
;


---查看昨天有今天没有的数据
SELECT status,COUNT(1)
FROM alg_prd.ads_algo_material_recommend_check_df AS a
WHERE ds >= 2025022011
GROUP BY status
;


SELECT version,COUNT(1)
FROM alg_prd.ads_material_recommend_num_di
WHERE ds >= 20250220
GROUP BY version

with table1 as(
            SELECT a.store_name,material_code,material_name,status,c.pos_store_id 
            from alg_prd.ads_algo_material_recommend_check_df a 
            left JOIN (SELECT
                        store_code,
                        store_name,pos_store_id
                        FROM cmdm.dim_pub_store_basic
                        WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
            ) c on a.store_code=c.store_code 
            WHERE ds=2025022011 
            and  not EXISTS (SELECT 1 from alg_prd.ads_algo_material_recommend_check_df b 
                        WHERE b.ds=2025022111 and a.store_code=b.store_code and a.material_code = b.material_code)
            )
select * from alg_prd.ads_scm_order_freq_conf_df a 
        where hs='2025022110' 
        and EXISTS (SELECT 1 from table1 b where a.pos_store_id=b.pos_store_id and a.material_code=b.material_code);



 
--门店配置影响日期
WITH order_freq_base AS
    (SELECT  a.pos_store_id
            ,b.material_code
            ,a.config_date AS date_time
            ,1 AS priority
            ,1 AS open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,config_date
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df AS a
                WHERE   hs = '${todayhh}'
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,1 AS rel
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_name <> '杂货'
                    GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL
    --运营配置门店级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,2 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,date_time
                        ,open_flag
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,1 AS rel
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_name <> '杂货'
                    GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL 
    --运营配置门店分类级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,3 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,category_id
                        ,date_time
                        ,open_flag
                FROM    alg_prd.src_scm_order_goods_shop_category_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,parent_category_id
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    GROUP BY material_code,parent_category_id
                ) AS b
    ON      a.category_id = b.parent_category_id
    UNION ALL
    --运营配置门店物料级数据
    SELECT  
        shop_id AS pos_store_id
        ,material_code
        ,date_time
        ,4 AS priority
        ,open_flag
    FROM  alg_prd.src_scm_order_goods_shop_material_frequency_config_df AS a
    WHERE hs = '${todayhh}'
    AND STATUS = 1
    )
,order_freq AS 
    (SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    order_freq_base
                WHERE material_code IS NOT NULL
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    )
--蜀海门店编码
,store_attribute AS 
    (SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
--蜀海可开货物料
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
--此门店物料蜀海存在
,customer_product2 AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
    GROUP BY 
        customer_code,sap_code
    )
--库存或在途不为0
,kc AS 
    (SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_opengoods_ontheway_hh_df')
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_df')
    AND NVL(surplus_available_stock,0) > 0)

INSERT OVERWRITE TABLE alg_prd.ads_scm_order_freq_conf_df PARTITION (hs = '${todayhh}')
SELECT 
    UUID() AS data_id
    ,a.pos_store_id
    ,a.material_code
    ,a.order_date_source
    ,a.order_date 
    ,GETDATE()
FROM 
    order_freq a
INNER JOIN 
    store_attribute b
ON a.pos_store_id = b.pos_store_id
LEFT JOIN 
    customer_product AS cu --限制为只取可开货物料
ON  cu.customer_code = b.code
AND cu.sap_code = a.material_code
LEFT JOIN 
    customer_product2 AS cu2 --限制为可替换物料中在蜀海可开货物料存在
ON  cu2.customer_code = b.code
AND cu2.sap_code = a.material_code
WHERE 
    ( --1.运营配置可替换物料
        (material_code IN 
                        (SELECT
                            material_code
                        FROM alg_prd.src_jxc_scm_material_group_relation_df
                        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
                        AND dr = 'N'
                        GROUP BY material_code
                        )
        AND cu2.sap_code IS NOT NULL
        )
    OR --2.开货状态为可开货的物料
        (cu.sap_code IS NOT NULL
        )
    OR --3.库存或在途库存不为0的物料
        (EXISTS(SELECT 1
                 FROM kc
                WHERE a.pos_store_id = kc.pos_store_id
                  AND a.material_code = kc.material_code
                )
        )
    )
;

