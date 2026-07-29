--odps sql 
--********************************************************************--
--创建时间:2026-01-19 10:13:09
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

insert overwrite table argo_2.ads_scm_consumables_inventory_type_df PARTITION (ds = '${todayhh}')
SELECT  a.shop_id
        ,a.store_name
        ,a.parent_category_name
        ,a.material_code
        ,a.material_name
        ,a.order_type as consumables_type
        ,b.safe_day
        ,b.cutoff_flag

FROM    argo_2.ads_algo_material_recommend_check_df a
inner join (select * from argo_2.dwd_strategy_inputdata_merge_hf 
where ds = '${todayhh}' ) b 
on a.shop_id = b.pos_store_id
and a.material_code = b.material_code
WHERE   a.ds = '${todayhh}'
AND     a.order_type IN ('消耗品策略(仅1次开货记录)','消耗品策略(无盘点记录)','消耗品策略(最近盘差为0)')
-- AND     
-- EXISTS(
--             SELECT  1
--             FROM    argo_2.src_scm_material_configuration_item_df AS xlt
--             WHERE   xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
--             AND     a.material_code = xlt.material_code
--             AND     xlt.dr = 'N'
--             AND     xlt.config_type = 'LABEL'
--         ) 

;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_scm_consumables_inventory_type_df(
-- 	shop_id STRING COMMENT '门店id',
--     store_name STRING COMMENT '门店名称',
--     parent_category_name STRING COMMENT '父项品类名称',
--     material_code STRING COMMENT '物料名称',
--     material_name STRING COMMENT '物料编码',
--     consumables_type STRING COMMENT '消耗品盘点类型',
--     safe_day STRING COMMENT '保质期',
--     cutoff_flag STRING COMMENT '早截单标识'


-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='消耗品盘点异常') 
-- LIFECYCLE 300;