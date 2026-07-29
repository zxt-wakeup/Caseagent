--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-07 10:34:13
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with fore as (
SELECT
  pos_store_id,
  store_code,
  busi_date,
  forecast_date,
  date_type,
  dish_unicode,
  hh,
  hour_sale_cnt,
  day_sale_cnt,
  hour_sale_ratio,
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name,
  category_name
 FROM argo_2.dwd_dish_hour_forecast_df
 WHERE ds = MAX_PT('argo_2.dwd_dish_hour_forecast_df')
 and  forecast_date = '${today+1}'
 and category_name in (
    '河鲜海鲜类','毛肚类','牛肉类','猪产品','丸滑鱼糜类','禽蛋类','羊肉类','组合','叶菜类','根茎类','豆制品','菌类','组合类','粉面类','笋类','海菜类','套餐'
)
)
,
table1 as (
select a.store_code,c.store_name,forecast_date,
        case 
        when b.date_attribute = 1 then '节假日' 
        when b.date_attribute = 2 then '工作日'
        else '工作日' 
        end as data_type
        ,hh,a.dish_unicode,dish_name,standard_name,
        category_name,hour_sale_cnt,d.prepare_standard_seconds,d.group_role_code,d.group_role_name,d.window_can_prepare
from fore a
left join 
(select REPLACE(SUBSTR(use_date,1,13),'-','') as use_date,date_attribute
            FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
) b
ON  a.busi_date = b.use_date
left join (
select store_code,store_name,dish_unicode,dish_name,standard_name
from cmdm.dim_itm_dish
WHERE ds = MAX_PT('cmdm.dim_itm_dish') and is_sale = 'Y' and is_delete = 'N'
GROUP BY store_code,store_name,dish_unicode,dish_name,standard_name
) c 
on a.store_code = c.store_code
and a.dish_unicode = c.dish_unicode

left join
(
select store_code,dish_short_code,prepare_standard_seconds,group_role_code,group_role_name,window_can_prepare
from argo_2.src_t_dish_prepare_dish_config
where ds = MAX_PT('argo_2.src_t_dish_prepare_dish_config')
) d 
ON a.store_code = d.store_code
and a.dish_unicode = d.dish_short_code
)

INSERT OVERWRITE TABLE argo_2.ads_argo_prepare_dish_hour_df PARTITION(ds='${today}')
select  store_code,
        store_name,
        forecast_date,
        data_type,
        hh,
        dish_unicode,
        dish_name,
        standard_name,
        category_name,
        group_role_code,
        group_role_name,
        window_can_prepare,
        hour_sale_cnt,
        cast(prepare_standard_seconds as double) as prepare_standard_seconds,
        hour_sale_cnt * prepare_standard_seconds as sum_time
from table1
where store_name in ('北京七十二店','北京八十三店','北京八十二店')
;




-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_prepare_dish_hour_df(
-- store_code STRING COMMENT '门店编码',
-- store_name STRING COMMENT '门店名称',
-- forecast_date STRING COMMENT '预测日期',
-- data_type STRING COMMENT '日期类型',
-- hh INT COMMENT '小时，取值范围通常为0-23',
-- dish_unicode STRING COMMENT '菜品短编码',
-- dish_name STRING COMMENT '菜品名称',
-- standard_name STRING COMMENT '菜品规格',
-- category_name STRING COMMENT '菜品分类',
-- group_role_code STRING COMMENT '菜品绑定小组岗位编码',
-- group_role_name STRING COMMENT '菜品绑定小组岗位名称',
-- window_can_prepare STRING COMMENT '上菜房是否可备',
-- hour_sale_cnt DOUBLE COMMENT '菜品小时预测销量',
-- prepare_standard_seconds DECIMAL COMMENT '菜品备菜标准工时（秒）', 
-- sum_time DECIMAL COMMENT '小时菜品原始预测备菜工时（秒）,菜品预测备菜量×菜品备菜标准工时（秒)'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='岗位备菜预测原始数据表输出');

