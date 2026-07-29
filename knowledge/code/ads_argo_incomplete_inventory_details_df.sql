--odps sql 
--********************************************************************--
--创建时间:2026-03-30 16:21:51
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table argo_2.ads_argo_incomplete_inventory_details_df(
--     busi_date string COMMENT '日期',
--     store_name string COMMENT '门店名称',
--     task_code string COMMENT '盘点任务子编号',
--     task_name string COMMENT '盘点任务名称',
--     material_code string COMMENT '盘点物料编码',
--     material_name string COMMENT '盘点物料名称',
--     parent_category_name string COMMENT '物料一级分类'
-- )
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='未完成盘点任务明细');

with table as (
select 
  task_code,
  a.task_code_group,
  city_code,
  city_name,
  province_name,
  province_code,
  shop_code,
  a.shop_name,
  a.shop_id,
  sap_shop_code,
  task_status,
  dr,
  creator,
  modifier,
  operation_code,
  operation_name,
  a.create_time,
  a.update_time,
  own_category_id,
  own_category_name,
  kpad_stop_flag,
  fail_reason,
  overall_dept,
  second_own_category_id_str,
  second_own_category_name_str 
  from argo_2.scm_stock_task_shop_new a 
where a.pt = MAX_PT('argo_2.scm_stock_task_shop_new')
and REPLACE(SUBSTR(a.update_time,1,10),'-','') >= '${today-7}'
and task_code_group in (select task_code
from argo_2.src_argo_mid_inventory_task_code_df
where ds = MAX_PT('argo_2.src_argo_mid_inventory_task_code_df')
)
 and task_status = 11 
),
mid_store as (
    select pos_store_id,a.store_name,mid_operation,take_date
    from argo_2.src_argo_mid_store_df a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_name = b.store_name
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds = max_pt('argo_2.src_argo_mid_store_df')
    and take_date <= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd')
)
,table1 as (
select a.task_code,b.task_name,a.task_code_group,a.shop_name,a.shop_id,b.task_begin_time,b.task_status 
from table a 
left join (
    select task_code,task_name,task_code_group,task_begin_time,task_status from argo_2.scm_stock_task_new
    where pt = MAX_PT('argo_2.scm_stock_task_new')
    and task_status = 11
) b on a.task_code_group = b.task_code_group
and a.task_code = b.task_code
)
,
table2 as (
    select a.task_code,a.task_name,a.shop_name,a.busi_date,b.material_code,b.material_name,c.parent_category_name
    from (
        select 
            task_code,task_name,shop_name,shop_id,
            IF(CAST(SUBSTR(task_begin_time,12,2) AS BIGINT) >= 21, 
            TO_CHAR(dateadd(task_begin_time, 1, 'dd'), 'yyyymmdd'), 
            TO_CHAR(task_begin_time, 'yyyymmdd')) AS busi_date,
            REPLACE(SUBSTR(task_begin_time,1,10),'-','') as task_begin_time 
        from table1
        where shop_name in (
            select store_name from mid_store
        )
        and REPLACE(SUBSTR(task_begin_time,1,10),'-','')<= '${today-1}'
    ) a
    left join (
        SELECT
            CASE
                WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
                    THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
                ELSE TO_CHAR(inventory_date, 'yyyymmdd')
            END AS busi_date,
            shop_id,
            shop_name,
            material_code,
            material_name,
            task_code
        FROM udi.src_chain_scm_inventory_count_details_hh
        WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_hh')
          AND shop_name IN (
              SELECT store_name
              FROM mid_store
          )
          AND count_type IN ('1', '3')
          and date_format(create_time,'yyyymmdd') >= '${today-7}'
    ) b
    on a.shop_id = b.shop_id
    and a.busi_date = b.busi_date
    and a.task_code = b.task_code
    left join (
        select material_code,max(parent_category_name) parent_category_name
        from argo_2.dwd_jxc_material_grading_df
        where ds = max_pt('argo_2.dwd_jxc_material_grading_df')
        group by material_code
    ) c
    on b.material_code = c.material_code
)


insert overwrite table argo_2.ads_argo_incomplete_inventory_details_df partition(ds = '${todayhh}')
select busi_date,shop_name,task_code,task_name,material_code,material_name,parent_category_name
from table2
where busi_date = '${today-1}'
;
