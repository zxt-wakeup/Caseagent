--odps sql 
--********************************************************************--
--创建时间:2026-01-22 11:16:29
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

insert overwrite table argo_2.ads_scm_short_items_flag_df PARTITION (ds = '${todayhh}')
select 
    pos_store_id,
    shop_name,
    material_code, 
    material_name,
    safe_day,
    short_flag
from ( 
select pos_store_id,
    shop_name,
    material_code, 
    material_name,
    safe_day,
    case 
        when safe_day<= 5 and safe_day > 0 
        then '短保品'
    else '非短保品'
    end as short_flag 
    from argo_2.dwd_strategy_inputdata_merge_hf 
where ds =  '${todayhh}'
)
where short_flag = '短保品'
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_scm_short_items_flag_df(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料名称',
-- 	 material_name STRING COMMENT '物料编码',
-- 	 safe_day STRING COMMENT '保质期',
-- 	 short_flag STRING COMMENT '短保品'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='智能开货中的短保品物料') 
-- LIFECYCLE 300;


