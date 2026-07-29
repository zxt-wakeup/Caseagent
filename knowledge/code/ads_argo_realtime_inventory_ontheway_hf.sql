--odps sql 
--********************************************************************--
--创建时间:2026-02-05 15:00:32
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH   today_real_trans AS (
    SELECT 
        shop_id,
        store_code,
        material_code,
        onthewaynum 
    FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf 
    WHERE ds = ${todayhh}
        and REPLACE(SUBSTR(onthewaydate,1,10),'-','') = ${today}
)
,
future_onthewaynum as (
    SELECT 
        pos_store_id,
        store_code,
        shopname,
        material_code,
        SUM(onthewaynum) AS future_onthewaynum
    FROM (
        -- 子查询筛选出满足条件的记录
        SELECT 
            shop_id as pos_store_id,
            store_code,
            shop_name as shopname,
            material_code,
            onthewaynum,
            onthewaydate
        FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf 
        WHERE ds = '${todayhh}'
            AND TO_CHAR(onthewaydate, 'yyyymmdd') > '${today}'
    ) subquery
    GROUP BY 
        pos_store_id,
        store_code,
        shopname,
        material_code
)
,
real_trans AS (
    SELECT 
        shop_id as pos_store_id,store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf  
    WHERE ds = '${todayhh}' 
        AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY shop_id,store_code,material_code
)
,real_inventory as (
    select   shop_id,
            material_code,
            material_unit_code,
            material_unit_name,
            surplus_available_stock,
            available_stock
    from argo_2.dwd_scm_inventory_replace_hf
    where ds = MAX_PT('argo_2.dwd_scm_inventory_replace_hf')
    -- AND shop_id = '401B43A90B77ACE2000163E06628F061'
    -- AND MATERIAL_CODE = '1000126'
)

-- select a.shop_id,a.store_name,a.material_code,a.material_name,trl.onthewaynum


-- from argo_2.dwd_algo_material_recommend_check_df a 
-- left join today_real_trans trl 
--     on a.shop_id = trl.shop_id
--     and a.material_code = trl.material_code
-- where a.ds = MAX_PT('argo_2.dwd_algo_material_recommend_check_df')
-- and a.shop_id = '45B811EE7BF7EC3C000163E06011D009' and a.material_code = '4056474';




INSERT OVERWRITE TABLE argo_2.ads_argo_realtime_inventory_ontheway_hf PARTITION (ds = '${todayhh}')
select a.shop_id,a.store_name,a.material_code,a.material_name,
        nvl(ri.available_stock,0) as available_stock,
        nvl(trl.onthewaynum,0) as today_onthewaynum,
        nvl(fon.future_onthewaynum,0) as future_onthewaynum,
        nvl(rt.onthewaynum,0) as real_onthewaynum,
        nvl(a.material_base_unit_name,ri.material_unit_name) as material_unit_name,
        nvl(a.material_base_unit_code,ri.material_unit_code) as material_unit_code
from argo_2.dwd_algo_material_recommend_check_df a 
left join today_real_trans trl 
    on a.shop_id = trl.shop_id
    and a.material_code = trl.material_code
left join future_onthewaynum fon
on a.shop_id = fon.pos_store_id
and a.material_code = fon.material_code
left join real_trans rt
on a.shop_id = rt.pos_store_id
and a.material_code = rt.material_code
left join real_inventory ri
on a.shop_id = ri.shop_id
and a.material_code = ri.material_code

where a.ds = MAX_PT('argo_2.dwd_algo_material_recommend_check_df')
    -- AND a.shop_id = '401B43A90B77ACE2000163E06628F061'
    -- AND a.MATERIAL_CODE = '1000126'
;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_realtime_inventory_ontheway_hf(
-- 	 shop_id STRING COMMENT 'pos门店id',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
--      available_stock    DOUBLE COMMENT '可用库存(基本单位)',
--      today_onthewaynum DOUBLE COMMENT '今日在途',
--      future_onthewaynum DOUBLE COMMENT '未来在途',
--      real_onthewaynum  DOUBLE COMMENT '实时在途',
-- 	 material_unit_name STRING COMMENT '基本单位名称',
-- 	 material_unit_code STRING COMMENT '基本单位code'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期')
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='实时库存和在途物料汇总表(处理替换物料)');

    --  drop table if EXISTS argo_2.ads_argo_realtime_inventory_ontheway_hf;


