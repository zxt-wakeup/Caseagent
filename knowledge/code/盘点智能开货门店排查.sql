---查看推送信息
SELECT *
FROM uds.scm_customer_product_rel_temp_v2
WHERE ds = 20240624
  AND shop_name ='赣州二店'
;

----查看是否满足限制逻辑
 
      -- 30天出货
    SELECT *
    FROM udi.ods_chain_scm_material_change_record_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
        --AND change_type = 'REDUCE_SALE'
        AND change_time BETWEEN DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd') AND TO_DATE('${bizdate}','yyyymmdd') -- 近7天有过流水
    AND shop_id = '44642E34607F7F44000163E06628F000'
    AND material_code = '4032422'
 ;

    -- 库存不为0
    SELECT *
    FROM udi.ods_chain_scm_inventory_df AS a
    WHERE ds = '${bizdate}'
        AND surplus_available_stock != 0 -- 库存!=0
            AND shop_id = '44642E34607F7F44000163E06628F000'
    AND material_code = '4032422'
;
  




----试点门店
WITH 
-----开货配置店物料
tb2 AS (SELECT x.pos_store_id AS shop_id,
                x.shop_name,
                x.material_code,
                z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    --INNER JOIN ( SELECT * FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df
                    --                    WHERE ds = MAX_PT('alg_prd.ads_jxc_scm_open_new_cycle_configuration_df')
                    --            ) q ON x.pos_store_id = q.pos_store_id 
                    --AND x.material_code = q.material_code
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
)
,tc AS (
-- 库存小于0 但近一个月未开货
    SELECT shop_id -- 门店id
            ,material_code -- 物料编码
            --,surplus_available_stock 
    FROM udi.ods_chain_scm_inventory_df AS a
    WHERE ds = '${bizdate}'
        AND 
            surplus_available_stock < 0  --库存小于0且近一个月有过开货记录
            --AND shop_id = 'C133539714000000A60000000016E000'
            AND NOT EXISTS(SELECT 1
                    FROM (
                        SELECT sap_product_code -- 物料编码
                                ,customer_code -- 门店编码
                                --,ROW_NUMBER() OVER(PARTITION BY sap_product_code,customer_code ORDER BY order_code) AS rn
                        FROM udi.ods_shuhai_t_hi_order_item_df 
                        WHERE ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                            -- AND create_time <= cast(DATEADD(TO_DATE(TO_CHAR(DATEADD(GETDATE(),-1,'dd')),'yyyymmdd'), 1,'dd') AS TIMESTAMP ) -- 历史三个月开货明细
                            -- AND create_time >= cast(DATEADD(TO_DATE(TO_CHAR(DATEADD(GETDATE(),-1,'dd')),'yyyymmdd'), -3,'mm') AS TIMESTAMP )
                            AND create_time <= cast(DATEADD(DATEADD(GETDATE(),-1,'dd'),1,'dd') as TIMESTAMP)
                            and create_time >= cast(DATEADD(DATEADD(GETDATE(),-1,'dd'),-1,'mm') as TIMESTAMP) 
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
                        FROM udi.ods_aidish_td_shop_df
                        WHERE ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                    )t_pos
                    ON t_shop.sap_code = t_pos.sap_shop_code
                    WHERE t_pos.shop_id IS NOT NULL
                    --AND t_open.rn = 1 
                      AND a.shop_id = t_pos.shop_id -- pos门店id
                      AND a.material_code = t_open.sap_product_code --AS material_code -- 物料编码
                        ))
INSERT OVERWRITE TABLE uds.scm_customer_product_rel_temp_v2 PARTITION (ds = '${bizdate}')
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
        incr.category_name,
        incr.parent_category_id,
        incr.parent_category_name,
        gp.material_group_id
FROM(
    SELECT *
    FROM udi.ods_chain_scm_customer_product_rel_df 
    WHERE ds = '${bizdate}'
    --WHERE ds = '20231021'
)main
INNER JOIN(
    SELECT DISTINCT shop_id
                    ,material_code
    FROM(
      -- 30天出货
    SELECT shop_id
            ,material_code
    FROM udi.ods_chain_scm_material_change_record_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
        --AND change_type = 'REDUCE_SALE'
        AND change_time BETWEEN DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd') AND TO_DATE('${bizdate}','yyyymmdd') -- 近7天有过流水
    GROUP BY shop_id
            ,material_code

    UNION

    -- 库存不为0
    SELECT shop_id -- 门店id
            ,material_code -- 物料编码
    FROM udi.ods_chain_scm_inventory_df AS a
    WHERE ds = '${bizdate}'
        AND surplus_available_stock != 0 -- 库存!=0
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
LEFT JOIN(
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
WHERE 
---3.试点门店单独添加物料
EXISTS(SELECT 1
           FROM tb2
           WHERE main.shop_id = tb2.shop_id
             AND main.sap_code = tb2.material_code
           )
---4.剔除负库存且近一个月未开过货的物料
  AND NOT EXISTS(SELECT 1 FROM tc
                    WHERE info.shop_id = tc.shop_id
                      AND info.material_code = tc.material_code
                )
;