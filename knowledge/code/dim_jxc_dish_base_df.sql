--odps sql 
--********************************************************************--
--创建时间:2026-01-15 18:28:59
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE argo_2.dim_jxc_dish_base_df PARTITION (ds = '${bizdate}')
SELECT 
    shop_id,dish_code,dish_name 
    ,if(eff_status=1 and state=1,1,0) is_sale
FROM argo_2.ads_yc_store_dish_df
WHERE ds = MAX_PT('argo_2.ads_yc_store_dish_df')
UNION 
SELECT 
    pos_store_id as shop_id,dish_code,dish_name
    ,if(is_sale = 'Y' and is_delete = 'N',1,0) is_sale
FROM 
cmdm.dim_itm_dish
where ds = MAX_PT('cmdm.dim_itm_dish')


-- DROP table dim_jxc_dish_base_df;
-- CREATE TABLE IF NOT EXISTS dim_jxc_dish_base_df(
-- 	pos_store_id STRING COMMENT '门店POS系统ID',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     is_sale BIGINT COMMENT '是否在售'
-- )
-- COMMENT '门店菜品基础信息'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');
   