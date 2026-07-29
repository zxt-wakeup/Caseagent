--odps sql 
--********************************************************************--
--创建时间:2026-06-09 20:16:24
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not exists argo_2.dwd_argo_revice_collect_date_df(
--     shop_id STRING COMMENT '门店id',
--     order_code STRING COMMENT '订单号',
--     material_code STRING COMMENT '物料编码',
--     gaia_product_code STRING COMMENT 'GAIA 系统商品CODE',
--     line_no bigint COMMENT '行号'
-- )
-- COMMENT '收货即领用物料数据'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- )
-- ;

with revice_collect as (
    select t1.shop_id,t4.order_code,t4.sap_product_code as material_code,gaia_product_code,line_no
    from (
        select shop_id,sales_order_id,create_time
        from argo_2.src_scm_sales_order_usage_df
        where ds = '${todayhh}' 
        and usage_type = 'RECEIVE_TO_COLLECT'
    ) t1
    inner join (
        select sales_order_id,status,dr
        from argo_2.src_scm_sales_order_df
        where ds = '${todayhh}'
        and status = '1' and dr = 'N'
    ) t2
    on t1.sales_order_id = t2.sales_order_id
    left join (
        select scm_sales_order_id,shu_hai_order_code,material_code,material_name
        from argo_2.src_scm_sales_order_item_df
        where ds = '${todayhh}' 
        and shu_hai_order_code is not null
    ) t3
    on t2.sales_order_id = t3.scm_sales_order_id
    left join (
        select order_code,sap_product_code,gaia_product_code,line_no,item_status
        from udi.src_supc_gyl_t_hi_order_item_hh_df
        where ds = max_pt('udi.src_supc_gyl_t_hi_order_item_hh_df')
        and hh IN (SELECT MAX(cast(hh as int)) FROM udi.src_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.src_supc_gyl_t_hi_order_item_hh_df'))
        -- and item_status <> 'cancel'
    ) t4
    on t3.shu_hai_order_code = t4.order_code
    where t4.order_code is not null
    group by t1.shop_id,t4.order_code,t4.sap_product_code,gaia_product_code,line_no
)

insert overwrite table argo_2.dwd_argo_revice_collect_date_df PARTITION (ds = '${todayhh}')
select shop_id,order_code,material_code,gaia_product_code,line_no
from revice_collect
union 
select shop_id,order_code,material_code,gaia_product_code,line_no
from argo_2.dwd_argo_revice_collect_date_df
where ds = '${todayhh-1}' 