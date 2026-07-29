--odps sql 
--********************************************************************--
--创建时间:2025-03-13 17:26:20
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- 海豹回抽的数据重构，此代码重构部分 包含gensql+复杂逻辑处理，直接读海豹数据信息
set odps.service.mode=off;
----inputData.inputLogistic
-- 公司维度数据量太少
-- drop table if exists uat.ai_order_seal_stock_data_redesign_a;
-- create table uat.ai_order_seal_stock_data_redesign_a as 
with company as(
SELECT sap_code AS sap_store_id,to_json(named_struct('leading_time',arrival_period)) AS logistic 
FROM udi.src_gyl_t_base_organization_df where ds=MAX_PT('udi.src_gyl_t_base_organization_df')),
------- BOM维度 inputData.inputBom
-- bom = scm_material_unit_conversion

--- 物料维度 BOM 需要新增HH的回抽任务
bomimf as (
SELECT a.material_code,a.material_base_unit_code,b.unit_name,a.material_unit_code,a.unit_denominator,a.unit_molecule 
FROM alg_prd.src_jxc_scm_material_unit_conversion_df a 
left join  alg_prd.src_jxc_scm_unit_df  b 
on a.material_base_unit_code = b.unit_code
where EXISTS (select 1 from 
                (select material_code from alg_prd.ads_openstore_material_df 
                    where ds='${todayhh}' GROUP BY material_code) 
            where material_code = a.material_code) and 
                    a.ds=MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df') 
                    and b.ds=MAX_PT('alg_prd.src_jxc_scm_unit_df')),
bom as (
    select material_code
    ,to_json(MAP_AGG(material_unit_code,
                NAMED_STRUCT('material_base_unit_code',material_base_unit_code,'unit_name',unit_name,'unit_denominator',unit_denominator,'unit_molecule',unit_molecule) 
)) as bom
    from bomimf group by material_code
),

----inputData.inputBusiReceive 放在dataworks那侧
inputBusiReceive as(
SELECT  shop_id,material_code,ABS(SUM(change_amount)) AS receive 
FROM udi.src_chain_scm_material_change_record_hi
WHERE change_type IN( 'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_03',
    'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_04')  and ds='${bizdate}'
AND replace(SUBSTR(change_time,1,10),'-','') = '${today}' 
AND hour(change_time) >= 8 GROUP BY shop_id,material_code),

---- ( 'REDUCE_SALE','POS_OCCUPIED_NEW','POS_OCCUPIED_RELEASE')
inputBusiSell as(
SELECT  shop_id,material_code,ABS(SUM(change_amount)) AS sell 
FROM udi.src_chain_scm_material_change_record_hi
WHERE change_type IN( 'REDUCE_SALE','POS_OCCUPIED_NEW','POS_OCCUPIED_RELEASE')  and ds='${bizdate}'
AND replace(SUBSTR(change_time,1,10),'-','') = '${today}' 
AND hour(change_time) >= 8 GROUP BY shop_id,material_code),

---- inputData.inputSpec  最小起订量 是不是需要加HH调度？
df2 as (
    select shop_id as pos_store_id,material_code,unit_code,min_quantity as new_min_quantity,supplier_code 
    from udi.src_chain_scm_min_quantity_config where  ds =${bizdate} and dr='N' and min_quantity!=0 and min_quantity is not NULL 
),
-- df_store as(
--     select store_code,sap_store_id,store_name,pos_store_id,store_status_code,city_name
--     FROM cmdm.dim_pub_store_basic WHERE ds = max_pt('cmdm.dim_pub_store_basic')
-- ),

df_store as (
    SELECT   
        a.store_code
        ,NVL(s.sap_new_code,a.sap_store_id) as sap_store_id
        ,a.store_name
        ,a.pos_store_id
        ,a.store_status_code
        ,a.city_name
FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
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
ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,
get_df as(
    select 
            b.sap_code AS sap_store_id,
            a.sap_code AS material_code,
            a.source_code,
            a.unit_name,
            a.unit_code,
            NVL(min_quantity,0) AS min_quantity,
            a.business_type,
            sku_properties,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
            a.tag,
            a.sku_type,
            a.storage_type,
            a.status,
            a.customer_code
        from 
        alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
        inner join 
        udi.src_gyl_t_base_organization_df b 
        ON a.customer_code = b.code 
        inner join 
        udi.gyl_t_product_sku_3 c 
        on a.source_code = c.source_code  
        where
        a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
        AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
        AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
        AND c.conversion_sku_id is not null
),
base as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.deliverymode') as deliverymode,get_json_object(config_values_json, '$.suppliers') as suppliers
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specifysuppliers')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.deliverymode as deliverymode, a.suppliers as suppliers FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
new_store_name as (
    select a.store_old_code store_old_code,a.store_new_code store_new_code,
        a.store_old_name store_old_name,a.store_new_name store_new_name
        ,b.store_name store_name,
        b.pos_store_id pos_store_id
    from udi.manual_feishu_jm_store_mapping a
    left join
    (
        select pos_store_id,store_name,store_code
        from cmdm.dim_pub_store_basic 
        where ds = max_pt("cmdm.dim_pub_store_basic ")
    ) b
    on a.store_old_code = b.store_code
    WHERE lose_date IS NULL
),
order_base as (
            SELECT 
            table1.pos_store_id as store_code,
            nvl(table2.store_new_name,table1.shop_name) shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df')) table1
            left join
                new_store_name table2
            on table1.pos_store_id = table2.pos_store_id
        GROUP BY  table1.pos_store_id,nvl(table2.store_new_name,table1.shop_name),material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specifysuppliers as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data1
                            UNION 
                        SELECT * FROM join_data2
                            UNION
                        SELECT  * FROM join_data3
                            UNION 
                        SELECT  * FROM join_data4
                            UNION 
                        SELECT  * FROM join_data5
                            UNION 
                        SELECT  * FROM join_data6)),
df_supplier as(
        select shop_name as store_name,material_code,deliverymode as new_business_type,code customer_code,sap_shop_code
        from specifysuppliers a
        LEFT JOIN alg_prd.src_ipms_td_shop_di b ON a.shop_name = b.store_name
        LEFT JOIN udi.src_gyl_t_base_organization_df c ON b.sap_shop_code = c.sap_code
        where rn=1 and b.ds = MAX_PT('alg_prd.src_ipms_td_shop_di') 
            and c.ds = MAX_PT('udi.src_gyl_t_base_organization_df')),
-- 最终合并数据
inputSpec as (  -- 包含物料可开货单位 及 最小起订量
SELECT 
    a.sap_store_id,
    a.material_code,
    a.source_code,
    unit_name,
    a.unit_code,
    cast(min_quantity as STRING),
    business_type,
    sku_properties,
    storage_mode_label,
    jiqDay,
    tag,
    sku_type,
    storage_type,
    status,
    b.store_name,
    b.store_code, 
    cast(nvl(c.new_min_quantity,0) as STRING) as new_min_quantity,
    c.supplier_code,
    nvl(d.new_business_type,'None') as new_business_type
FROM 
    get_df a
INNER JOIN 
    df_store b ON a.sap_store_id = b.sap_store_id
LEFT JOIN 
    (SELECT 
         material_code,
         new_min_quantity,
         supplier_code,
         pos_store_id,
         unit_code
     FROM 
         df2) c 
     ON b.pos_store_id = c.pos_store_id AND a.material_code = c.material_code and a.unit_code=c.unit_code
LEFT JOIN 
    df_supplier d 
    ON a.customer_code = d.customer_code AND a.material_code = d.material_code
    GROUP BY
            a.sap_store_id,
            a.material_code,
            a.source_code,
            unit_name,
            a.unit_code,
            min_quantity,
            business_type,
            sku_properties,
            storage_mode_label,
            jiqDay,
            tag,
            sku_type,
            storage_type,
            status,
            b.store_name,
            b.store_code, 
            c.new_min_quantity,
            c.supplier_code,
            d.new_business_type),
-- select * from inputSpec where store_code='109368' and material_code='1000002';
-- select store_code,material_code,count(1) from inputSpec  where business_type = 'ZS' GROUP BY store_code,material_code HAVING COUNT(1)>1;

inputSpec1 as (  -- 限制zs物料
    select     
        sap_store_id,
        material_code,
        source_code,
        unit_name,
        unit_code,
        min_quantity,
        business_type,
        sku_properties,
        storage_mode_label,
        jiqDay,
        tag,
        sku_type,
        storage_type,
        status,
        store_name,
        store_code, 
        new_min_quantity,
        supplier_code,
        new_business_type from inputSpec where business_type='ZS'),
inputSpec2 as(
    select * from inputSpec1
        UNION 
    select     --- 不存在zs物料的话 取限制条件
        sap_store_id,
        material_code,
        source_code,
        unit_name,
        unit_code,
        min_quantity,
        business_type,
        sku_properties,
        storage_mode_label,
        jiqDay,
        tag,
        sku_type,
        storage_type,
        status,
        store_name,
        store_code, 
        new_min_quantity,
        supplier_code,
        new_business_type from inputSpec a 
        where not EXISTS (select 1 from inputSpec1 b where a.store_code = b.store_code and a.material_code = b.material_code)
            and tag!=2 and status=1
),
inputSpecEnd as(
select store_code,material_code,to_json(named_struct('spec',COLLECT_LIST(
        named_struct(
        'source_code', source_code,
        'material_unit_name', unit_name,
        'material_unit_code', unit_code,
        'min_quantity', min_quantity,
        'business_type', business_type,
        'storage_mode_label', storage_mode_label,
        'tag', tag,
        'sku_type', sku_type,
        'storage_type', storage_type,
        'status', status,
        'new_business_type', new_business_type,
        'new_min_quantity', new_min_quantity
        )))) as spec 
from inputSpec2 GROUP BY store_code,material_code)

INSERT OVERWRITE table alg_prd.dwd_strategy_inputdata_sealstock_normal_remake PARTITION(ds=${todayhh})
select a.pos_store_id,
        a.material_code,
        a.material_name,
        a.category_id,
        a.category_name,
        a.parent_category_id,
        a.parent_category_name,
        a.material_base_unit_code,
        a.material_base_unit_name,
        a.stock_days,
        a.work_time,
        store.city_name,
        store.sap_store_id,
        store.store_code,
        a.shop_name as shop_name,
        store.store_status_code ,
        company.logistic, -- 交期
        bom.bom,
        ib.receive,
        sell.sell,
        spec.spec
        from 
        (SELECT
                pos_store_id,
                shop_name,
                material_code,
                material_name,
                category_id,
                category_name,
                parent_category_id,
                parent_category_name,
                material_base_unit_code,
                max(material_base_unit_name) as material_base_unit_name,
                stock_days,
                work_time
                FROM alg_prd.ads_openstore_material_df
                WHERE ds = MAX_PT('alg_prd.ads_openstore_material_df') 
                    GROUP BY pos_store_id,
                    shop_name,
                    material_code,
                    material_name,
                    category_id,
                    category_name,
                    parent_category_id,
                    parent_category_name,
                    material_base_unit_code,
                    stock_days,
                    work_time)  a
left join df_store store on a.pos_store_id= store.pos_store_id --门店信息
left join company on company.sap_store_id = store.sap_store_id -- 交期
left join bom on a.material_code = bom.material_code  -- spec信息

left join inputBusiReceive ib on ib.shop_id = a.pos_store_id and ib.material_code = a.material_code --签收
left join inputBusiSell sell on sell.shop_id = a.pos_store_id and sell.material_code = a.material_code -- 销售

left join inputSpecEnd spec on store.store_code = spec.store_code and a.material_code = spec.material_code
;
---
---
-- with table1 as (
-- SELECT  shop_id,material_code,ABS(SUM(change_amount)) AS receive 
-- FROM udi.src_chain_scm_material_change_record_hi
-- WHERE change_type IN( 'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_03',
--     'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_04')  and ds='${bizdate}'
-- AND replace(SUBSTR(change_time,1,10),'-','') = '${today}' 
-- AND hour(change_time) >= 8 GROUP BY shop_id,material_code)
-- select * from table1 a where EXISTS 
-- (select 1 from alg_prd.ads_openstore_material_df b where ds =MAX_PT('alg_prd.ads_openstore_material_df') and a.shop_id = b.pos_store_id and a.material_code = b.material_code )
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_strategy_inputdata_sealstock_normal_remake(
-- 	pos_store_id STRING,
-- 	 material_code STRING,
-- 	 material_name STRING,
-- 	 category_id STRING,
-- 	 category_name STRING,
-- 	 parent_category_id STRING,
-- 	 parent_category_name STRING,
-- 	 material_base_unit_code STRING,
-- 	 material_base_unit_name STRING,
-- 	 stock_days STRING,
-- 	 work_time STRING,
-- 	 city_name STRING,
-- 	 sap_store_id STRING,
-- 	 store_code STRING,
-- 	 shop_name STRING,
-- 	 store_status_code BIGINT,
-- 	 logistic STRING,
-- 	 bom STRING,
-- 	 receive DOUBLE,
-- 	 sell DOUBLE,
-- 	 spec STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='海豹回抽优化gensql模块重构+其它') 
-- LIFECYCLE 100;