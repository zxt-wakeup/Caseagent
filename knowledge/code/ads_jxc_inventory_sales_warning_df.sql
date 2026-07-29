--@exclude_input=argo_2.dwd_algo_material_recommend_check_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--odps sql 
--********************************************************************--
--创建时间:2025-12-05 15:03:36
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--@exclude_input=udi.src_aidish_pro_bom_stock_consume_df
--@exclude_input=alg_prd.src_seal_stock_scm_inventory_12_df
--@exclude_input=alg_prd_dev.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=alg_prd.src_feishu_extract_material_recommend_check_df
--@exclude_input=alg_prd.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=alg_prd.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_all_di
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=alg_prd.ods_feishu_material_recommend_check_di
--@exclude_input=argo_2.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2023-11-06 14:35:46
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（开货销量预警）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--开货日期,区域名称,品类,桌数预测准确率,预测桌数,昨日桌数,菜品预测准确率,
--预测销量,昨日销量,估清率,估清数量,连续高估数量（≥2天，店）,连续低估数量（≥2天，店）
--,运营采纳率（运营-系统）,门店采纳率（门店-系统）,门店修改率（门店-运营）


WITH st AS (
    SELECT a.pos_store_id
            ,a.store_code
          ,a.store_name
          ,dc.area
          ,yc.forecast_qty
          ,yc.dr_real_qty 
    FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
    LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS dc
           ON dc.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
          AND a.pos_store_id = dc.shop_id
    LEFT JOIN (SELECT store_code
                     ,SUM(forecast_qty) AS forecast_qty
                     ,SUM(real_qty) AS dr_real_qty
                FROM alg_prd.ads_forecast_table_evaluation_all_di AS dr
                WHERE ds = '${bizdate}'
                AND model='final'
                AND calc_date_t = 2
                GROUP BY store_code) AS yc
          ON (a.store_code = yc.store_code or a.store_old_code = yc.store_code)
    --LEFT JOIN (SELECT store_code
    --                 ,SUM(real_qty) AS real_qty
    --             FROM alg_prd.ads_forecast_table_evaluation_all_di 
    --             WHERE ds = '${bizdate_1}'
    --             AND model='final'
    --             AND calc_date_t = 2
    --             GROUP BY store_code) AS zr
    --       ON a.store_code = zr.store_code
    WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,st_mat AS ( --开货频率配置表
        SELECT st.store_code
              ,a.material_code
              ,st.pos_store_id AS shop_id
        FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df AS a
        JOIN (SELECT a.store_code
                                ,a.pos_store_id 
                            FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
                            WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) AS st
                    ON a.pos_store_id = st.pos_store_id
        WHERE ds = MAX_PT('alg_prd.ads_jxc_scm_open_new_cycle_configuration_df')
        AND NOT EXISTS (
                        SELECT
                            1 
                        FROM
                            alg_prd.src_jxc_scm_open_goods_shop_material_df y
                        WHERE
                            st.pos_store_id = y.shop_id 
                            AND a.material_code = y.material_code 
                            AND y.black_list_status = 1 
                            AND y.deleted = 0 
                            AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                            ) 
)
,ma_lat AS ( --物料预测销量 包括昨天和前天
        SELECT a.pos_store_id
                ,a.store_code
              ,a.material_code
              ,a.material_name
              ,b.parent_category_id
              ,biz_date
              ,b.parent_category_name
              ,forecast_qty AS material_qty
            FROM argo_2.ads_forecast_dish_sale_data_df AS a 
            LEFT JOIN (SELECT material_code
                             ,parent_category_id
                             ,MAX(parent_category_name) AS parent_category_name
                        FROM argo_2.dwd_jxc_material_grading_df
                        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
                        GROUP BY  material_code
                            ,parent_category_id) AS b
                   ON a.material_code = b.material_code
            WHERE ds = '${bizdate_2}'
            AND calc_date = '${bizdate_2}'
            AND biz_date = '${bizdate}'
            UNION 
            SELECT a.pos_store_id
                ,a.store_code
              ,a.material_code
              ,a.material_name
              ,b.parent_category_id
              ,biz_date
              ,b.parent_category_name
              ,forecast_qty AS material_qty
            FROM argo_2.ads_forecast_dish_sale_data_df AS a 
            LEFT JOIN (SELECT material_code
                             ,parent_category_id
                             ,MAX(parent_category_name) AS parent_category_name
                        FROM argo_2.dwd_jxc_material_grading_df
                        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
                        GROUP BY  material_code
                            ,parent_category_id) AS b
                   ON a.material_code = b.material_code
            WHERE ds = '${bizdate_3}'
            AND calc_date = '${bizdate_3}'
            AND biz_date = '${bizdate_1}'
    UNION 
    SELECT a.shop_id as pos_store_id
        ,a.store_code
          ,a.material_code
          ,a.material_name
          ,a.parent_category_id
          ,'${bizdate}' AS biz_date
          ,a.parent_category_name
          ,0 AS material_qty
    FROM argo_2.dwd_algo_material_recommend_check_df AS a
    WHERE ds = MAX_PT('argo_2.dwd_algo_material_recommend_check_df')
            )
,ma AS (
    SELECT ma_lat.pos_store_id--,ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
          ,MAX(ma_lat.material_name) AS material_name
          ,MAX(parent_category_name) AS parent_category_name
          ,SUM(material_qty) AS material_qty
    FROM ma_lat
    WHERE biz_date = '${bizdate}'    
    --AND EXISTS(SELECT 1
    --           FROM st_mat AS b
    --           WHERE ma_lat.store_code = b.store_code
    --             AND ma_lat.material_code = b.material_code
    --            )
    GROUP BY ma_lat.pos_store_id--.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
)

,tb_bom AS (  --BOM关系
        SELECT store_code,dish_code,a.material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
                ,parent_category_id
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS double) DESC) rn1
                FROM 
                    (
                        SELECT pos_store_id,store_code,dish_code,bom_relate_id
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
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND a.rn = 1
                -- AND b.rn = 1
                ) AS a
            LEFT JOIN (SELECT material_code
                             ,parent_category_id
                             ,MAX(parent_category_name) AS parent_category_name
                        FROM argo_2.dwd_jxc_material_grading_df
                        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
                        GROUP BY  material_code
                            ,parent_category_id) AS b
                   ON a.material_code = b.material_code
    WHERE rn1 = 1)
,dish AS ( --店品维度
    SELECT store_code            --门店编码
                        ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                        ,parent_category_id
                        ,material_code
                        ,SUM(forecast_qty) AS dish_for_qty
                        ,SUM(real_qty) AS dish_real_qty
                    FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di AS a
                    JOIN (SELECT dish_unicode,parent_category_id,material_code
                              FROM tb_bom
                              GROUP BY dish_unicode,parent_category_id,material_code
                              ) AS b
                           ON REPLACE(a.dish_unicode,'pg_','') = b.dish_unicode
                          AND b.parent_category_id IS NOT NULL
                    WHERE ds = '${bizdate}'
                    AND model = 'final'
                    AND calc_date_t = '2'
                    GROUP BY store_code,REPLACE(a.dish_unicode,'pg_',''),parent_category_id,material_code)
,dish_st AS ( --店维度
    SELECT store_code            --门店编码
                        ,parent_category_id
                        ,material_code
                        ,SUM(dish_for_qty) AS dish_for_qty
                        ,SUM(dish_real_qty) AS dish_real_qty
                    FROM dish
                    GROUP BY store_code,parent_category_id,material_code)
,mat AS ( --物料实际销量 包括昨天和前天的
    SELECT  shop_id,st.store_code,a.material_code,parent_category_id
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                AS busi_date
                --,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity1
                ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as reduce_sale_num_today 
                FROM udi.ods_chain_scm_material_change_record_df AS a
                    JOIN (SELECT material_code,parent_category_id
                              FROM tb_bom
                              GROUP BY material_code,parent_category_id) AS b
                           ON a.material_code = b.material_code
                          AND b.parent_category_id IS NOT NULL
                JOIN (SELECT a.store_code
                            ,a.pos_store_id 
                        FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
                        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) AS st
                  ON a.shop_id = st.pos_store_id
                LEFT JOIN 
                (SELECT 
                    material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
                FROM 
                    argo_2.dwd_jxc_scm_material_unit_base_df
                WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
                ) b 
                ON a.material_code = b.material AND a.material_unit_code = b.material_unit
                WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
                AND change_type = 'REDUCE_SALE'
                AND change_time 
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate_1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
                GROUP BY shop_id,st.store_code,a.material_code,parent_category_id
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                )
,mat_st AS ( --物料实际销量 昨天
    SELECT 
                mat.store_code,mat.parent_category_id,material_code
                ,SUM(reduce_sale_num_today) AS mat_qty
                FROM mat
                WHERE busi_date = '${bizdate}'
                  --AND EXISTS(SELECT 1
                  --      FROM st_mat AS b
                  --      WHERE mat.store_code = b.store_code
                  --          AND mat.material_code = b.material_code
                  --          ) 
                GROUP BY mat.store_code,mat.parent_category_id,material_code
                )
,low_top AS ( --判断高估低估
    SELECT ma_lat.pos_store_id
        ,ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today > 0.2,1,0)) top1
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today < -0.2,1,0)) low1
    FROM ma_lat
    JOIN mat
      ON ma_lat.pos_store_id = mat.shop_id
     AND ma_lat.biz_date = mat.busi_date
     AND ma_lat.material_code = mat.material_code
     --WHERE EXISTS(SELECT 1
     --                  FROM st_mat
     --                  WHERE ma_lat.store_code = st_mat.store_code
     --                    AND ma_lat.material_code = st_mat.material_code
     --                  )
    GROUP BY ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
)
,two_low_top AS ( --判断高估低估 连续两天
    SELECT store_code
         ,parent_category_id
         ,material_code
         ,SUM(top2) AS top2
         ,SUM(low2) AS low2
    FROM (SELECT store_code
                ,parent_category_id
                ,material_code
                ,IF(top1 = 2,1,0) top2
                ,IF(low1 = 2,1,0) low2
            FROM low_top)
    GROUP BY store_code
            ,parent_category_id
            ,material_code
)
--期初库存，每天上午12点
,inventory AS 
    (SELECT 
        a.pos_store_id,st.store_code,b.parent_category_id,a.material_code,surplus_available_stock AS qc_qty
    FROM 
        argo_2.dwd_stock_goods_inventory_snapshot_di AS a
    JOIN (SELECT material_code,parent_category_id
              FROM tb_bom
              GROUP BY material_code,parent_category_id) AS b
           ON a.material_code = b.material_code
          AND b.parent_category_id IS NOT NULL
    JOIN (SELECT a.store_code
                ,a.pos_store_id 
            FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
            WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) AS st
      ON a.pos_store_id = st.pos_store_id
    WHERE 
        ds = '${todayhh}'
      --AND EXISTS(SELECT 1
      --                  FROM st_mat AS b
      --                  WHERE st.store_code = b.store_code
      --                      AND a.material_code = b.material_code
      --                      )
    )
--物料出库数据 昨日12点至今日12点
,sale AS 
    (SELECT 
        shop_id,st.store_code,b.parent_category_id,a.material_code
        --,material_base_unit_code
        --,ABS(SUM(IF(change_type_name IN ('开货收货入库'),(change_amount * unit_molecule) / unit_denominator,0))) AS add_order_goods
        ,ABS(SUM(IF(change_type_name IN ('订单销售出库'),(change_amount * unit_molecule) / unit_denominator,0))) AS reduce_sale_out
        --,ABS(SUM(IF(change_type_name IN ('领用-员工餐','领用-锅底加汤','领用-物料消耗','领用-其他','领用-外卖成本领用'),(change_amount * unit_molecule) / unit_denominator,0))) AS collect_out
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN (SELECT material_code,parent_category_id
              FROM tb_bom
              GROUP BY material_code,parent_category_id) AS b
           ON a.material_code = b.material_code
          AND b.parent_category_id IS NOT NULL
    JOIN (SELECT a.store_code
                ,a.pos_store_id 
            FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
            WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) AS st
      ON a.shop_id = st.pos_store_id
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df
        WHERE ds = '${bizdate}'
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = '${bizdate}'
    AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
    GROUP BY shop_id,st.store_code,b.parent_category_id,a.material_code,material_base_unit_code
    )
,mat_gq AS (
    SELECT iv.pos_store_id
        ,iv.store_code
          ,iv.parent_category_id
          ,iv.material_code
          ,COUNT(1) ql_qty
          ,SUM(CASE WHEN iv.qc_qty - NVL(sale.reduce_sale_out,0) < 0 AND iv.qc_qty > 0 THEN 1 ELSE 0 END) AS gq_qty
          --,SUM(CASE WHEN iv.qc_qty - NVL(sale.reduce_sale_out,0) < 0 AND iv.qc_qty > 0 THEN 1 ELSE 0 END)/COUNT(1) AS gql
    FROM inventory AS iv
    JOIN sale
    ON iv.pos_store_id = sale.shop_id
    AND iv.material_code = sale.material_code
    GROUP BY iv.store_code
            ,iv.parent_category_id
            ,iv.material_code
)
---------------------------------采纳率-------------------------------
------------------------------------门店实际下单-----------------------------
,store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,city_name,manager_region_name,'${bizdate_2}' AS ds,'X' AS link_flag
    FROM  
        argo_2.ads_algo_gyl_base_organization_day_df a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = '${bizdate_2}'
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${bizdate_2}') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    )
--今日实际下单
,real_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code,order_data
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as store_qty         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate_1}' AND hh = '23'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate_1}' AND hh = '23'
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate_1}') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    --WHERE customer_code = '0N50001213'
    --AND b.sap_product_code = '4026948' 
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
)

,st_order AS (
    SELECT store_information.shop_id,
        store_information.store_code
          ,real_order.sap_product_code    AS material_code
          ,real_order.store_qty
    FROM store_information
    LEFT JOIN 
        real_order
    ON  store_information.customer_code = real_order.customer_code 
    --AND material_information.material_code = real_order.sap_product_code
    AND store_information.ds = real_order.order_data
)

----------------------------运营核查后转基本单位码表-------------------------
,unit AS (
    SELECT 
        material_code,material_unit_code,unit_denominator,unit_molecule
    FROM 
        argo_2.dwd_jxc_scm_material_unit_base_df a 
    WHERE 
        ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
)
,yy AS (
    SELECT material_code
          ,recommendunit        --推荐数量单位名称
          ,recommendunitcode    --推荐数量单位code
    FROM argo_2.ads_material_recommend_num_di
    WHERE ds = '${bizdate_2}'
    --AND material_code = '3001915'
    GROUP BY material_code,recommendunit,recommendunitcode
)
,yy_mb AS (
    SELECT yy.material_code
          ,yy.recommendunit      --推荐数量单位名称
          ,yy.recommendunitcode  --推荐数量单位code
          ,unit_denominator      --分子
          ,unit_molecule         --分母
    FROM yy
    JOIN unit
    ON yy.material_code = unit.material_code
    AND yy.recommendunitcode = unit.material_unit_code
)
----------------------------运营核查后转基本单位码表-------------------------
------算法推荐结果 + 运营核查结果
,hc_yy AS (
    SELECT shop_id
          ,material_code
          ,SUM(yy_base) AS yy_base
          ,SUM(recommend_base) AS recommend_base
    FROM (
            SELECT a.shop_id
                ,a.material_code
                ,ROUND(NVL(a.recommend,0) / unit_denominator * unit_molecule,2) AS yy_base
                ,ROUND(a.recommend_base,2) AS recommend_base --算法基本单位开货量
                    FROM (SELECT  b.shop_id
                    ,b.store_name AS  shop_name
                    ,b.material_code
                    ,b.material_name
                    ,a.source_code
                    ,a.recommend
                    ,a.recommend_unit
                    ,a.bussiness_type
                    ,a.version
                    ,a.deliver_date
                    ,b.recommendnum AS recommend_base
            FROM    
                (
                 SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        IF(check_status = 2,'已核查','未核查') AS check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type
                        FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS a
                        WHERE SUBSTR(hs,1,8) = '${bizdate_2}' 
                        AND check_status = 2
                        AND status IN (0,3)
                        AND type = 'experiment01'
                  UNION
                  SELECT data_id,
                         bussiness_type,
                         source_code,
                         status,
                         version,
                         IF(check_status = 2,'已核查','未核查') AS check_status,
                         recommend,
                         recommend_unit,
                         deliver_date,
                         primary_cause,
                         secondary_cause,
                         is_sell_out,
                         notes,
                         check_result,
                         sheet_token,
                         sheet_id,
                         hs,
                         type
                         FROM alg_prd_dev.dwd_seal_stock_extract_check_df_transfer AS a
                         WHERE SUBSTR(hs,1,8) = '${bizdate_2}' 
                         AND check_status = 2
                         AND status IN (0,3)
                         AND type = 'experiment01'
                 UNION
                 SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        IF(check_status = 2,'已核查','未核查') AS check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS a
                        WHERE SUBSTR(hs,1,8) = '${bizdate_1}' 
                        AND check_status = '2'
                        AND status IN (0,3)
                        AND type = 'cutorder'
                 UNION
                 SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        IF(check_status = 2,'已核查','未核查') AS check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type FROM alg_prd_dev.dwd_seal_stock_extract_check_df_transfer AS a
                        WHERE SUBSTR(hs,1,8) = '${bizdate_1}' 
                        AND check_status = '2'
                        AND status IN (0,3)
                        AND type = 'cutorder'
                ) a 
            LEFT JOIN 
                (SELECT * FROM argo_2.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '${bizdate_2}') b  
            ON  a.data_id = b.data_id) AS a
        JOIN yy_mb
        ON a.material_code = yy_mb.material_code
        AND a.recommend_unit = yy_mb.recommendunit
    )
    GROUP BY shop_id
        ,material_code
)
,zz_cnl AS (
    SELECT a.shop_id
          ,st.store_code
          ,b.parent_category_id
          ,a.material_code
          ,NVL(ROUND(a.recommend_base,2),0) AS recommend_base   --算法推荐结果
          ,NVL(ROUND(a.yy_base,2),0)        AS yy_base          --运营核查结果
          ,NVL(ROUND(st_order.store_qty,2),0) AS store_qty --门店最终结果
          ,IF(NVL(ROUND(a.recommend_base,2),0) = NVL(ROUND(a.yy_base,2),0),1,0) AS algo_yy            --算法运营
          ,IF(NVL(ROUND(a.recommend_base,2),0) = NVL(ROUND(st_order.store_qty,2),0),1,0) AS algo_st   --算法门店
          ,IF(NVL(ROUND(a.yy_base,2),0) = NVL(ROUND(st_order.store_qty,2),0),1,0) AS yy_st            --运营门店
    FROM hc_yy AS a
    JOIN (SELECT a.store_code
                ,a.pos_store_id 
            FROM argo_2.ads_algo_gyl_base_organization_day_df AS a
            WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) AS st
      ON a.shop_id = st.pos_store_id
    LEFT JOIN (SELECT material_code
                     ,parent_category_id
                     ,MAX(parent_category_name) AS parent_category_name
                FROM argo_2.dwd_jxc_material_grading_df
                WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
                GROUP BY  material_code
                    ,parent_category_id) AS b
           ON a.material_code = b.material_code
    LEFT JOIN st_order
      ON st.pos_store_id = st_order.shop_id
     AND a.material_code = st_order.material_code
)

,hj_zz_cnl AS (
    SELECT store_code
          ,parent_category_id
          ,material_code
          ,SUM(algo_yy) AS algo_yy
          ,SUM(algo_st) AS algo_st
          ,SUM(yy_st) AS yy_st
          ,COUNT(1) AS zs
    FROM zz_cnl
    GROUP BY store_code
            ,parent_category_id
            ,material_code
)
INSERT OVERWRITE TABLE argo_2.ads_jxc_inventory_sales_warning_df PARTITION (ds = '${bizdate_2}')
SELECT '${bizdate_2}' AS adb_time --开货日期
      ,st.area                  --所属仓
      ,ma.parent_category_id    --物料分类id
      ,ma.parent_category_name --物料分类名称
      ,st.store_code
      ,st.store_name
      --,ABS(dr_real_qty-forecast_qty)/dr_real_qty AS ddr --桌数偏差率 
      ,st.forecast_qty --昨日预测桌数
      ,st.dr_real_qty   --昨日实际桌数
      --,ma.material_code --物料编码
      ,ma.material_qty --物料推荐量
      ,mat_st.mat_qty --物料销售量
      --,SUM(ABS(dish_real_qty-dish_for_qty))/SUM(dish_real_qty) AS dish_ddr --菜品偏差率 
      ,dish_for_qty   --菜品预测量
      ,dish_real_qty  --菜品销售量
      --,NVL(mat_gq.gq_qty,0)/mat_gq.ql_qty --沽清率
      ,mat_gq.ql_qty  --销售物料
      ,mat_gq.gq_qty  --沽清物料
      ,two_low_top.top2 --连续2天高估店品
      ,two_low_top.low2 --连续2天低估店品
      ,hj_zz_cnl.algo_yy --运营采纳率
      ,hj_zz_cnl.algo_st --门店采纳率
      ,hj_zz_cnl.yy_st   --门店修改率
      ,hj_zz_cnl.zs   --推荐条数
      ,ma.material_code --物料编码
      ,ma.material_name --物料名称
      ,IF(
          EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND ma.material_code = xlt.material_code
            AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
            ),'是','否'
      ) AS if_consume
FROM st
LEFT JOIN ma
  ON st.pos_store_id = ma.pos_store_id
LEFT JOIN dish_st
  ON st.pos_store_id = dish_st.store_code
 AND ma.parent_category_id = dish_st.parent_category_id
 AND ma.material_code = dish_st.material_code --细化到物料维度
LEFT JOIN mat_st
  ON st.store_code = mat_st.store_code
 AND ma.parent_category_id = mat_st.parent_category_id
 AND ma.material_code = mat_st.material_code --细化到物料维度
LEFT JOIN mat_gq
  ON st.store_code = mat_gq.store_code
 AND ma.parent_category_id = mat_gq.parent_category_id
 AND ma.material_code = mat_gq.material_code --细化到物料维度
LEFT JOIN two_low_top
  ON st.store_code = two_low_top.store_code
 AND ma.parent_category_id = two_low_top.parent_category_id
 AND ma.material_code = two_low_top.material_code --细化到物料维度
LEFT JOIN hj_zz_cnl
  ON st.store_code = hj_zz_cnl.store_code
 AND ma.parent_category_id = hj_zz_cnl.parent_category_id
 AND ma.material_code = hj_zz_cnl.material_code --细化到物料维度
--WHERE ma.parent_category_name NOT IN ('杂货','手作饮品类','员工餐','其他')
;



