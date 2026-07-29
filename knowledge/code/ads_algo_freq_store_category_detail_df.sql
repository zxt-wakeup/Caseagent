--odps sql 
--********************************************************************--
--创建时间:2026-01-06 10:51:25
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_algo_freq_store_category_detail_df(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 parent_category_name STRING COMMENT '一级父项分类',
-- 	 materia_group_code STRING COMMENT '物料集分类数量',
-- 	 group_name STRING COMMENT '物料集分类名称'
-- ) 
-- PARTITIONED BY (ds STRING)
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='开货频率输出的物料种类明细，过滤黑名单后') 
-- LIFECYCLE 36500;

--读取开货频率的店物料
with table1 as (
    SELECT
        pos_store_id,
        material_code
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
    GROUP BY pos_store_id,
    material_code
)
-- 过滤黑名单的数据
,table2 as (
    select 
        a.pos_store_id
        ,a.material_code 
    from table1 a
    WHERE   
    NOT EXISTS(
        SELECT  1
        FROM    argo_2.src_jxc_scm_open_goods_shop_material_df Y
        where   ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
        and     a.pos_store_id = y.shop_id
        AND     a.material_code = y.material_code
        AND     y.black_list_status = 1
        AND     y.deleted = 0)
)
,table3 as (
    SELECT
        a.id,
        a.material_group_id,
        a.material_id,
        b.group_code,
        b.group_name,
        a.sap_unit_name,
        a.sap_unit_code,
        a.material_code,
        a.material_name,
        a.ds
    FROM argo_2.src_jxc_scm_material_group_relation_df a
    left join 
    (select *
    from argo_2.src_jxc_scm_material_group_df
    where ds='${today-1}'
    and dr = 'N') b
    on a.material_group_id=b.id
    WHERE a.ds = max_pt('argo_2.src_jxc_scm_material_group_relation_df')
    and a.dr = 'N'
)
,table4 as (
    SELECT a.pos_store_id,
        a.material_code,
        COALESCE(b.group_code, a.material_code) AS materia_group_id,
        b.group_name
    from table2 a
    LEFT join table3 b
    on a.material_code = b.material_code
    GROUP BY a.pos_store_id,
         a.material_code,
         COALESCE(b.group_code, a.material_code),
         b.group_name
)
,table5 as (
    select a.pos_store_id,
    a.materia_group_id,
    a.material_code,
    b.parent_category_id,
    b.parent_category_name
    ,a.group_name
    from table4 a
    left join (                            
                SELECT  material_code
                    ,category_id
                    ,category_name
                    ,parent_category_id
                    ,parent_category_name
                    ,creator
                    ,create_time
                    ,last_modifier
                    ,last_modify_time
                    ,ds
            FROM    argo_2.src_jxc_scm_material_category_rel_df
            WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
            ) b
    on a.material_code = b.material_code
    GROUP BY a.pos_store_id,
    a.materia_group_id,
    a.material_code,
    b.parent_category_id,
    b.parent_category_name,
    a.group_name
)
,store AS 
(
    SELECT  pos_store_id
            ,store_code
            ,sap_store_id
            ,store_name
            ,customer_code as code
    FROM    argo_2.ads_algo_gyl_base_organization_day_df a
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    --and store_name = '三亚三店'
)

INSERT OVERWRITE TABLE argo_2.ads_algo_freq_store_category_detail_df PARTITION (ds = '${todayhh}')

    SELECT a.pos_store_id,
        s.store_code,
        s.store_name,
        a.material_code,
        a.parent_category_name,
        a.materia_group_id,
        a.group_name
from table5 a
left join store s
on a.pos_store_id = s.pos_store_id
;