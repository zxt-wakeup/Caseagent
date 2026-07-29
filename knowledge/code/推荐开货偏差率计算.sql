--odps sql 
--********************************************************************--
--创建时间:2025-07-04 13:46:09
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
select adb_time,store_name,store_code,material_code,material_name,parent_category_name,recommendnum as hc_recommendnum,version,real_order,
store_status_name,order_date_recommend_byyy,recommend_byyy,material_base_unit_name from alg_prd.ads_seal_stock_all_index_di
where ds = '20250723'
AND store_status_name = '营业' 
and version is not null
and parent_category_name in ('果蔬','保鲜')
)

,table2 as (
select store_code,store_name,material_code,material_name,recommendnum,recommendnum_1,recommendunit,hood_order_type,order_type from alg_prd_dev.ads_algo_material_recommend_check_df_wxyfruittest
where ds = '2025072311'
and parent_category_name in ('果蔬','保鲜')
and hood_order_type is not null
)
,table3 as (

select t2.store_code,t2.store_name,t2.material_code,t2.material_name,recommendnum,recommendnum_1,recommendunit,hood_order_type,t2.order_type,
t1.hc_recommendnum,t1.real_order,
t1.order_date_recommend_byyy,
t1.recommend_byyy,
material_base_unit_name,
ord_way
from table2 t2
join table1 t1 
on t2.store_code = t1.store_code
and t2.material_code = t1.material_code
left join (select * from alg_prd_dev.ads_algo_fruit_vegetable_test_v2
where ds='2025072310'
) a
on t2.store_code = a.store_code
and t2.material_code = a.material_code
)


select 
COUNT(*) AS 总记录数,
    SUM(CASE WHEN order_date_recommend_byyy = hc_recommendnum THEN 1 ELSE 0 END) AS 匹配记录数,
    ROUND(SUM(CASE WHEN order_date_recommend_byyy = hc_recommendnum THEN 1 ELSE 0 END) / COUNT(*), 4) AS 匹配占比

from table3
where ord_way is not null
and ord_way <> '无销售数据';
GROUP BY hood_order_type,ord_way;





SELECT
    COUNT(*) AS 总记录数,
    SUM(CASE WHEN t1.real_order = t1.order_date_recommend_byyy THEN 1 ELSE 0 END) AS 匹配记录数,
    ROUND(SUM(CASE WHEN t1.real_order = t1.order_date_recommend_byyy THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS 匹配占比
FROM table2 t2
LEFT JOIN table1 t1 
ON t2.store_code = t1.store_code
AND t2.material_code = t1.material_code;



select count(1) from alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test
where ds = '2025070310'
and cutoff_flag = 1;

select order_type,COUNT(1) from alg_prd_dev.ads_algo_fruit_vegetable_test
where ds = '2025070410'
GROUP BY order_type;