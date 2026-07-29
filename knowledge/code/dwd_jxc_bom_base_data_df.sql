--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=cmdm.dim_itm_dish
--odps sql 
--********************************************************************--
--创建时间:2025-11-19 14:37:30
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.dwd_jxc_bom_base_data_df(
--     pos_store_id string comment 'pos门店id',
--     store_code string comment '门店编码',
--     dish_code string comment '菜品编码',
--     material_code string comment '物料编码',
--     material_name string comment '物料名称',
--     standard_name string comment '规格名称',
--     stock_usage string comment '库存单位用量',
--     stock_unit_code string comment '库存单位code',
--     stock_unit_name string comment '库存单位名称',
--     dish_unicode string comment '菜品唯一短编码',
--     standard_relate_id string comment '规格编码',
--     loss_rate string comment '损耗率'
-- )
-- COMMENT 'bom信息基础表'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- )
-- LIFECYCLE 10
-- ;


with 
material_stock_usage AS (
    SELECT 
        pos_store_id,store_code,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit,dish_unicode,standard_relate_id
    FROM (
        SELECT 
            a.pos_store_id,a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
            ,b.stock_unit_code,b.stock_unit,b.dish_unicode,b.standard_relate_id
            ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT pos_store_id,
            store_code,
            bom_relate_id,
            dish_code
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id_b AS bom_relate_id,materia_relate_id,material_code,material_name_b AS material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
            WHERE ds = Max_pt('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        ) b
        ON  a.bom_relate_id = b.bom_relate_id
            
    )
    WHERE rn1 = 1
),
loss as (
    SELECT dish_code,material_code,MAX(loss_rate) max_loss_rate,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
        AND loss_rate > 0
        AND dr = 'N'
    GROUP BY dish_code,material_code
)


insert overwrite table argo_2.dwd_jxc_bom_base_data_df partition(ds = '${bizdatehh}')
select 
    pos_store_id,store_code,t1.dish_code,t1.material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit,dish_unicode,standard_relate_id,loss_rate
from material_stock_usage t1
left join loss t2
on t1.dish_code = t2.dish_code
    and t1.material_code = t2.material_code
;


