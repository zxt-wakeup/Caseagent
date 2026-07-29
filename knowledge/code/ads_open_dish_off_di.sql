
--odps sql 
--********************************************************************--
--创建时间:2025-03-06 11:05:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：菜品上下架报警
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SET odps.sql.mapper.split.size=64;
set odps.stage.reducer.num=999;
set odps.service.mode=off;

set odps.stage.mapper.mem=4096;
set odps.stage.reducer.mem=4096;
set odps.stage.joiner.mem=4096;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;

----------下架
WITH 
md AS (SELECT a.pos_store_id store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
                ,re_name
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,c.re_name
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                    SELECT 
                        pos_store_id as store_code,bom_relate_id,dish_code
                        FROM argo_2.dwd_bom_relate_view_df
                        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                LEFT JOIN 
                    (SELECT 
                        bom_relate_id,relate_id,WM_CONCAT(DISTINCT ',',material_name) AS re_name
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_ipms_pro_bom_material_df
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_ipms_pro_bom_material_df') 
                      AND dr ='N'
                    GROUP BY bom_relate_id,relate_id
                    ) c
                ON  a.bom_relate_id = c.bom_relate_id
                AND b.materia_relate_id = c.relate_id
                --WHERE a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
-----开货配置店物料
,tb AS (SELECT  x.pos_store_id,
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
-------------------------------------------以上是bom相关
,mdxj AS (
    select
    a.id  ,
    case a.process_status
    WHEN 1 then '未提交'
    WHEN 2 then '待审核'
    WHEN 3 then '审核中'
    WHEN 4 then '审核通过'
    WHEN -1 then '审核不通过'
    end 流程状态 ,
    b.store_code AS shop_id,
    b.store_name,
    a.dish_code,
    a.dish_name,
    material_code,
    material_name,
    if_open,
    if_replace_open,
    FROM_UNIXTIME(cast(a.off_shelf_time/1000 as BIGINT )) 下架时间,
    FROM_UNIXTIME(cast(submit_time/1000 as bigint)) 提交时间 , 
    --DATEDIFF(FROM_UNIXTIME(cast(a.off_shelf_time/1000 as BIGINT )),FROM_UNIXTIME(cast(submit_time/1000 as bigint)),'mi') 时间间隔,
    --a.off_shelf_time,submit_time,
    applicant_name,
    applicant_job_name,
    applicant_dept_name
    ,c.re_name
    from udi.src_chain_scm_wf_off_shelf_df  a 
    left join (select distinct off_shelf_id,store_name,store_code
    from  udi.src_chain_scm_wf_off_shelf_shop_df where dr='N'
    and ds='${bizdatehh}') b 
    on a.id=b.off_shelf_id
    left join (
        select tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
            ,IF(tb.material_code IS NOT NULL,'是','否') AS if_open
            ,IF(b.material_code IS NOT NULL,'是','否') AS if_replace_open
            ,tb_fgd.re_name
        from tb_fgd    
        LEFT JOIN tb 
        ON tb_fgd.store_code = tb.pos_store_id
        AND tb_fgd.material_code = tb.material_code
        LEFT JOIN 
            (SELECT
                material_code,MAX(material_group_id) AS material_replace_code
            FROM alg_prd.src_jxc_scm_material_group_relation_df
            WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
            GROUP BY material_code
            ) b  
        ON  tb_fgd.material_code = b.material_code
        GROUP BY tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
            ,IF(tb.material_code IS NOT NULL,'是','否')
            ,IF(b.material_code IS NOT NULL,'是','否')
            ,tb_fgd.re_name
    ) c  
    on b.store_code=c.store_code
    and a.dish_code=c.dish_code
    --智能开货门店
    inner join (
                            SELECT 
                                distinct b.store_name,b.shop_id,b.store_code
                            FROM    
                                (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer
                                WHERE SUBSTR(hs,1,8) >=  '20240201' AND check_status = '2'
                                AND type IN ('experiment02','experiment01','cutorder') AND status IN ('0','3')
                                ) a 
                            LEFT JOIN 
                                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
                                WHERE SUBSTR(ds,1,8) >=  '20240201') b  
                            ON  a.data_id = b.data_id
                            where b.store_name  is not null
    AND b.shop_id IN (SELECT  shop_id
                    FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                    WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                    AND     config_id = 10062
                    AND     dr = 'N')
                                )d 
                    on b.store_name=d.store_name                
    where (
        FROM_UNIXTIME(cast(submit_time/1000 as bigint))> 
        case when SUBSTR('${bizdatehh}',9,2)='08' 
            then concat(
                    CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4)
                        ,SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),5,2)
                        ,SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)
                        ),' 08:00:00'
                        ) 
        end
      OR
        (  --创建时间7天之内 状态为审核完成 并且 上一分区 创建时间7天之内 状态不为审核完成的数据
            REPLACE(SUBSTR(FROM_UNIXTIME(cast(submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
            AND a.process_status = '4'
            AND exists(SELECT 1
                        FROM udi.src_chain_scm_wf_off_shelf_df AS aa 
                        WHERE aa.dr='N'
                            AND a.id = aa.id
                            AND aa.process_status <> '4'
                            AND REPLACE(SUBSTR(FROM_UNIXTIME(cast(aa.submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
                            AND aa.ds = REPLACE(REPLACE(SUBSTR(case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
                                end,1,13),' ',''),'-','')
                            )
        )
      OR
        (  --创建时间7天之内 将延迟处理的涵盖进来
            REPLACE(SUBSTR(FROM_UNIXTIME(cast(submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
            AND a.process_status = '4'
            AND exists(SELECT 1
                        FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                        WHERE aa.ds = '${bizdate}'
                            AND b.store_name = aa.on_5
                            AND FROM_UNIXTIME(cast(a.off_shelf_time/1000 as BIGINT )) = aa.on_2
                            AND a.dish_code = aa.on_7
                            AND aa.type = '0'
                            AND aa.on_23 = '延迟处理'
                            )
        )
    )
    and a.dr='N'
    and a. ds='${bizdatehh}'
    and process_status<>-1
    AND (NOT EXISTS(
                SELECT 1
                    FROM alg_prd.dwd_dish_basck_classify_df AS b
                    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                    AND category_id IN ('47','34','41','44','43','45','42')
                    -- AND a.store_code = b.store_code
                    AND a.dish_code = b.dish_code
                )
            OR a.dish_code IN (SELECT split_part(txzt_text,',',2,2) AS dish_code 
                                    FROM (
                                        (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                                        FROM alg_prd.src_forecast_special_dish_type_df 
                                        WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
                                    )
                            )
        )
)
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
,bm AS (
SELECT   a.pos_store_id
        ,b.code
        ,a.store_code
        ,a.store_name
FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
  --AND a.store_code = '116210'
)
,config_status AS (
    SELECT material_code AS sap_code,1 AS task_config_status
              FROM alg_prd.src_scm_material_configuration_item_df
             WHERE ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
               AND config_type='BRAND' 
               AND config_value="111"
               AND dr="N"
             GROUP BY material_code
)
,ma_type AS (
    SELECT material_code
            ,MAX(parent_category_name) AS parent_category_name
            ,MAX(category_name) AS category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
        GROUP BY material_code 
)
,store AS 
    (SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code AS customer_code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
--,zs_type AS (
--     SELECT
--         st.store_code, 
--         a.material_code,
--         MAX(a.direct_delivery_open_status) AS direct_delivery_open_status
--     FROM
--         alg_prd.src_jxc_scm_open_goods_shop_material_df a
--     JOIN cmdm.dim_pub_store_basic st
--       ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--      AND a.shop_id = st.pos_store_id
--     WHERE
--         a.deleted = 0 
--         AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
--    GROUP BY st.store_code,a.material_code
--)
,zs_type AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')  
        AND storage_type = 'RCKH' and business_type='ZS'
    GROUP BY 
        customer_code,sap_code
    )
,bom_mt AS (
    SELECT
                a.material_code,MAX(b.group_name) AS group_name
            FROM alg_prd.src_jxc_scm_material_group_relation_df AS a
            JOIN alg_prd.src_jxc_scm_material_group_df AS b
              ON a.material_group_id = b.id
             AND b.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_df')
            WHERE a.ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
            AND a.dr = 'N'
            GROUP BY a.material_code
)
,xj_out AS (
    SELECT '菜品下架' AS 下架类型,
        tb2.下架时间,
        tb2.流程状态 ,
        bm.store_code,
        tb2.store_name,
        tb2.dish_code,
        tb2.dish_name,
        '' AS 分类,
        tb2.material_code,
        tb2.material_name,
        tb2.if_open,
        tb2.if_replace_open
      ,CASE --WHEN NOT EXISTS(
            --     SELECT 1
            --     FROM (
            --         SELECT store.store_code,ll.product_id
            --            FROM alg_prd.dwd_algo_material_price_df AS ll
            --            JOIN store 
            --              ON ll.customer_id = store.customer_code
            --            WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
            --        ) AS ll
            --     WHERE ll.store_code = tb2.store_code
            --       AND SUBSTR(ll.product_id,1,7) = tb2.material_code
            --    ) 
            --    THEN '否'
       WHEN cu.sap_code IS NOT NULL THEN '是'
       ELSE '否'
       END AS is_open_material --蜀海是否可开货
      ,IF(cs.task_config_status = 1,'是','否') AS task_config_status --是否可加入智能物料
      ,ma_type.parent_category_name --一级物料分类
      ,ma_type.category_name        --二级物料分类
      ,IF(zs_type.sap_code IS NOT NULL,'是','否') AS direct_delivery_open_status --直送是否可开货
      ,bom_mt.group_name AS bom_list
      ,tb2.re_name
FROM mdxj AS tb2
LEFT JOIN bm
  ON bm.pos_store_id = tb2.shop_id
LEFT JOIN customer_product AS cu --限制为只取可开货物料
  ON cu.customer_code = bm.code
 AND cu.sap_code = tb2.material_code
LEFT JOIN zs_type --是否可直购开货
  ON zs_type.customer_code = bm.code
 AND zs_type.sap_code = tb2.material_code 
LEFT JOIN config_status AS cs
  ON cs.sap_code = tb2.material_code 
LEFT JOIN ma_type
  ON ma_type.material_code = tb2.material_code
LEFT JOIN bom_mt
  ON bom_mt.material_code = tb2.material_code 
)
,dish_dou AS (
    SELECT xj_out.store_code, 
       xj_out.dish_code,  
       xj_out.material_code
       ,xj_out.re_name
       ,WM_CONCAT(',',b.dish_code||':'||b.dish_name) AS dish_list
FROM xj_out
JOIN (SELECT a.store_code,a.dish_code,MAX(dh.dish_name) AS dish_name,a.material_code
     FROM alg_prd.ads_forecast_dish_material_all_df AS a
     LEFT JOIN cmdm.dim_itm_dish AS dh
       ON dh.ds = MAX_PT('cmdm.dim_itm_dish')
      AND a.store_code = dh.store_code
      AND a.dish_code = dh.dish_code
      AND dh.is_sale = 'Y'
      AND dh.is_delete = 'N'
     WHERE a.ds = MAX_PT('alg_prd.ads_forecast_dish_material_all_df')
     AND NOT EXISTS(
                SELECT 1
                FROM xj_out
                WHERE a.store_code = xj_out.store_code
                AND a.dish_code = xj_out.dish_code
                AND a.material_code = xj_out.material_code
            )
     GROUP BY a.store_code,a.dish_code,a.material_code
     ) AS b
  ON xj_out.store_code = b.store_code
 AND xj_out.material_code = b.material_code
GROUP BY xj_out.store_code, 
       xj_out.dish_code,  
       xj_out.material_code
       ,xj_out.re_name
)
,recent_open as
(
    SELECT 
        material_code,store_code,
        MAX(TO_CHAR(create_time,'yyyymmdd')) recent_open_day
    from (
        SELECT 
            a.sap_product_code as material_code, 
            a.customer_code,
            a.create_time,
            b.pos_store_id,
            b.store_code
        FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                    AND hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                            ) 
                GROUP BY 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
            ) a
        left join (
            SELECT   a.pos_store_id
                    ,a.store_code
                    ,NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
                    ,a.store_name
                    ,b.code
            FROM    cmdm.dim_pub_store_basic a
            LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
                ON s.lose_date IS NULL
                AND a.store_code = s.store_old_code
            LEFT JOIN   (
                        SELECT  code
                                ,sap_code
                        FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                        WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                        AND     hh = (
                                    SELECT  MAX(CAST(hh AS INT))
                                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                                ) 
                        ) b
            ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
        ) b
        on a.customer_code = b.code
    )t 
    WHERE store_code IS NOT NULL 
    GROUP BY material_code,store_code
)
INSERT OVERWRITE TABLE alg_prd.ads_open_dish_off_di PARTITION (ds = '${bizdatehh}_old')
    SELECT xj_out.下架类型,
        xj_out.下架时间,
        xj_out.流程状态 ,
        xj_out.store_code,
        xj_out.store_name,
        xj_out.dish_code,
        xj_out.dish_name,
        xj_out.分类,
        xj_out.material_code,
        xj_out.material_name,
        xj_out.if_open,
        xj_out.if_replace_open
        ,xj_out.is_open_material --蜀海是否可开货
        ,xj_out.task_config_status --是否可加入智能物料
        ,xj_out.parent_category_name --一级物料分类
        ,xj_out.category_name        --二级物料分类
        ,xj_out.direct_delivery_open_status --直送是否可开货
        ,xj_out.bom_list
        ,dish_dou.dish_list
        ,recent_open.recent_open_day
        ,area
        ,dish_dou.re_name
        ,''
        ,''
        ,''
        ,''
FROM xj_out
LEFT JOIN dish_dou
       ON xj_out.store_code = dish_dou.store_code
      AND xj_out.material_code = dish_dou.material_code
      AND xj_out.dish_code = dish_dou.dish_code
LEFT JOIN recent_open
  ON recent_open.material_code=xj_out.material_code and recent_open.store_code=xj_out.store_code
LEFT JOIN 
(select area, shop_name
  from
    udi.ods_chain_scm_white_shop_list_receive_df
  where ds=MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
) b ON xj_out.store_name=b.shop_name
; 


-------上架
WITH 
md AS (SELECT a.pos_store_id store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
                ,re_name
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,c.re_name
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                    SELECT 
                        pos_store_id as store_code,bom_relate_id,dish_code
                        FROM argo_2.dwd_bom_relate_view_df
                        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                LEFT JOIN 
                    (SELECT 
                        bom_relate_id,relate_id,WM_CONCAT(DISTINCT ',',material_name) AS re_name
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_ipms_pro_bom_material_df
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_ipms_pro_bom_material_df') 
                      AND dr ='N'
                    GROUP BY bom_relate_id,relate_id
                    ) c
                ON  a.bom_relate_id = c.bom_relate_id
                AND b.materia_relate_id = c.relate_id
                -- AND b.rn = 1
                --WHERE a.rn = 1
                )
    WHERE rn1 = 1)

-----开货配置店物料
,tb AS (SELECT  x.pos_store_id,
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
    ------------------正式计算-------------------------------
,mdsj AS (
    select  
        上架类型, 
        id,
        审核状态,
        stand_store_id, 
        d.store_name,
        class1_name,
        class2_name,
        class3_name,
        a.dish_code,
        dish_name,
        material_code,
        material_name,
        if_open,
        if_replace_open,
        submit_name, 
        submit_position, 
        submit_dept,  
        提交时间,
        上架时间,
        c.re_name
from 
(
    select
        '门店上架' 上架类型, 
        a.id,
        case  approval_status  
        when  0 then '未提交'
        when 1 then '待审核'
        when  2 then '审核中'  
        when 6 then '审核通过'
        when 3 then '审核不通过'
        end    审核状态,
        stand_store_id, --门店编码
        store_name,class1_name,class2_name,class3_name,dish_name,dish_code
        ,a.submit_name, a.submit_position, submit_dept,reporting_time  提交时间,
        cast(a.shelf_time as string) 上架时间
    from udi.src_chain_scm_wf_dish_shelf_shop_df_reminder  a 
    left join (select distinct foreign_key, store_name,stand_store_id  
    from  udi.src_chain_scm_wf_price_shelf_shop_df_reminder
    where dr='0' and ds='${bizdatehh}') b 
    on a.id=b.foreign_key
    where 
    (
        reporting_time>
    case 
        when SUBSTR('${bizdatehh}',9,2)='08' 
        then 
            concat(
                CONCAT_WS('-',
            SUBSTR('${bizdatehh_1}',1,4),
            SUBSTR(REPLACE(SUBSTR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),
            1,10),'-',''),5,2),
            SUBSTR(REPLACE(SUBSTR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),
            1,10),'-',''),7,2)),
            ' 08:00:00') 
    end

      OR
        (  --创建时间7天之内 将延迟处理的涵盖进来
        reporting_time>
        case 
            when SUBSTR('${bizdatehh}',9,2)='08' 
            then
                concat(
                    CONCAT_WS('-',
                SUBSTR('${bizdatehh_1}',1,4),
                SUBSTR(REPLACE(SUBSTR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),
                1,10),'-',''),5,2),
                SUBSTR(REPLACE(SUBSTR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),
                1,10),'-',''),7,2)),
                ' 08:00:00')
        end
            AND exists(SELECT 1
                        FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                        WHERE aa.ds = '${bizdate}'
                            AND b.store_name = aa.on_5
                            AND a.shelf_time = aa.on_2
                            AND a.dish_code = aa.on_7
                            AND aa.type = '1'
                            AND aa.on_23 = '延迟处理'
                            )
        )
    )
    
    and a.dr='0' and ds='${bizdatehh}'
    and  approval_status<>3
    union all
    select 
    '赠品上架' 上架类型, 
    a.id,
    case status
    when  0 then '未提交'
    when 1 then '待审核'
    when  2 then '审核中'  
    when 4 then '审核通过'
    when 3 then '审核不通过'
    end    审核状态,

    shop_code, --门店编码
    shop_name,level_one_name,level_two_name,level_three_name,dish_name,dish_code 
    ,a.create_user_name, a.job_name ,depart_name
    -- ,a.shelf_time shangjia_time
    ,submit_time  提交时间 ,'-' 上架时间
    from udi.src_chain_scm_wf_largess_df  a 

    left join (select distinct shelve_id, shop_name,shop_code 
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
    on a.shelve_key=b.shelve_id

    where 
    (
    submit_time>
    case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
    end
    
      OR
        (  --创建时间7天之内 将延迟处理的涵盖进来
        submit_time>
        case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
        end
            AND exists(SELECT 1
                        FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                        WHERE aa.ds = '${bizdate}'
                            AND b.shop_name = aa.on_5
                            AND a.dish_code = aa.on_7
                            AND aa.type = '1'
                            AND aa.on_23 = '延迟处理'
                            )
        )
    )
    and a.dr='0' and ds='${bizdatehh}'
    and  a.status <>3

    union ALL 

    select 
    '新品上架' 上架类型, 
    a.id,
    case status
    when  0 then '未提交'
    when 1 then '待审核'
    when  2 then '审核中'  
    when 6 then '审核通过'
    when 3 then '审核不通过'
    when 7 then '归档'
    end    审核状态,

    shop_code,shop_name,'-' class1_name,'-' class2_name,'-' class3_name,
    dish_name,dish_code,a.create_user_name, a.job_name ,depart_name
    -- ,a.shelf_time shangjia_time
    ,submit_time  tijiao_time ,'-' 上架时间
    from udi.src_chain_scm_wf_dish_report_df_remainder  a 

    left join (select distinct shelve_id, shop_name,shop_code 
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
    on a.shelve_id=b.shelve_id

    where 
    (
    submit_time>
    case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
    end
    
      OR
        (  --创建时间7天之内 将延迟处理的涵盖进来
        submit_time>
        case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
    
        end
            AND exists(SELECT 1
                        FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                        WHERE aa.ds = '${bizdate}'
                            AND b.shop_name = aa.on_5
                            --AND a.shelf_time = aa.on_2
                            AND a.dish_code = aa.on_7
                            AND aa.type = '1'
                            AND aa.on_23 = '延迟处理'
                            )
        )
    )
    and a.dr='0' and ds='${bizdatehh}'
    and a.status <>3

    UNION  ALL 

    select 
    '新品推广' 上架类型, 
    a.id,
    case approval_status
    when  0 then '未发起'
    when 1 then '未提交'
    when  2 then '待审核'  
    when 4 then '审核通过'
    when 3 then '审核中'
    when 5 then '审核不通过'
    end    审核状态,

    shop_code,shop_name,class1_name,class2_name,class3_name,dish_name,dish_code 
    ,a.submit_name, a.submit_position  ,submit_dept
    -- ,a.shelf_time shangjia_time
    ,reporting_time  提交时间 ,'-' 上架时间

    from udi.src_chain_scm_wf_dish_extension_df  a 

    left join (select distinct shelve_id, shop_name,shop_code  
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
    on a.shelve_id=b.shelve_id

    where 
    (
    reporting_time>
    case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
    end
    
      OR
        (  --创建时间7天之内 将延迟处理的涵盖进来
        reporting_time>
        case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh_1}',1,4),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-7,'dd'),'yyyymmdd'),7,2)),' 08:00:00') 
        end
            AND exists(SELECT 1
                        FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                        WHERE aa.ds = '${bizdate}'
                            AND b.shop_name = aa.on_5
                            --AND a.shelf_time = aa.on_2
                            AND a.dish_code = aa.on_7
                            AND aa.type = '1'
                            AND aa.on_23 = '延迟处理'
                            )
        )
    )
    and a.is_delete='0' and ds='${bizdatehh}'
    and a.approval_status <>5
)a   
left join (
    select tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
          ,IF(tb.material_code IS NOT NULL,'是','否') AS if_open
          ,IF(b.material_code IS NOT NULL,'是','否') AS if_replace_open
          ,tb_fgd.re_name
      from tb_fgd    
    LEFT JOIN tb 
      ON tb_fgd.store_code = tb.pos_store_id
     AND tb_fgd.material_code = tb.material_code
    LEFT JOIN 
        (SELECT
            material_code,MAX(material_group_id) AS material_replace_code
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        GROUP BY material_code
        ) b  
    ON  tb_fgd.material_code = b.material_code
    GROUP BY tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
          ,IF(tb.material_code IS NOT NULL,'是','否')
          ,IF(b.material_code IS NOT NULL,'是','否')
          ,tb_fgd.re_name
) c  
on a.stand_store_id=c.store_code
and a.dish_code=c.dish_code
inner join (
                        SELECT 
                            distinct b.store_name,b.shop_id,b.store_code
                        FROM    
                            (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer 
                            WHERE SUBSTR(hs,1,8) >=  '20240201' AND check_status = '2'
                            AND type IN ('experiment02','experiment01','cutorder') AND status IN ('0','3')
                            ) a 
                        LEFT JOIN 
                            (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
                            WHERE SUBSTR(ds,1,8) >=  '20240201') b  
                        ON  a.data_id = b.data_id
                        where b.store_name  is not null
                        
  AND b.shop_id IN (SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     config_id = 10062
                AND     dr = 'N')
                            )d 
                on a.store_name=d.store_name
WHERE (NOT EXISTS(
               SELECT 1
                FROM alg_prd.dwd_dish_basck_classify_df AS b
                WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                AND category_id IN ('47','34','41','44','43','45','42')
                -- AND a.store_code = b.store_code
                AND a.dish_code = b.dish_code
            )
        OR a.dish_code IN ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
                            FROM (
                                (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                                FROM alg_prd.src_forecast_special_dish_type_df 
                                WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
                            )
        )
    )
)
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
,bm AS (
SELECT   a.pos_store_id
        ,b.code
        ,a.store_code
        ,a.store_name
FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,config_status AS (
    SELECT material_code AS sap_code,1 AS task_config_status
              FROM alg_prd.src_scm_material_configuration_item_df
             WHERE ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
               AND config_type='BRAND' 
               AND config_value="111"
               AND dr="N"
             GROUP BY material_code
)
,ma_type AS (
    SELECT material_code
            ,MAX(parent_category_name) AS parent_category_name
            ,MAX(category_name) AS category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
        GROUP BY material_code 
)
,store AS 
    (SELECT 
        a.store_code,
        a.store_name,
        a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id,
        b.code AS customer_code,
        a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
--,zs_type AS (
--     SELECT
--         st.store_code, 
--         a.material_code,
--         MAX(a.direct_delivery_open_status) AS direct_delivery_open_status
--     FROM
--         alg_prd.src_jxc_scm_open_goods_shop_material_df a
--     JOIN cmdm.dim_pub_store_basic st
--       ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--      AND a.shop_id = st.pos_store_id
--     WHERE
--         a.deleted = 0 
--         AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
--    GROUP BY st.store_code,a.material_code
--)
,zs_type AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')  
        AND storage_type = 'RCKH' and business_type='ZS'
    GROUP BY 
        customer_code,sap_code
    )
,bom_mt AS (
    SELECT
                a.material_code,MAX(b.group_name) AS group_name
            FROM alg_prd.src_jxc_scm_material_group_relation_df AS a
            JOIN alg_prd.src_jxc_scm_material_group_df AS b
              ON a.material_group_id = b.id
             AND b.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_df')
            WHERE a.ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
            AND a.dr = 'N'
            GROUP BY a.material_code
)
,recent_open as
(
    SELECT 
        material_code,store_code,
        MAX(TO_CHAR(create_time,'yyyymmdd')) recent_open_day
    from (
        SELECT 
            a.sap_product_code as material_code, 
            a.customer_code,
            a.create_time,
            b.pos_store_id,
            b.store_code
        FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                    AND hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                            ) 
                GROUP BY 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
            ) a
        left join (
            SELECT   a.pos_store_id
                    ,a.store_code
                    ,NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
                    ,a.store_name
                    ,b.code
            FROM    cmdm.dim_pub_store_basic a
            LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
                ON s.lose_date IS NULL
                AND a.store_code = s.store_old_code
            LEFT JOIN   (
                        SELECT  code
                                ,sap_code
                        FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                        WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                        AND     hh = (
                                    SELECT  MAX(CAST(hh AS INT))
                                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                                ) 
                        ) b
            ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
        ) b
        on a.customer_code = b.code
    )t 
    WHERE store_code IS NOT NULL 
    GROUP BY material_code,store_code
)
INSERT INTO alg_prd.ads_open_dish_off_di PARTITION (ds = '${bizdatehh}_old')
SELECT tb2.上架类型,
       tb2.上架时间, 
       tb2.审核状态,
       store.store_code, 
       tb2.store_name,
       tb2.dish_code,
       tb2.dish_name,
       tb2.class3_name,
       tb2.material_code,
       tb2.material_name,
       tb2.if_open,
       tb2.if_replace_open 
      ,CASE --WHEN NOT EXISTS(
            --     SELECT 1
            --     FROM (
            --         SELECT store.store_code,ll.product_id
            --            FROM alg_prd.dwd_algo_material_price_df AS ll
            --            JOIN store 
            --              ON ll.customer_id = store.customer_code
            --            WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
            --        ) AS ll
            --     WHERE ll.store_code = store.store_code
            --       AND SUBSTR(ll.product_id,1,7) = tb2.material_code
            --    ) 
            --    THEN '否'
       WHEN cu.sap_code IS NOT NULL THEN '是'
       ELSE '否'
       END AS is_open_material --蜀海是否可开货
      ,IF(cs.task_config_status = 1,'是','否') AS task_config_status --是否可加入智能物料
      ,ma_type.parent_category_name --一级物料分类
      ,ma_type.category_name        --二级物料分类
      ,IF(zs_type.sap_code IS NOT NULL,'是','否') AS direct_delivery_open_status --直送是否可开货
      ,bom_mt.group_name AS bom_list
      , '' AS dish_list
      ,recent_open.recent_open_day
      ,area
      ,tb2.re_name
      ,''
      ,''
      ,''
      ,''
FROM mdsj AS tb2
JOIN store
  ON tb2.store_name = store.store_name
LEFT JOIN bm
  ON bm.store_name = tb2.store_name
LEFT JOIN customer_product AS cu --限制为只取可开货物料
  ON cu.customer_code = bm.code
 AND cu.sap_code = tb2.material_code
LEFT JOIN config_status AS cs
  ON cs.sap_code = tb2.material_code 
LEFT JOIN ma_type
  ON ma_type.material_code = tb2.material_code 
LEFT JOIN zs_type --是否可直购开货
  ON zs_type.customer_code = bm.code
 AND zs_type.sap_code = tb2.material_code 
LEFT JOIN bom_mt
  ON bom_mt.material_code = tb2.material_code 
LEFT JOIN recent_open
  ON recent_open.material_code=tb2.material_code and recent_open.store_code=store.store_code
LEFT JOIN 
(select area, shop_name
  from
    udi.ods_chain_scm_white_shop_list_receive_df
  where ds=MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
) b ON tb2.store_name=b.shop_name
;

--2,菜品上架流程需要校验有没有时间更新的下架流程，如有，则上架流程数据剔除，仅保留下架流程数据
--3,菜品下架流程需要校验有没有时间更新的上架流程，如有，则下架流程数据提出，仅保留上架流程数据
WITH sxj_dish AS (
SELECT dish_updown_type,
  updown_time,
  process_type,
  store_code,
  store_name,
  dish_code,
  dish_name,
  dish_type,
  material_code,
  material_name,
  if_open,
  if_replace_open,
  is_open_material,
  task_config_status,
  parent_category_name,
  category_name,
  direct_delivery_open_status,
  bom_list,
  dish_list,
  recent_open_day,
  area,
  re_name
FROM alg_prd.ads_open_dish_off_di
WHERE ds = '${bizdatehh}_old'
  AND process_type <> '审核通过'
UNION
SELECT dish_updown_type,
  updown_time,
  process_type,
  store_code,
  store_name,
  dish_code,
  dish_name,
  dish_type,
  material_code,
  material_name,
  if_open,
  if_replace_open,
  is_open_material,
  task_config_status,
  parent_category_name,
  category_name,
  direct_delivery_open_status,
  bom_list,
  dish_list,
  recent_open_day,
  area,
  re_name
FROM (
    SELECT *,RANK() OVER (PARTITION BY store_code,dish_code ORDER BY updown_time DESC ) AS rn
FROM alg_prd.ads_open_dish_off_di
WHERE ds = '${bizdatehh}_old'
  AND process_type = '审核通过'
)
WHERE rn = 1
)
,bmd AS (
    SELECT split_part(txzt_text,',',1) AS store_code
    ,split_part(txzt_text,',',2) AS shop_name
    ,split_part(txzt_text,',',3) AS parent_category_name
    ,split_part(txzt_text,',',4) AS material_code
    -- ,b.store_code
FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_feishu_not_open_mat_di 
             WHERE ds = MAX_PT('alg_prd.src_feishu_not_open_mat_di')) AS a  
)
,dish_bs AS (
    SELECT split_part(txzt_text,',',1) AS shop_id
    ,split_part(txzt_text,',',2) AS shop_name
    ,split_part(txzt_text,',',3) AS dish_code
    ,b.store_code
FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_feishu_dish_must_di 
             WHERE ds = MAX_PT('alg_prd.src_feishu_dish_must_di')) AS a 
LEFT JOIN cmdm.dim_pub_store_basic AS b 
       ON b.ds = MAX_PT('cmdm.dim_pub_store_basic')
      AND split_part(txzt_text,',',1) = b.pos_store_id
)
INSERT OVERWRITE TABLE alg_prd.ads_open_dish_off_di PARTITION (ds = '${bizdatehh}')
SELECT a.dish_updown_type,
  a.updown_time,
  a.process_type,
  a.store_code,
  a.store_name,
  a.dish_code,
  a.dish_name,
  a.dish_type,
  a.material_code,
  a.material_name,
  a.if_open,
  a.if_replace_open,
  a.is_open_material,
  a.task_config_status,
  a.parent_category_name,
  a.category_name,
  a.direct_delivery_open_status,
  a.bom_list,
  a.dish_list,
  a.recent_open_day,
  a.area,
  a.re_name,
  CASE 
    WHEN a.dish_updown_type IN ('新品上架','赠品上架') AND a.dish_code IS NULL THEN '请关注'
    WHEN a.dish_updown_type IN ('门店上架')  
    AND EXISTS(
            SELECT 1
            FROM bmd
            WHERE a.store_code = bmd.store_code
              AND a.parent_category_name = bmd.parent_category_name
              AND a.material_code = bmd.material_code
              AND a.parent_category_name = '果蔬'
        ) THEN '不开蔬菜门店(物料维度)'
  WHEN a.dish_updown_type IN ('门店上架')  
    AND EXISTS(
            SELECT 1
            FROM bmd
            WHERE a.store_code = bmd.store_code
              AND a.parent_category_name = bmd.parent_category_name
              --AND bmd.material_code IS NULL
              AND a.parent_category_name = '果蔬'
        ) THEN '不开蔬菜门店(分类维度)'
  WHEN a.dish_updown_type IN ('门店上架')  
    AND EXISTS(
            SELECT 1
            FROM bmd
            WHERE a.store_code = bmd.store_code
              AND a.parent_category_name = bmd.parent_category_name
              AND a.material_code = bmd.material_code
              AND a.parent_category_name IN ('常温','冷冻','保鲜','粮油干货')
        ) THEN '不开常温、粮油干货、冷冻、保鲜门店(物料维度)'
  WHEN a.dish_updown_type IN ('门店上架')  
    AND EXISTS(
            SELECT 1
            FROM bmd
            WHERE a.store_code = bmd.store_code
              AND a.parent_category_name = bmd.parent_category_name
              --AND bmd.material_code IS NULL
              AND a.parent_category_name IN ('常温','冷冻','保鲜','粮油干货')
        ) THEN '不开常温、粮油干货、冷冻、保鲜门店(分类维度)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum = 0 THEN '物料集疑似非智能'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' THEN '需要配置'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND NVL(is_open_material,'否') = '否' THEN '已配置（不可开）'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND a.if_open = '是' AND is_open_material = '是' THEN '已配置'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND NVL(is_open_material,'否') = '否' THEN '建议配置(不可开)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND NVL(is_open_material,'否') = '否' THEN '疑似非智能物料'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' THEN '需关注分类'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' THEN '需关注分类'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NOT NULL THEN '需要配置'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NULL THEN '建议配置(可开)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '是' AND c.material_code IS NOT NULL THEN '已配置'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND NVL(is_open_material,'否') = '否' THEN '已配置（不可开）'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NULL THEN '建议配置(可开)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '是' AND c.material_code IS NULL THEN '已配置'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '否' AND c.material_code IS NOT NULL THEN '最近物料不可开'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '否' AND c.material_code IS NOT NULL THEN '最近物料不可开(已配)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '否' AND c.material_code IS NULL THEN '建议配置(不可开)'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' THEN '疑似非智能物料'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' THEN '需关注分类'
    WHEN a.dish_updown_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 0 THEN '延迟处理'
    
  END AS mat_status,
  '' AS dish_list_u,  --替换物料
IF(
    EXISTS (
            SELECT 1 
            FROM alg_prd.src_jxc_scm_open_goods_shop_material_df y
            JOIN cmdm.dim_pub_store_basic AS st
              ON y.shop_id = st.pos_store_id
             AND st.ds = MAX_PT('cmdm.dim_pub_store_basic') 
            WHERE st.store_code = a.store_code 
              AND a.material_code = y.material_code 
              AND y.black_list_status = 1 
              AND y.deleted = 0 
              AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            ),'是','否'
) AS is_blacklist,
IF(
    EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            ),'是','否'
) AS is_clutter --小料台
FROM sxj_dish AS a
LEFT JOIN 
(SELECT store_code,
        dish_code,
        re_name,
        SUM(IF(task_config_status = '是',1,0)) AS task_sum,
        SUM(IF(is_open_material = '是',1,0)) AS open_sum
 FROM sxj_dish
 WHERE dish_updown_type LIKE '%上架%'
 GROUP BY store_code,
        dish_code,
        re_name
 ) AS b
    ON a.store_code = b.store_code
   AND a.dish_code = b.dish_code
   AND a.re_name = b.re_name
LEFT JOIN (
        SELECT store_code,
                dish_code,
                re_name,
                material_code,
                if_open
        FROM (
            SELECT store_code,
                dish_code,
                re_name,
                if_open,
                material_code,
                row_number() OVER (PARTITION BY store_code,dish_code,re_name ORDER BY NVL(recent_open_day,'00000000') DESC) rn
        FROM sxj_dish
        WHERE dish_updown_type LIKE '%上架%'
        )
        WHERE rn = 1
) AS c
    ON a.store_code = c.store_code
   AND a.dish_code = c.dish_code
   AND a.re_name = c.re_name
   AND a.material_code = c.material_code
WHERE a.dish_updown_type LIKE '%上架%'
  AND NOT EXISTS( --剔除掉先上架后下架的菜品
        SELECT 1
        FROM sxj_dish AS nt
        WHERE nt.dish_updown_type LIKE '%下架%'
        AND nt.process_type = '审核通过'
        AND a.store_code = nt.store_code
        AND a.dish_code = nt.dish_code
        AND nt.updown_time > a.updown_time
  )
UNION ALL
SELECT a.dish_updown_type,
       a.updown_time,
       a.process_type,
       a.store_code,
       a.store_name,
       a.dish_code,
       a.dish_name,
       a.dish_type,
       a.material_code,
       a.material_name,
       a.if_open,
       a.if_replace_open,
       a.is_open_material,
       a.task_config_status,
       a.parent_category_name,
       a.category_name,
       a.direct_delivery_open_status,
       a.bom_list,
       NVL(a.dish_list,'') || ' 关联上架菜品:' || NVL(dish_list_u,'空') AS dish_list,
       a.recent_open_day,
       a.area,
       a.re_name,
  CASE 
    WHEN NVL(a.if_open,'否') = '否' THEN '不关注'
    WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水') THEN '需关注分类'    
    WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NOT NULL 
        AND EXISTS(
            SELECT 1
            FROM alg_prd.src_aidish_pro_dish_bom_df AS z
            WHERE z.ds = MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
              AND z.main_dish_flag = 1
              AND z.change_status = 1
              AND z.area_type = '1'
              AND z.channel_code = 'POS'
              AND a.dish_code = z.dish_code
        )
        THEN '需要配置(主菜品)'     
    WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NOT NULL 
        AND NOT EXISTS(
            SELECT 1
            FROM alg_prd.src_aidish_pro_dish_bom_df AS z
            WHERE z.ds = MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
              AND z.main_dish_flag = 1
              AND z.change_status = 1
              AND z.area_type = '1'
              AND z.channel_code = 'POS'
              AND a.dish_code = z.dish_code
        )
        THEN '不需要配置'    
    WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NULL THEN '需要配置'
    WHEN a.process_type IN ('待审核','审核中')
        AND EXISTS(
            SELECT 1
            FROM dish_bs
            WHERE dish_bs.dish_code = a.dish_code
              AND dish_bs.store_code = a.store_code
        )
     THEN '必上菜品校验'
  END AS mat_status,
  CASE WHEN a.parent_category_name IN ('火锅底料') AND a.if_open = '否' THEN b.dish_list_u END AS dish_list_u,  --替换物料
  '-' AS is_blacklist,
  '-' AS is_clutter --小料台
FROM sxj_dish AS a
LEFT JOIN 
(SELECT store_code,
          material_code,
          WM_CONCAT(DISTINCT ',' ,dish_code || ':' || dish_name) AS dish_list_u
 FROM sxj_dish
 WHERE dish_updown_type LIKE '%上架%'
 --AND process_type = '审核通过'
 GROUP BY store_code,
          material_code
 ) AS b
    ON a.store_code = b.store_code
   AND a.material_code = b.material_code
WHERE a.dish_updown_type LIKE '%下架%'
  AND NOT EXISTS( --剔除掉先下架后上架的菜品
        SELECT 1
        FROM sxj_dish AS nt
        WHERE nt.dish_updown_type LIKE '%上架%'
        AND nt.process_type = '审核通过'
        AND a.store_code = nt.store_code
        AND a.dish_code = nt.dish_code
        AND nt.updown_time > a.updown_time
  )
;
