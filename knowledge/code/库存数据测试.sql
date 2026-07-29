--odps sql 
--********************************************************************--
--创建时间:2025-02-12 10:22:59
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
drop table if EXISTS uat.temp_hzy_onthewaytest_b;
create table  uat.temp_hzy_onthewaytest_b AS 
SELECT
  sap_code,
  short_name,
  customer_code,
  a.store_code,
  shopname,
  shopid,
  a.material_code,
  material_name,
  a.onthewaydate,
  a.onthewaynum,
  a.onthewayunitcode,
  a.onthewayunit,
  currentdate,
  version,
  etl_time,
  order_codes,
  ds,
  hh,
  b.onthewaydate as b_onthewaydate,
  b.onthewaynum as b_onthewaynum,
  b.onthewayunitcode as b_onthewayunitcode,
    b.onthewayunit as b_onthewayunit,
    if(b.onthewaynum = a.onthewaynum,1,0) as is_equal
 FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df a
 left  join(SELECT
  store_code,
  material_code,
  onthewaydate,
  onthewaynum,
  onthewayunitcode,
  onthewayunit
 FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
 WHERE ds = ${today} 
 AND hh = ${hh}  ) b
 on a.store_code = b.store_code and a.material_code = b.material_code and a.onthewaydate=b.onthewaydate
 WHERE a.ds = ${today} 
 AND a.hh = ${hh};


--- 为零的分析下，有一些
select * from uat.temp_hzy_onthewaytest_b where is_equal=0;
---
select is_equal,count(1) from uat.temp_hzy_onthewaytest_b GROUP BY is_equal;

---
set odps.sql.type.system.odps2 = true;
drop table if EXISTS uat.temp_hzy_onthewaytest_b1;
create table  uat.temp_hzy_onthewaytest_b1 AS 
SELECT
  sap_code,
  short_name,
  customer_code,
  a.store_code,
  shopname,
  shopid,
  a.material_code,
  material_name,
  a.onthewaydate,
  a.onthewaynum,
  a.onthewayunitcode,
  a.onthewayunit,
  b.onthewaydate as b_onthewaydate,
  b.onthewaynum as b_onthewaynum,
  b.onthewayunitcode as b_onthewayunitcode,
    b.onthewayunit as b_onthewayunit,
    if(b.onthewaynum = a.onthewaynum,1,0) as is_equal
 FROM alg_prd.dws_stock_opengoods_ontheway_hh_df a
 left  join(SELECT
  store_code,
  material_code,
  onthewaydate,
  onthewaynum,
  onthewayunitcode,
  onthewayunit
 FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df  
 WHERE ds = ${today} 
 AND hh = ${hh} ) b
 on a.store_code = b.store_code and a.material_code = b.material_code and a.onthewaydate=b.onthewaydate
 WHERE a.ds = ${today} 
 AND a.hh = ${hh};
 ---

---
drop TABLE if exists uat.temp_hzy_onthewaytest_a;
CREATE table uat.temp_hzy_onthewaytest_a as
 SELECT  a.create_time,
        b.create_time as create_time2,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,e.unit_molecule
        ,e.unit_denominator
        ,e.unit_molecule/e.unit_denominator as ratio
        ,b.unit_no          -- 物料开货单位编码
        ,ce.receive_time    -- 收货时间
        ,ce.receiving_status
        ,ce.submit_receive_time
        ,if(ce.open_bill_id is not null,1,0) as 是否关联上
        ,a.order_status
        ,b.item_status
        ,b.order_code
        ,b.id
        ,(
		CASE 
			WHEN ce.receiving_status = 1 THEN 1 
			WHEN a.order_storage_type = "FRCKH-ZGKC" AND ce.open_bill_status = "receipt" THEN 1
			WHEN a.order_storage_type <> "FRCKH-ZGKC" AND ce.consignment_order_item_status = "SIGN" THEN 1
			ELSE 0 END
	) as receiving_status_new --  = 1签收，0未签收
    ,a.order_storage_type
    ,ce.open_bill_status
    ,ce.consignment_order_item_status
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,order_status
            ,order_storage_type
            ,create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        -- AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT
             id  
            ,order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,line_no
            ,create_time
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    left JOIN (
        select id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status
                ,consignment_order_item_status,submit_receive_time
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
	AND b.sap_product_code = ce.material_id 
    AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    LEFT JOIN (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_name              -- 物料名称
        ,material_base_unit_code    -- 物料基本单位
        ,t2.unit_name               -- 物料基本单位名称
        ,material_unit_code         -- 物料开货单位编码
        ,unit_denominator           -- 开货单位转基本单位分母
        ,unit_molecule              -- 开货单位转基本单位分子
    FROM alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    LEFT JOIN (
        SELECT 
            unit_code   -- 基本单位编码
            ,unit_name  -- 基本单位名称
        FROM (
            SELECT 
                unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
            FROM (
                SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_chain_t006a_df 
                WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                )a
            )b
        WHERE rn=1
    ) t2 
    ON t1.material_base_unit_code = t2.unit_code
    WHERE ds=MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) e 
    ON b.sap_product_code = e.material_code and b.unit_no = e.material_unit_code
    -- where a.order_storage_type NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") -- 非大宗杂货订单
    --     and (
    --      (ce.open_bill_status NOT IN ("cancel","reject") -- 直送收货单不等于取消
    --     and ce.consignment_order_item_status NOT IN ("CANCEL") -- 非直送收货单不等于取消
    --      ) or(ce.open_bill_id is NULL )
    --     )
;
---
-- SELECT SUBSTR(create_time,1,10),SUM(if(是否关联上=0,1,0)),SUM(if(是否关联上=1,1,0)) from uat.temp_hzy_onthewaytest_a a 
-- GROUP BY SUBSTR(create_time,1,10);

-- ---
 
--  --- 50w订单号 存在关联不上的情况 （单、物料维度看）
--  SELECT COUNT(DISTINCT order_code) from uat.temp_hzy_onthewaytest_a a where 是否关联上=0  GROUP BY order_code; 
----



-- -- 
-- select id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status
--                 ,consignment_order_item_status,submit_receive_time
--         from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf a
--         where ds=${today} AND hh=${hour} and 
--         EXISTS ( SELECT 1 from uat.temp_hzy_onthewaytest_a b where 是否关联上=0 and a.open_bill_id=b.order_code and a.material_id = b.sap_product_code);

-- --- 9.2w 订单有部分物料存在
-- select COUNT(DISTINCT open_bill_id)
--         from udi.src_chain_scm_receive_bill_detail_usefor_inventory_hf a 
--         where ds='2025021119' and open_bill_id in ( SELECT order_code from uat.temp_hzy_onthewaytest_a a where 是否关联上=0  GROUP BY order_code);
---
drop table uat.temp_hzy_onthewaytest_c;
CREATE table uat.temp_hzy_onthewaytest_c as
SELECT 
    c.sap_code          -- sap门店编码
    ,c.short_name       -- 门店简称
    ,a.customer_code    -- 客户编码
    ,b.sap_product_code -- 物料编码
    ,a.delivery_date    -- 交货日期
    ,b.real_ship_num    -- 实发数量
    ,b.unit_no          -- 物料开货单位编码
    ,a.order_code
    ,a.order_status
    ,b.item_status
FROM (
    SELECT  
        order_code      -- 订单编码
        ,customer_code  -- 顾客编码
        ,delivery_date  -- 交货日期
        ,order_status
    FROM udi.ods_supc_gyl_t_hi_order_hh_df 
    WHERE ds=${today}
    AND hh=${hour}
    AND order_status = 'process'   
    -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
    -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
    ) a 
INNER JOIN (
    SELECT  
        order_code          -- 订单编码
        ,sap_product_code   -- 物料编码
        ,item_status        -- 物料状态
        ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
        ,unit_no            -- 物料开货单位编码
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE  ds=${today}
    AND hh=${hour}
    AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
    ) b 
ON a.order_code = b.order_code
INNER JOIN (
    SELECT  
        code            -- 顾客编码
        ,sap_code       -- sap门店编码
        ,short_name     -- 门店简称
        ,level          -- 门店级别
    FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
    WHERE  ds=${today}
    AND hh=${hour}
    ) c 
ON a.customer_code = c.code;
--
--- 为零的分析下，有一些
select a.*,b.order_code,b.order_status
    ,b.item_status,receive_time,c.submit_receive_time,receiving_status,receiving_status_new,c.order_storage_type
    ,c.open_bill_status
    ,c.consignment_order_item_status,c.order_status,c.item_status
    ,c.是否关联上
 from uat.temp_hzy_onthewaytest_b1 a 
left JOIN uat.temp_hzy_onthewaytest_c b 
on a.customer_code = b.customer_code 
and a.material_code = b.sap_product_code 
and a.onthewaydate=b.delivery_date
left join uat.temp_hzy_onthewaytest_a c
on b.order_code=c.order_code
and a.customer_code=c.customer_code
and a.material_code=c.sap_product_code
and a.onthewaydate = c.delivery_date
where a.is_equal=0;
---
select is_equal,count(1) from uat.temp_hzy_onthewaytest_b1 GROUP BY is_equal;



-- 原始
SELECT * from uat.temp_hzy_onthewaytest_c a WHERE a.sap_product_code ='3004564' and a.customer_code ='0N50000959';
--- 新的
select * from uat.temp_hzy_onthewaytest_a WHERE sap_product_code ='3004564' and customer_code ='0N50000959';
---
SELECT * from uat.temp_hzy_onthewaytest_c a WHERE a.sap_product_code ='8014544' and a.customer_code ='0N50000139';
--- 新的
select * from uat.temp_hzy_onthewaytest_a WHERE sap_product_code ='8014544' and customer_code ='0N50000139';


---
SELECT * from uat.temp_hzy_onthewaytest_c where order_code='D250215028380';
---- 
 SELECT   
        a.create_time,
        b.create_time as create_time2,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量

        ,b.unit_no          -- 物料开货单位编码
        ,ce.receive_time    -- 收货时间
        ,ce.receiving_status
        ,ce.submit_receive_time
        ,if(ce.open_bill_id is not null,1,0) as 是否关联上
        ,a.order_status
        ,b.item_status
        ,b.order_code
        ,b.id
        ,a.order_storage_type
        ,ce.open_bill_status
        ,ce.consignment_order_item_status
        ,(
		CASE 
			WHEN ce.receiving_status = 1 THEN 1 
			WHEN a.order_storage_type = "FRCKH-ZGKC" AND ce.open_bill_status = "receipt" THEN 1
			WHEN a.order_storage_type <> "FRCKH-ZGKC" AND ce.consignment_order_item_status = "SIGN" THEN 1
			ELSE 0 END
	) as receiving_status_new --  = 1签收，0未签收
    ,a.order_storage_type
    ,ce.open_bill_status
    ,ce.consignment_order_item_status
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,order_status
            ,order_storage_type
            ,create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        -- AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT
             id  
            ,order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,line_no
            ,create_time
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    left JOIN (
        select distinct id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status,unit_type_code
                ,consignment_order_item_status,submit_receive_time
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
	AND b.sap_product_code = ce.material_id 
    and b.unit_no = ce.unit_type_code
    AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    
    where a.order_code='D250215028380' and b.sap_product_code='4040470';

---
select * from uat.temp_hzy_onthewaytest_b where is_equal=0 and onthewaynum is NULL;
---
select is_equal,COUNT(1) from uat.temp_hzy_onthewaytest_b GROUP BY is_equal;
---


--- 4w

SELECT
  *
 FROM alg_prd.dws_stock_opengoods_ontheway_hh_df a
 WHERE ds = '20250212' 
 AND hh = '10' and not EXISTS(select * from alg_prd.alg_prd.dws_stock_goods_ontheway_snapshot_hh_df b
                     where a.ds=b.ds and a.hh=b.hh and a.store_code=b.store_code and a.material_code=b.material_code 
                     and a.onthewaydate=b.onthewaydate);

---
select * from uat.temp_hzy_onthewaytest_c WHERE sap_product_code='4019874' and customer_code='0N50000121';

--
select * from uat.temp_hzy_onthewaytest_a where order_code='D250212002702';
--
select *
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour} and unit_type_code is NULL;

---
select parent_category_name,forecast_level,upper_limit_cv
from
alg_prd.src_algo_material_forecast_std_cv_data
where
ds = MAX_PT('alg_prd.src_algo_material_forecast_std_cv_data');

---
 SELECT 
            shop_id AS pos_store_id,
            material_code,
            available_stock AS inventory, --库存快照，8/12点库存
            material_unit_code AS material_unit 
            FROM alg_prd.dwd_seal_stock_scm_inventory_df 
            where ds=20250218;
--
 SELECT 
            shop_id AS pos_store_id,
            material_code,
            available_stock AS inventory, --库存快照，8/12点库存
            material_unit_code AS material_unit 
            FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df 
            where ds=2025021819;
---
select version,status,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=202502211 GROUP BY version,status;
select version,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250221 GROUP BY version;
---
SELECT parent_category_name,count(1) from(SELECT
        pos_store_id,
        material_code，
        parent_category_name
        FROM alg_prd.ads_openstore_material_df
        WHERE ds = '2025022111'   GROUP BY pos_store_id,material_code,parent_category_name) GROUP BY parent_category_name;


---
SELECT ds,count(1) from(SELECT
        pos_store_id,
        material_code,
        parent_category_name,ds
        FROM alg_prd.ads_openstore_material_df
        WHERE ds > '2025022000'   GROUP BY pos_store_id,material_code,parent_category_name,ds) GROUP BY ds;

---
CREATE table UAT.hzy_kaihuo_a_1 as
with table1 as(
SELECT a.store_name,material_code,material_name,status,c.pos_store_id 
from alg_prd.ads_algo_material_recommend_check_df a 
left JOIN (SELECT
  store_code,
  store_name,pos_store_id
FROM cmdm.dim_pub_store_basic
WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')) c on a.store_code=c.store_code 
WHERE ds=2025022011 
and  not EXISTS (SELECT 1 from alg_prd.ads_algo_material_recommend_check_df b 
            WHERE b.ds=2025022111 and a.store_code=b.store_code and a.material_code = b.material_code))
select pos_store_id,material_code from alg_prd.ads_scm_order_freq_conf_df a where hs='2025022114' 
and not EXISTS (SELECT 1 from table1 b where a.pos_store_id=b.pos_store_id and a.material_code=b.material_code);
---
SELECT COUNT(1) from UAT.hzy_kaihuo_a_1;
---
SELECT ds,hh,COUNT(1)
    FROM alg_prd.dws_stock_opengoods_ontheway_hh_df 
    WHERE ds >=20250220
    AND NVL(onthewaynum,0) > 0 GROUP BY ds,hh;


--
CREATE table uat.hzy_kaihuo_a_1_diff as
select pos_store_id,material_code
from alg_prd.ads_scm_order_freq_conf_df a 
where a.hs=2025022010  and not EXISTS (select pos_store_id,material_code
from alg_prd.ads_scm_order_freq_conf_df b 
where b.hs=2025022110 and a.pos_store_id = b.pos_store_id and a.material_code = b.material_code);

---
SELECT * from uat.hzy_kaihuo_a_1_diff;
---
WITH store_attribute AS 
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
    AND NVL(surplus_available_stock,0) > 0  )
SELECT count(1) from(
SELECT 
    a.pos_store_id
    ,a.material_code
FROM 
    (select * from uat.hzy_kaihuo_a_1_diff) a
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
where ( --1.运营配置可替换物料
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
    ))
;

--
select COUNT(1) from uat.hzy_kaihuo_a_1_diff;
--
SELECT * from uat.hzy_kaihuo_a_1_a;


---
select COUNT(1) from uat.hzy_kaihuo_a_1_diff a WHERE EXISTS (select 1 from  uat.hzy_kaihuo_a_1_a b where a.pos_store_id = b.pos_store_id and a.material_code = b.material_code);
SELECT COUNT(1) 
from uat.hzy_kaihuo_a_1_a;


----
CREATE table uat.hzy_kaihuo_a_1_a_c1 as
with store_attribute AS 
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
    AND NVL(surplus_available_stock,0) > 0  )

SELECT 
    a.pos_store_id
    ,a.material_code
FROM 
    uat.hzy_kaihuo_a_1_a_b  a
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

---
SELECT COUNT(1) from  
(select pos_store_id,material_code from uat.hzy_kaihuo_a_1_a_c 
    GROUP BY  pos_store_id,material_code);
--
SELECT COUNT(1) FROM uat.hzy_kaihuo_a_1_a_1;


--
SELECT COUNT(DISTINCT material_code) FROM uat.hzy_kaihuo_a_1_a_1;

--
CREATE table if not exists uat.hzy_kaihuo_a_1_a_b as 
select pos_store_id,material_code from  uat.hzy_kaihuo_a_1_a 
WHERE open_flag=1
GROUP BY pos_store_id,material_code;

---
SELECT COUNT(1) FROM uat.hzy_kaihuo_a_1_a_1;

---
SELECT COUNT(1) from uat.hzy_kaihuo_a_1_a_c1 WHERE material_code is not null;

---
CREATE table uat.hzy_kaihuo_a_1_a_json_linshi as
with order_freq AS 
    (SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    uat.hzy_kaihuo_a_1_a 
                WHERE material_code   IS NOT NULL 
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd') 
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    )
    SELECT  * from order_freq;

---
SELECT * from uat.hzy_kaihuo_a_1_a_json_linshi;

--- 17w
select * from  uat.hzy_kaihuo_a_1_diff;

-- 去重后 直接跑下游的任务
SELECT * from uat.hzy_kaihuo_a_1_a_c1 
WHERE material_code='1000111' and pos_store_id='C13352C28C000000A60000000016E000';
--

-- 查出来的数据并且在 之前的数据里面 
SELECT COUNT(1) from uat.hzy_kaihuo_a_1_a_c1 a where 
 EXISTS (select pos_store_id,material_code
from alg_prd.ads_scm_order_freq_conf_df b 
where b.hs=2025022010 and a.pos_store_id = b.pos_store_id and a.material_code = b.material_code);

--- 
select * from alg_prd.ads_openstore_material_df a
WHERE ds=2025022018  and not EXISTS (select 1 from alg_prd.ads_openstore_material_df  b
WHERE ds=2025022118 and a.pos_store_id =b.pos_store_id and a.material_code=b.material_code) and  pos_store_id='46AA1CDB641C7692000163E32A49206F'; 

---
SELECT * FROM cmdm.dim_pub_store_basic
WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') and store_name='西安四十八店';

---
 SELECT  pos_store_id,material_code,
        TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    uat.hzy_kaihuo_a_1_a 
                WHERE material_code   IS NOT NULL and pos_store_id='46AA1CDB641C7692000163E32A49206F' and material_code='4228587';
    
--
SELECT
  data_id,
  pos_store_id,
  material_code,
  order_date_source,
  order_date,
  etl_time,
  hs
 FROM alg_prd.ads_scm_order_freq_conf_df
 WHERE hs = '2025022200' and pos_store_id='46AA1CDB641C7692000163E32A49206F' and material_code in 
    (4027126, 4027854, 4028107, 4214663, 4228587, 4001710, 4019850, 4028411, 4028824, 
    4028861, 4032397, 4032567, 4042140, 4043763, 4044035, 4046061, 4518329, 4028318, 
    4046500, 4738107, 4049332, 4049336, 4049848, 4027720, 4050577, 3002311, 3002535, 
    3002675, 3002928, 3004752, 3005204, 3005880, 3005881, 4000321, 4000351, 4003612, 
    4020148, 4022576, 4024291, 4025248, 4028081, 4034560, 4034965, 4034966, 4040324, 
    4040459, 4042109, 4046059, 4723754);


---
select version,status,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250226 GROUP BY version,status;
---
select version,avg(recommendnum) from alg_prd.ads_material_recommend_num_di where ds=20250226 GROUP BY version;