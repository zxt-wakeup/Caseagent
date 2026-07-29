--odps sql 
--********************************************************************--
--创建时间:2024-09-06 14:23:42
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.scm_sales_order_task_cancel_di PARTITION (ds = '${bizdate}')

select  
a.shop_id,a.shop_name,manager_region_name,a.create_time,
a.parent_category_id,a.parent_category_name,
case when is_cancel=1 then '未取消' else '已取消' end is_cancel,
case when shu_hai_order_count<>0 and  is_cancel=0 then '订单取消'
 when  shu_hai_order_count=0 and  is_cancel=0 then '开货数为0'
 else '未取消' end cancel_type
,shu_hai_order_count
from (
select  a.shop_id,a.shop_name,manager_region_name,a.create_time,
a.parent_category_id,a.parent_category_name,
count(distinct shu_hai_order_code) shu_hai_order_count, 
max(case when  shu_hai_order_item_status='cancel' or  shu_hai_order_code is null then 0 else 1 end) as is_cancel
from alg_prd.scm_sales_order_task_di  a  
left join  alg_prd.scm_sales_order_task_material_item_di  b
ON  a.id=b.task_id
and b.ds='${bizdate}'
left join alg_prd.src_sealstock_scm_sales_order_item_df c 
on b.scm_sales_order_item_id=c.id
and c.ds='${bizdate}'
left  join   
(
     SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_code -- 营业状态
            ,city_name -- 城市名称
    FROM cmdm.dim_pub_store_basic  a  
    WHERE ds = '${bizdate}'
        AND store_type = '大陆' 
        and  store_status_code='0'
) d  
on a.shop_id=d.pos_store_id
where a.ds='${bizdate}'
group by   a.shop_id,a.shop_name,manager_region_name,a.create_time,
a.parent_category_id,a.parent_category_name
) a














-- CREATE TABLE IF NOT EXISTS alg_prd_dev.scm_sales_order_task_cancel_di(
-- 	shop_id STRING COMMENT 'shopid',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 manager_region_name STRING COMMENT '大区经理',
-- 	 create_time STRING COMMENT '任务下发时间',
-- 	 parent_category_id STRING COMMENT '菜品分类id',
-- 	 parent_category_name STRING COMMENT '菜品分类名称',
-- 	 is_cancel STRING COMMENT '是否取消',
-- 	 cancel_type STRING COMMENT '取消类型',
-- 	 shu_hai_order_count DOUBLE COMMENT '蜀海订单数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='开货任务门店取消情况');


-- shop_id	shop_name	manager_region_name	create_time	parent_category_id	parent_category_name	is_cancel	cancel_type	shu_hai_order_count
-- 401B43A90B77ACE2000163E06628F061	杭州二十一店	郭晶晶	2024-09-05 17:35:27	112	果蔬	未取消	未取消	1

-- drop TABLE alg_prd_dev.scm_sales_order_task_cancel_di