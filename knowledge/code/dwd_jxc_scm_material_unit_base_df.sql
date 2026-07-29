--odps sql 
--********************************************************************--
--create time:2025-09-22 17:11:49
--********************************************************************--
--物料单位码表


-- create table if not EXISTS argo_2.dwd_jxc_scm_material_unit_base_df(
--     material_code string comment '物料code',
--     material_name string comment '物料名称',
--     material_base_unit_code string comment '物料基本单位code',
--     material_base_unit_name string comment '物料基本单位名称',
--     unit_molecule string comment '分子',
--     unit_denominator string comment '分母',
--     proportion double comment '物料单位比例',
--     material_unit_code string comment '可开货单位编码',
--     material_unit_name string comment '可开货单位名称'
-- )
-- comment '物料单位码表'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );




with 
---------------------------------物料基本单位的分子 分母------------------------------------
stock_material_unit as(
    SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,material_base_unit_name
      ,material_unit_code
      ,material_unit_name
      ,CAST(unit_denominator AS STRING) AS unit_denominator
      ,CAST(unit_molecule    AS STRING) AS unit_molecule
    FROM udi.src_chain_scm_stock_material_unit_df AS a
    WHERE ds = MAX_PT('udi.src_chain_scm_stock_material_unit_df')
    UNION 
----海豹单位转换
    SELECT c.material_code
        ,material_name
        ,c.material_base_unit_code
        ,NVL(nvl(c1_t.material_base_unit_name,c.material_base_unit_name),c1.unit_name) AS material_base_unit_name
        ,material_unit_code
        ,NVL(material_unit_name,c2.unit_name) AS material_unit_name
        ,unit_denominator
        ,unit_molecule
    from
        (
            select *
            FROM udi.src_scm_material_unit_conversion_df AS b 
            where b.ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
            AND NOT EXISTS(
                SELECT 1
                FROM udi.src_chain_scm_stock_material_unit_df AS a
                WHERE a.ds = MAX_PT('udi.src_chain_scm_stock_material_unit_df')
                AND a.material_code = b.material_code
                AND a.material_base_unit_code = b.material_base_unit_code
                AND a.material_unit_code = b.material_unit_code
            )
        ) c
    LEFT JOIN 
    (SELECT material_code,material_base_unit_code,max(material_base_unit_name) as material_base_unit_name
    FROM udi.src_chain_scm_stock_material_unit_df
    WHERE ds = MAX_PT('udi.src_chain_scm_stock_material_unit_df')
    GROUP BY material_code,material_base_unit_code
    ) c1_t
    ON  c.material_code = c1_t.material_code and c.material_base_unit_code = c1_t.material_base_unit_code
    LEFT JOIN 
    (SELECT 
        msehi AS unit_code -- 单位编码
        ,MAX(mseht) AS unit_name -- 单位名称
    FROM udi.src_caiwu_t006a_df 
    WHERE ds = MAX_PT('udi.src_caiwu_t006a_df')
    AND spras = '1'
    GROUP BY msehi
    ) c1 
    ON  c.material_base_unit_code = c1.unit_code
    LEFT JOIN 
    (SELECT 
        msehi AS unit_code -- 单位编码
        ,MAX(mseht) AS unit_name -- 单位名称
    FROM udi.src_caiwu_t006a_df 
    WHERE ds = MAX_PT('udi.src_caiwu_t006a_df')
    AND spras = '1'
    GROUP BY msehi
    ) c2
    on c.material_unit_code = c2.unit_code
    
),
--物料单位比例
materialProportion AS (
    SELECT 
        b.material_code material_code,
        b.material_name material_name,
        b.material_base_unit_code material_base_unit_code,
        b.material_base_unit_name material_base_unit_name,
        b.material_unit_code material_unit_code,
        b.material_unit_name material_unit_name,
        (stock_usage * unit_molecule) / unit_denominator AS proportion,
        unit_molecule,
        unit_denominator
    FROM (
        SELECT 
            b.material_code material_code,
            b.stock_usage stock_usage,
            b.stock_unit_code stock_unit_code,
            ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST(b.stock_usage AS DOUBLE) DESC) rn1
        FROM (
            SELECT 
                bom_relate_id,
                dish_code,
                ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC,bom_sort desc) rn 
            FROM udi.src_aidish_pro_bom_area_df 
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df') 
            AND change_status = "1" 
            AND dr = 'N' 
            AND channel_code IN ('SFWM','POS','315')
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id,
                materia_relate_id,
                material_code,
                stock_usage,
                stock_unit_code,
                dish_unicode
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') 
            AND status = 'Y' 
            AND dr = 'N'
        ) b
        ON a.bom_relate_id = b.bom_relate_id
        AND a.rn = 1
    ) a 
    right JOIN (
        SELECT 
            material_code,
            material_name,
            material_base_unit_code,
            material_base_unit_name,
            material_unit_code,
            material_unit_name,
            unit_molecule,
            unit_denominator
        FROM stock_material_unit
    ) b 
    ON a.material_code = b.material_code
    and rn1 = 1
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_scm_material_unit_base_df PARTITION (ds = '${bizdate}')
select 
    material_code,
    material_name,
    material_base_unit_code,
    material_base_unit_name,
    unit_molecule,
    unit_denominator,
    proportion,
    material_unit_code,
    material_unit_name
from materialProportion
;


---------------------------------------------------------------------------------------
---------------------------门店常用开货单位编码  获取unit_no（门店常用开货单位编码）-----------
--历史一个月实际下单单位
-- real_order AS (
--     SELECT 
--         b.material_code as material_code
--        ,b.unit_no  as  unit_no
--        ,MAX(unit_name) as unit_name
--     FROM 
--         (
--             SELECT  
--                 order_code,customer_code,create_time AS order_data
--             FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
--             AND order_status IN ('finish','process')
--             AND TO_CHAR(create_time,'yyyymmdd') >= '${bizdate_30}'
--         ) a 
--     INNER JOIN 
--         (
--             SELECT  
--                 order_code,sap_product_code AS material_code,unit_no,unit_name      
--             FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
--             WHERE ds = '${bizdate}' AND hh = '23'
--             AND item_status IN ('ready','delivery','init','receipt')
--             AND nvl(real_ship_num,order_num) > 0
--         ) b 
--     ON a.order_code = b.order_code
--     GROUP BY 
--        b.material_code
--        ,b.unit_no
-- ),

---------------------------------------------------------------------------------------
--------------------------------------替换物料级转换系数-----------------------------------
--替换物料级转换系数
-- material_raplace AS 
-- (
--     SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
--     FROM    alg_prd.src_jxc_scm_material_group_relation_df
--     WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
--     AND     dr = 'N'
-- ),
---------------------------------------------------------------------------------------
-------------------------------------------物料基本单位-----------------------------------
-- openstore_material_code as
-- (
--     SELECT material_code
--     FROM alg_prd.src_jxc_scm_open_goods_shop_material_df
--     WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
--     and deleted = 0
--     UNION
--     SELECT d.material_code as material_code
--     from ( 
--         select shop_id,shop_name,category_id,stock_days,work_time,deleted,type
--         FROM  alg_prd.src_jxc_scm_open_goods_shop_category_df
--         where ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
--         and deleted = 0
--         and type = 0
--     ) as c
--     INNER JOIN 
--     (
--         select material_code,category_id,category_name,parent_category_id,parent_category_name  
--         from alg_prd.src_jxc_scm_material_category_rel_df 
--         where ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
--     ) as d
--     ON c.category_id = d.category_id
--     WHERE 
--     NOT exists(
--         SELECT  1
--         FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df m
--         WHERE   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
--         and     c.shop_id = m.shop_id
--         AND     d.material_code = m.material_code
--         AND     m.deleted = 0
--     ) 
-- ),
-- openstore_material_name as
-- (
--     select material_code,material_name,material_base_unit_code
--     from alg_prd.src_jxc_scm_material_unit_conversion_df
--     where ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
-- ),
-- openstore_material_base_unit_name as
-- (
--     select unit_code material_base_unit_code,unit_name material_base_unit_name
--     from alg_prd.src_jxc_scm_unit_df
--     where ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
-- ),
-- --物料基本单位
-- material_unit_info as (
--     select x.material_code material_code,
--         z.material_base_unit_code material_base_unit_code,
--         max(w.material_base_unit_name) as material_base_unit_name,
--         max(z.material_name) as material_name
--     from openstore_material_code x
--     left join
--     openstore_material_name z
--     on x.material_code = z.material_code
--     left join
--     openstore_material_base_unit_name w
--     on z.material_base_unit_code = w.material_base_unit_code
--     group by x.material_code,
--         z.material_base_unit_code
-- )
---------------------------------------------------------------------------------------







