--odps sql 
--********************************************************************--
--创建时间:2026-01-14 15:30:46
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
    SELECT main.id,
        main.corp_code,
        main.customer_code,
        main.source_code,
        main.sku_code,
        main.spu_code,
        main.storage_type,
        main.storage_code,
        main.storage_name,
        main.is_default,
        main.min_quantity,
        main.creator,
        main.create_time,
        main.last_modifier,
        main.last_modify_time,
        main.status,
        main.category_third_id,
        main.sku_name,
        main.sku_type,
        main.sap_code,
        main.unit_name,
        main.unit_code,
        main.sku_specs,
        main.sku_name_py_full,
        main.sku_name_py_short,
        main.business_type,
        main.category_name,
        main.sap_shop_code,
        main.shop_code,
        main.shop_id,
        main.shop_name,
        main.city_code,
        main.city_name,
        main.province_name,
        main.province_code,
        cate.category_two_id,
        cate.category_two_name,
        cate.category_one_id,
        cate.category_one_name,
        main.dr,
        CAST(UNIX_TIMESTAMP(GETDATE()) AS BIGINT) AS etl_time,
        incr.category_id,
        incr.category_name AS own_category_name,
        incr.parent_category_id AS own_category_parent_id,
        incr.parent_category_name AS own_category_parent_name,
        gp.material_group_id,
        fl_2.category_id_2,
        fl_2.category_name_2
FROM(
    SELECT *
    FROM udi.ods_chain_scm_customer_product_rel_df 
    WHERE ds = '${bizdate}'
)main
INNER JOIN(
    SELECT DISTINCT shop_id
                    ,material_code
    FROM(
    -- 从蜀海开货明细中获取material_code和shop_id
    SELECT t_pos.shop_id -- pos门店id
            ,t_open.sap_product_code AS material_code -- 物料编码
    FROM (
        SELECT sap_product_code -- 物料编码
                ,customer_code -- 门店编码
                ,ROW_NUMBER() OVER(PARTITION BY sap_product_code,customer_code ORDER BY order_code) AS rn
        FROM udi.ods_shuhai_t_hi_order_item_df 
        WHERE ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
            -- AND create_time <= cast(DATEADD(TO_DATE(TO_CHAR(DATEADD(GETDATE(),-1,'dd')),'yyyymmdd'), 1,'dd') AS TIMESTAMP ) -- 历史三个月开货明细
            -- AND create_time >= cast(DATEADD(TO_DATE(TO_CHAR(DATEADD(GETDATE(),-1,'dd')),'yyyymmdd'), -3,'mm') AS TIMESTAMP )
            --截止当前7天出库
            AND create_time <= cast(DATEADD(DATEADD(GETDATE(),-1,'dd'),1,'dd') as TIMESTAMP)
            and create_time >= cast(DATEADD(DATEADD(GETDATE(),-1,'dd'),-7,'dd') as TIMESTAMP) 
    )t_open
    LEFT OUTER JOIN(
        -- 蜀海基本信息
        SELECT code
                ,sap_code
        FROM udi.ods_shuhai_t_base_organization_df
        WHERE ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    )t_shop
    ON t_open.customer_code = t_shop.code
    LEFT OUTER JOIN(
        -- 获取中台信息
        SELECT sap_shop_code -- sap门店编码
                ,shop_id -- 门店pos_id
        FROM udi.ods_supply_td_shop_df
        WHERE ds = MAX_PT('udi.ods_supply_td_shop_df')
    )t_pos
    ON t_shop.sap_code = t_pos.sap_shop_code
    WHERE t_open.rn = 1 AND t_pos.shop_id IS NOT NULL

    UNION

    -- 7天出货
    SELECT shop_id
            ,material_code
    FROM udi.ods_chain_scm_material_change_record_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time BETWEEN DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd') AND TO_DATE('${bizdate}','yyyymmdd') -- 昨日有售 （改至截至当前三十天出库记录）
    GROUP BY shop_id
            ,material_code

    UNION

    -- 库存不为0
    SELECT shop_id -- 门店id
            ,material_code -- 物料编码
    FROM udi.ods_chain_scm_inventory_df 
    WHERE ds = '${bizdate}'
        AND surplus_available_stock != 0 -- 总库存不为0
    )
)info
ON main.shop_id = info.shop_id
    AND main.sap_code = info.material_code
LEFT OUTER JOIN(
    -- 获取三级分类的一二级信息
    SELECT three.category_id -- 三级分类
            ,two.category_id AS category_two_id -- 二级分类id
            ,two.category_name AS category_two_name -- 二级分类名称
            ,one.category_id AS category_one_id -- 一级分类id
            ,one.category_name AS category_one_name -- 一级分类名称
    FROM(
        SELECT parent_category_id -- 二级分类
                ,category_id -- 三级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )three
    LEFT OUTER JOIN(
        SELECT category_id -- 二级分类
                ,category_name -- 二级分类
                ,parent_category_id -- 一级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )two
    ON three.parent_category_id = two.category_id
    LEFT OUTER JOIN(
        SELECT category_id -- 一级分类
                ,category_name -- 一级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )one
    ON two.parent_category_id = one.category_id   
)cate
ON main.category_third_id = cate.category_id
LEFT OUTER JOIN(
    SELECT material_code
            ,category_id
            ,category_name
            ,parent_category_id
            ,parent_category_name
    FROM udi.ods_chain_scm_material_category_rel_df
    WHERE ds = '${bizdate}'
)incr
ON main.sap_code = incr.material_code
INNER JOIN(
    -- 取理论库存
    SELECT shop_id -- 门店id
            ,material_code -- 物料编码
    FROM udi.ods_chain_scm_inventory_df
    WHERE ds = '${bizdate}'
        AND surplus_available_stock != 0 -- 总库存不为0
)inventory
ON main.sap_code = inventory.material_code
        AND main.shop_id = inventory.shop_id
LEFT JOIN alg_prd.src_jxc_scm_material_group_relation_df AS gp  ---获取物料集分类
  ON main.sap_code = gp.material_code
 AND gp.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 AND gp.dr = 'N'
LEFT JOIN (SELECT material_code
                      ,MAX(category_id) AS category_id_2
                      ,MAX(category_name) AS category_name_2
              FROM udi.ods_chain_scm_material_category_rel_df
              WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            GROUP BY material_code
            ) AS fl_2
  ON main.sap_code = fl_2.material_code
)
INSERT OVERWRITE TABLE argo_2.ads_scm_collect_discard_product_rel_di PARTITION (ds,config_value)
SELECT  tb.id,
        tb.corp_code,
        tb.customer_code,
        tb.source_code,
        tb.sku_code,
        tb.spu_code,
        tb.storage_type,
        tb.storage_code,
        tb.storage_name,
        tb.is_default,
        tb.min_quantity,
        tb.creator,
        tb.create_time,
        tb.last_modifier,
        tb.last_modify_time,
        tb.status,
        tb.category_third_id,
        tb.sku_name,
        tb.sku_type,
        tb.sap_code,
        tb.unit_name,
        tb.unit_code,
        tb.sku_specs,
        tb.sku_name_py_full,
        tb.sku_name_py_short,
        tb.business_type,
        tb.category_name,
        tb.sap_shop_code,
        tb.shop_code,
        tb.shop_id,
        tb.shop_name,
        tb.city_code,
        tb.city_name,
        tb.province_name,
        tb.province_code,
        tb.category_two_id,
        tb.category_two_name,
        tb.category_one_id,
        tb.category_one_name,
        tb.dr,
        tb.etl_time,
        tb.category_id,
        tb.own_category_name,
        tb.own_category_parent_id,
        tb.own_category_parent_name,
        tb.material_group_id,
        tb.category_id_2,
        tb.category_name_2,
        '${bizdate}',
        b.config_value
FROM tb
JOIN (
        SELECT material_code,config_value
                --value='CENTRAL_COLLECT' -- 领用物料标签
                --value='CENTRAL_DISCARD' -- 废弃物料标签
        FROM argo_2.src_scm_material_configuration_item_df
        WHERE ds=MAX_PT('argo_2.src_scm_material_configuration_item_df')
        AND config_type = 'LABEL'
        AND dr = 'N'
        AND config_value IN ('CENTRAL_COLLECT','CENTRAL_DISCARD')
        group by material_code,config_value
    ) AS b  
  ON tb.sap_code = b.material_code
;



INSERT INTO udi.backflow_flag PARTITION (ds = '${bizdate}')
SELECT DISTINCT 'scm_discard_product_rel' AS key
        , etl_time AS value
FROM argo_2.ads_scm_collect_discard_product_rel_di
WHERE ds = '${bizdate}'
  AND config_value = 'CENTRAL_DISCARD'
UNION 
SELECT DISTINCT 'scm_collect_product_rel' AS key
        , etl_time AS value
FROM argo_2.ads_scm_collect_discard_product_rel_di
WHERE ds = '${bizdate}'
  AND config_value = 'CENTRAL_COLLECT';

