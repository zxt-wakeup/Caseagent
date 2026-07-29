--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-22 18:07:18
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.test_dish_status_df(
--     store_code STRING COMMENT '门店编码',
-- 	material_code STRING COMMENT '物料编码',
-- 	dish_unicode STRING COMMENT '菜品短编码',
-- 	is_sale STRING COMMENT '是否在售',
-- 	is_delete STRING COMMENT '是否删除',
--     pos_store_id STRING COMMENT 'pos门店id'
-- )
-- COMMENT '物料对应菜品在售状态'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );

WITH item_status as (
    select sap_store_id,item_ipms_sku_code
    from (
        select shop_code as sap_store_id,item_ipms_sku_code
        from udi.src_yx_dws_biz_item_status_f_di
        where ds=max_pt('udi.src_yx_dws_biz_item_status_f_di')
        and shelf_status <> '下架'
        union all
        select sap_shop_code as sap_store_id,item_ipms_sku_code
        from udi.src_yx_dws_biz_item_status_f_di
        where ds=max_pt('udi.src_yx_dws_biz_item_status_f_di')
        and shelf_status <> '下架'
    )
    group by sap_store_id,item_ipms_sku_code
),


wm AS (
    SELECT a.shop_id as pos_store_id,
        st.store_code
        ,dish_code
        ,dish_short_code AS dish_unicode
        ,MAX(dish_name) AS dish_name
    FROM (
        select *
        from argo_2.src_takeaway_scm_pos_order_consume_di
        where ds <= '${bizdate}' AND ds >= '${bizdate_14}'
    ) AS a
    JOIN (
        select *
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    )  AS st
    ON a.shop_id = st.pos_store_id
    join item_status c
    on st.sap_store_id = c.sap_store_id
    and dish_short_code = item_ipms_sku_code
    -- WHERE EXISTS(
    --     SELECT 1
    --     FROM udi.src_yx_dws_biz_item_status_f_di AS a 
    --     WHERE a.ds = max_pt('udi.src_yx_dws_biz_item_status_f_di')
    --     --AND a.state_date = a.ds
    --     AND a.shelf_status <> '下架'
    --     AND (a.shop_code = st.sap_store_id
    --         OR a.sap_shop_code = st.sap_store_id)
    --     AND (dish_short_code = item_ipms_sku_code)
    -- )
    GROUP BY a.shop_id
        ,st.store_code
        ,dish_code
        ,dish_short_code
)

,sm AS (
    SELECT a.shop_id as pos_store_id,
        a.store_code
      ,a.material_code
FROM (
    SELECT a.shop_id
        ,b.store_code
        ,nvl(MAX(mt.parent_category_name),'1') AS parent_category_name
        ,a.material_code
        ,MAX(REPLACE(SUBSTR(a.change_time,1,10),'-','')) AS change_time --变更时间
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
    AND b.pos_store_id = a.shop_id
    LEFT JOIN argo_2.dwd_jxc_material_grading_df AS mt 
    ON mt.ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
    AND a.material_code = mt.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
    AND a.change_time >= TO_DATE('${bizdate_15}', 'yyyymmdd')
    AND a.change_time <= TO_DATE('${today}', 'yyyymmdd')
    AND change_type IN ('ADD_ORDER_GOODS')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = xlt.material_code
            AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
            )
    --AND b.store_name = '北京七十五店'
    GROUP BY a.shop_id,
        b.store_code,
        a.material_code
) AS a
WHERE (
    (parent_category_name IN ('果蔬','保鲜') AND change_time >= '${bizdate_7}')
    OR (parent_category_name NOT IN ('果蔬','保鲜') AND change_time >= '${bizdate_15}')
)
UNION
select 
        shop_id as pos_store_id,
        store_code,
        material_code
from argo_2.ads_algo_open_store_type_df AS a 
where ds =MAX_PT('argo_2.ads_algo_open_store_type_df')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = xlt.material_code
            AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
            )
    AND days_since_opengoods <= 7
    --AND a.shop_id = '4546C60584112203000163E06628F008'
)
insert overwrite table argo_2.test_dish_status_df PARTITION (ds = '${bizdate}')
select store_code,material_code,dish_unicode,is_sale,is_delete,pos_store_id
from (
SELECT 
    a.store_code,material_code
    ,NVL(b.dish_unicode,'0000000000') AS dish_unicode
    ,NVL(is_sale,'N') AS is_sale
    ,NVL(is_delete,'Y') AS is_delete
    ,a.pos_store_id
FROM 
    (SELECT 
        b.material_code,b.dish_unicode,a.pos_store_id,a.store_code
    FROM 
        (
            SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a 
    INNER JOIN 
        (SELECT 
            bom_relate_id_b AS bom_relate_id,material_code,dish_unicode
        FROM 
            udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
        WHERE 
            ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        GROUP BY bom_relate_id_b,material_code,dish_unicode
        ) b
    ON  a.bom_relate_id = b.bom_relate_id
    -- where a.pos_store_id = '6F3FF51CF00351AB000163E3D7430000' and b.dish_unicode='1016448'
    ) a 
LEFT JOIN 
    (SELECT dish_unicode,is_sale,is_delete,pos_store_id
    FROM 
        (
            select dish_unicode,is_sale,is_delete,store_code ,pos_store_id
            ,ROW_NUMBER() OVER (PARTITION BY dish_unicode,pos_store_id ORDER BY ts DESC,IF(is_sale = 'Y',0,1),IF(is_delete = 'Y',1,0)) rn
            from cmdm.dim_itm_dish 
            where ds = '${bizdate}'
            UNION 
            select dish_unicode,IF(eff_status = '1','Y','N') as is_sale ,IF(state = '1','N','Y') as is_delete ,shop_code,shop_id as pos_store_id
            ,ROW_NUMBER() OVER (PARTITION BY dish_unicode,shop_id ORDER BY update_time DESC,IF(eff_status = '1',0,1),IF(state = '1',0,1)) rn
            from argo_2.ads_yc_store_dish_df
            where ds = MAX_PT('argo_2.ads_yc_store_dish_df')
        )
    WHERE rn = 1 
    UNION    
    SELECT dish_unicode,'Y' AS is_sale,'N' AS is_delete,pos_store_id
    FROM wm 
    GROUP BY dish_unicode,pos_store_id
    ) b 
ON  a.dish_unicode = b.dish_unicode and a.pos_store_id = b.pos_store_id
UNION ALL 
SELECT store_code
      ,material_code
    ,'0000000000' AS dish_unicode
    ,'Y' AS is_sale
    ,'N' AS is_delete
    ,pos_store_id
FROM sm
)
GROUP BY store_code,material_code,dish_unicode,is_sale,is_delete,pos_store_id
;