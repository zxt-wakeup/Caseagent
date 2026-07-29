--@exclude_input=udi.src_aidish_pro_bom_stock_consume_df
--@exclude_input=udi.src_aidish_pro_bom_area_df
--@exclude_input=argo_2.src_jxc_scm_material_category_rel_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.src_jxc_scm_unit_df
--@exclude_input=argo_2.src_jxc_scm_material_unit_conversion_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_category_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=udi.src_ipms_pro_bom_material_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-14 11:18:47
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
-- md AS 
-- (
--     SELECT  store_code
--             ,store_old_code
--             ,pos_store_id
--             ,store_name
--             ,NVL(city_code,1) AS city_id
--             ,1 AS cou
--             ,customer_code
--     FROM    argo_2.ads_algo_gyl_base_organization_day_df
--     WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
--     AND     nation_code = 'CHN'
-- )
-- ,st AS 
-- (
--     SELECT      --门店
--             md.pos_store_id
--             ,md.store_code
--             ,md.store_name
--             ,bom_relate_id
--             ,dish_code
--             ,3 AS rn --将门店级别设置为3
--     FROM    udi.src_aidish_pro_bom_area_df AS a --bom区域
--     JOIN    md
--     ON      a.area_code = md.pos_store_id
--     WHERE   a.area_type = 3 --在BOM区域表中查找出门店级别
--     AND     a.ds = '${bizdate}'
--     AND     a.change_status = "1"
--     AND     channel_code IN ('SFWM','POS','315')
--     AND     a.dr = 'N'
-- )
-- ,ct AS 
-- (
--     SELECT      --城市
--             md.pos_store_id
--             ,md.store_code
--             ,bom_relate_id
--             ,dish_code
--             ,md.store_name
--             ,2 AS rn
--     FROM    udi.src_aidish_pro_bom_area_df AS a
--     JOIN    md
--     ON      a.area_code = md.city_id
--     WHERE   a.area_type = 2
--     AND     a.ds = '${bizdate}'
--     AND     a.change_status = "1"
--     AND     channel_code IN ('SFWM','POS','315')
--     AND     a.dr = 'N'
-- )
-- ,cou AS 
-- (
--     SELECT      --全国
--             md.pos_store_id
--             ,md.store_code
--             ,bom_relate_id
--             ,dish_code
--             ,md.store_name
--             ,1 AS rn
--     FROM    udi.src_aidish_pro_bom_area_df AS a
--     JOIN    md
--     ON      IF(a.area_code = '',1,1) = md.cou
--     WHERE   a.area_type = 1
--     AND     a.ds = '${bizdate}'
--     AND     a.change_status = "1"
--     AND     channel_code IN ('SFWM','POS','315')
--     AND     a.dr = 'N'
-- )
-- ,d_bom AS 
-- (
--     SELECT  pos_store_id
--             ,store_code
--             ,store_name
--             ,bom_relate_id
--             ,dish_code
--             ,rn
--     FROM    st --门店
--     UNION ALL
--     SELECT  pos_store_id
--             ,store_code
--             ,store_name
--             ,bom_relate_id
--             ,dish_code
--             ,rn
--     FROM    ct
--     UNION ALL
--     SELECT  pos_store_id
--             ,store_code
--             ,store_name
--             ,bom_relate_id
--             ,dish_code
--             ,rn
--     FROM    cou
-- ),
tb_fgd AS 
(
    SELECT  pos_store_id
            ,store_name
            ,dish_code
            ,material_code
            ,material_name
            ,standard_name
            ,stock_usage
            ,stock_unit_code
            ,stock_unit --物料单位
            ,dish_unicode
            ,standard_relate_id
            ,materia_relate_id
            ,priority
            ,re_name
    FROM    (
                SELECT  a.pos_store_id
                        ,a.store_name
                        ,a.dish_code
                        ,b.material_code
                        ,b.material_name
                        ,b.standard_name
                        ,b.stock_usage
                        ,b.stock_unit_code
                        ,b.stock_unit --物料单位
                        ,b.dish_unicode
                        ,b.standard_relate_id
                        ,materia_relate_id
                        ,priority
                        ,c.re_name
                        ,ROW_NUMBER() OVER (PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST(b.stock_usage AS INT) DESC ) rn1
                FROM    (
                            SELECT a.pos_store_id,store_name,a.store_code,dish_code,bom_relate_id
                            FROM argo_2.dwd_bom_relate_view_df a
                            left join argo_2.ads_algo_gyl_base_organization_day_df b
                            on a.pos_store_id = b.pos_store_id 
                            and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
                            where a.ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                        ) a
                INNER JOIN  (
                                SELECT  bom_relate_id
                                        ,materia_relate_id
                                        ,material_code
                                        ,material_name
                                        ,standard_name
                                        ,standard_relate_id
                                        ,stock_usage
                                        ,stock_unit
                                        ,stock_unit_code
                                        ,dish_unicode
                                        ,priority 
                                FROM    udi.src_aidish_pro_bom_stock_consume_df
                                WHERE   ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df')
                                AND     status = 'Y'
                                AND     dr = 'N'
                            ) b
                ON      a.bom_relate_id = b.bom_relate_id
                LEFT JOIN   (
                                SELECT  bom_relate_id
                                        ,relate_id
                                        ,WM_CONCAT(DISTINCT ',',material_name) AS re_name 
                                FROM    udi.src_ipms_pro_bom_material_df
                                WHERE   ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
                                AND     dr = 'N'
                                GROUP BY bom_relate_id,relate_id
                            ) c
                ON      a.bom_relate_id = c.bom_relate_id AND b.materia_relate_id = c.relate_id
                -- WHERE   a.rn = 1 
            ) 
    WHERE   rn1 = 1
)
,loss as (
    SELECT dish_code,material_code,MAX(loss_rate) max_loss_rate,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
        AND loss_rate > 0
        AND dr = 'N'
    GROUP BY dish_code,material_code
)
,store_dish_material_base AS 
(
    SELECT  tb_fgd.pos_store_id,tb_fgd.dish_code,tb_fgd.material_code,
        max(store_name) store_name,max(material_name) material_name,max(re_name) re_name
    FROM    tb_fgd
    GROUP BY tb_fgd.pos_store_id
             ,tb_fgd.dish_code
             ,tb_fgd.material_code
)
,dish_bom as (
    SELECT dish_code,main_dish_flag
    FROM (
        SELECT dish_code,main_dish_flag,ROW_NUMBER() OVER (PARTITION BY dish_code ORDER BY updated_time DESC) rn
        FROM 
        alg_prd.src_aidish_pro_dish_bom_df
        WHERE ds=MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
    )t WHERE rn=1
    
    GROUP BY dish_code,main_dish_flag
)

-- 同一物料不同菜re_name不同
insert overwrite table argo_2.dim_jxc_bom_base_df partition(ds = '${bizdate}')
select 
    pos_store_id,a.dish_code,a.material_code,store_name,material_name,re_name
    ,loss_rate,main_dish_flag
from store_dish_material_base a 
LEFT JOIN loss b on a.dish_code=b.dish_code and a.material_code=b.material_code
LEFT JOIN dish_bom c ON a.dish_code=c.dish_code
;


-- DROP table dim_jxc_bom_base_df;
-- CREATE TABLE IF NOT EXISTS dim_jxc_bom_base_df(
-- 	pos_store_id STRING COMMENT '门店POS系统ID',
--     dish_code STRING COMMENT '菜品编码',
--     material_code STRING COMMENT '物料编码',
--     store_name STRING COMMENT '门店名称',
--     material_name STRING COMMENT '物料名称',
--     re_name STRING COMMENT '物料集信息'
-- ) 
-- COMMENT '门店菜品物料bom'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 

