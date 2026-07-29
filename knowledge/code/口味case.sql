--odps sql 
--********************************************************************--
--创建时间:2025-12-05 19:38:22
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;





WITH mid_order AS (
    select COUNT(1) as mid_order from (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds =20260427
      AND a.change_time >= TO_DATE('${today-8}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today-2}', 'yyyymmdd')
      AND a.change_type = 'ADD_ORDER_GOODS'
      AND a.shop_name  IN   (   select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
)
,
no_mid_order AS (
    select COUNT(1) as no_mid_order from (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = 20260427
      AND a.change_time >= TO_DATE('${today-8}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today-2}', 'yyyymmdd')
      AND a.change_type = 'ADD_ORDER_GOODS'
      AND a.shop_name not IN   (   select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
)
,
mid_return AS (
    select COUNT(1) as mid_return from (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = 20260427
      AND a.change_time >= TO_DATE('${today-8}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today-2}', 'yyyymmdd')
      AND a.change_type = 'REDUCE_GOODS_REFUND'
      AND a.shop_name  IN   (   select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
)
,
no_mid_return AS (
    select COUNT(1) as no_mid_return from (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = 20260427
      AND a.change_time >= TO_DATE('${today-8}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today-2}', 'yyyymmdd')
      AND a.change_type = 'REDUCE_GOODS_REFUND'
      AND a.shop_name not IN   (   select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
)

--INSERT OVERWRITE TABLE argo_2.ads_argo_return_ratio_df PARTITION(ds='${bizdate}')
select 
        mid_return/mid_order as 中台门店退货率,
        no_mid_return/no_mid_order as 非中台门店退货率
from (
select 
 (select mid_order from mid_order) as  mid_order,
 (select no_mid_order from no_mid_order) as  no_mid_order,
 (select mid_return from mid_return) as  mid_return,
 (select no_mid_return from no_mid_return) as  no_mid_return
)

;





select count(1) from (
      SELECT 
              shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = 20260427
      AND a.change_time >= TO_DATE('${today-8}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today-2}', 'yyyymmdd')
      AND a.change_type = 'REDUCE_GOODS_REFUND'
      AND a.shop_name  IN   (   select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
-- GROUP BY shop_id,
--         shop_name,
--         material_code,
--         material_name,
--         TO_DATE(SUBSTR(change_time, 1, 10))
)