--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--@exclude_input=alg_prd.ads_jxc_material_grading_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=alg_prd.ods_feishu_material_recommend_check_di
--@exclude_input=alg_prd.ads_material_recommend_num_di
--@exclude_input=cmdm.dim_pub_store_basic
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
    SELECT a.store_code
          ,a.store_name
          ,dc.area
    FROM cmdm.dim_pub_store_basic AS a
    LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS dc
           ON dc.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
          AND a.pos_store_id = dc.shop_id
    WHERE a.ds = '${bizdate}'
    AND a.store_type = '大陆'
    AND a.store_status_code = '0'
)
,st_mat AS ( --开货频率配置表
        SELECT st.store_code
              ,a.material_code
        FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df AS a
        JOIN (SELECT a.store_code
                                ,a.pos_store_id 
                            FROM cmdm.dim_pub_store_basic AS a
                            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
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
,ma_lat AS ( --物料预测销量 包括昨天至前七天
        SELECT a.store_code
              ,a.material_code
              ,a.material_name
              ,b.parent_category_id
              ,biz_date
              ,b.parent_category_name
              ,forecast_qty AS material_qty
            FROM alg_prd.ads_forecast_dish_sale_data_di AS a 
            LEFT JOIN (SELECT material_code
                             ,parent_category_id
                             ,MAX(parent_category_name) AS parent_category_name
                        FROM alg_prd.ads_jxc_material_grading_df
                        WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
                        GROUP BY  material_code
                            ,parent_category_id) AS b
                   ON a.material_code = b.material_code
            WHERE ds <= '${bizdate_2}'
            AND ds >= '${bizdate_8}'
            AND calc_date = ds
            AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
            --AND EXISTS(SELECT 1
            --           FROM st_mat
            --           WHERE a.store_code = st_mat.store_code
            --             AND a.material_code = st_mat.material_code
            --           )              
            --AND EXISTS(SELECT 1
            --        FROM st_mat AS b
            --        WHERE a.store_code = b.store_code
            --            AND a.material_code = b.material_code
            --            )
            )

,tb_bom AS (  --BOM关系
        SELECT store_code,dish_code,a.material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
                ,parent_category_id
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                        SELECT pos_store_id,store_code,dish_code,bom_relate_id
                        FROM alg_prd.dwd_bom_relate_view_df
                        where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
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
                        FROM alg_prd.ads_jxc_material_grading_df
                        WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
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
                              GROUP BY dish_unicode,parent_category_id,material_code) AS b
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
,mat AS ( --物料实际销量 包括昨天至前七天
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
                        FROM cmdm.dim_pub_store_basic AS a
                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
                  ON a.shop_id = st.pos_store_id
    LEFT JOIN 
                (SELECT 
                    material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
                FROM 
                    alg_prd.dwd_jxc_scm_stock_material_unit_df
                WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
                ) b 
                ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
      AND change_type = 'REDUCE_SALE'
      AND change_time 
      BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate_6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
      AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
      --AND EXISTS(SELECT 1
      --         FROM st_mat AS b
      --         WHERE st.store_code = b.store_code
      --           AND a.material_code = b.material_code
      --          )
    GROUP BY shop_id,st.store_code,a.material_code,parent_category_id
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                )
,low_top AS ( --判断高估低估
    SELECT ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today > 0.2,1,0)) top1
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today < -0.2,1,0)) low1
    FROM ma_lat
    JOIN mat
      ON ma_lat.store_code = mat.store_code
     AND mat.busi_date >= '${bizdate_1}'
     AND ma_lat.biz_date = mat.busi_date
     AND ma_lat.material_code = mat.material_code
     WHERE ma_lat.biz_date >= '${bizdate_1}'
    GROUP BY ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
)
,two_low_top AS ( --判断高估低估 连续两天
    SELECT store_code
                ,parent_category_id
                ,material_code
                ,IF(top1 = 2,1,0) top2
                ,IF(low1 = 2,1,0) low2
            FROM low_top
)
,low_top_7 AS ( --判断近七天高估低估天数
    SELECT ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today > 0.2,1,0)) top7
          ,SUM(IF((mat.reduce_sale_num_today - ma_lat.material_qty)/mat.reduce_sale_num_today < -0.2,1,0)) low7
    FROM ma_lat
    JOIN mat
      ON ma_lat.store_code = mat.store_code
     AND ma_lat.biz_date = mat.busi_date
     AND ma_lat.material_code = mat.material_code
    GROUP BY ma_lat.store_code
          ,ma_lat.parent_category_id
          ,ma_lat.material_code
          )
--期初库存，每天上午12点
,inventory AS 
    (SELECT 
        shop_id,st.store_code,b.parent_category_id,a.material_code,IF(surplus_available_stock<0,0,surplus_available_stock) AS qc_qty --剩余可用库存出现负数置0
        ,ds
    FROM 
        alg_prd.dws_stock_goods_inventory_snapshot_hh_df  AS a
    JOIN (SELECT material_code,parent_category_id
              FROM tb_bom
              GROUP BY material_code,parent_category_id) AS b
           ON a.material_code = b.material_code
          AND b.parent_category_id IS NOT NULL
    JOIN (SELECT a.store_code
                ,a.pos_store_id 
            FROM cmdm.dim_pub_store_basic AS a
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
      ON a.shop_id = st.pos_store_id
    WHERE 
        ds IN (concat('${today}','12'),concat('${bizdate}','12'))  
    --AND EXISTS(SELECT 1
    --           FROM st_mat AS b
    --           WHERE st.store_code = b.store_code
    --             AND a.material_code = b.material_code
    --            )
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
            FROM cmdm.dim_pub_store_basic AS a
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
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
    SELECT iv.store_code
          ,iv.parent_category_id
          ,iv.material_code
          ,COUNT(1) ql_qty
          ,SUM(CASE WHEN iv.qc_qty - NVL(sale.reduce_sale_out,0) < 0 AND iv.qc_qty > 0 THEN 1 ELSE 0 END) AS gq_qty
          --,SUM(CASE WHEN iv.qc_qty - NVL(sale.reduce_sale_out,0) < 0 AND iv.qc_qty > 0 THEN 1 ELSE 0 END)/COUNT(1) AS gql
    FROM inventory AS iv
    JOIN sale
    ON iv.store_code = sale.store_code
    AND iv.material_code = sale.material_code
    AND iv.ds = '${bizdate}'
    GROUP BY iv.store_code
            ,iv.parent_category_id
            ,iv.material_code
)
---------------------------------采纳率-------------------------------
------------------------------------门店实际下单-----------------------------
,store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,country_name,province_name,city_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = '${bizdate_2}'
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${bizdate_2}') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = '${bizdate_2}'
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
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
)
,st_order AS (
    SELECT store_information.store_code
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
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,yy AS (
    SELECT material_code
          ,recommendunit        --推荐数量单位名称
          ,recommendunitcode    --推荐数量单位code
    FROM alg_prd.ads_material_recommend_num_di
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
          ,biz_date
          ,SUM(yy_base) AS yy_base
          ,SUM(recommend_base) AS recommend_base
          ,material_base_unit
    FROM (
        SELECT a.shop_id
            ,a.material_code
            ,SUBSTR(hs,1,8) AS biz_date
            ,ROUND(NVL(a.recommend,0) / unit_denominator * unit_molecule,2) AS yy_base
            ,ROUND(a.recommend_base,2) AS recommend_base --算法基本单位开货量
            ,material_base_unit
        FROM alg_prd.ods_feishu_material_recommend_check_di AS a
        JOIN yy_mb
        ON a.material_code = yy_mb.material_code
        AND a.recommend_unit = yy_mb.recommendunit
        WHERE type IN ('primers','beverage','full_category','experiment01')
        AND SUBSTR(hs,1,8) IN ('${bizdate_3}','${bizdate_2}')
        AND check_status = '已核查'
    )
    GROUP BY shop_id
        ,material_code
        ,biz_date
        ,material_base_unit
)
------算法推荐结果 + 运营核查结果 + 门店采纳结果
,zz_cnl AS (
    SELECT a.shop_id
          ,st.store_code
          ,b.parent_category_id
          ,a.biz_date
          ,a.material_code
          ,material_base_unit
          ,NVL(ROUND(a.recommend_base,2),0) AS recommend_base   --算法推荐结果
          ,NVL(ROUND(a.yy_base,2),0)        AS yy_base          --运营核查结果
          ,NVL(ROUND(st_order.store_qty,2),0) AS store_qty --门店最终结果
          ,IF(NVL(ROUND(a.recommend_base,2),0) = NVL(ROUND(a.yy_base,2),0),1,0) AS algo_yy            --算法运营
          ,IF(NVL(ROUND(a.recommend_base,2),0) = NVL(ROUND(st_order.store_qty,2),0),1,0) AS algo_st   --算法门店
          ,IF(NVL(ROUND(a.yy_base,2),0) = NVL(ROUND(st_order.store_qty,2),0),1,0) AS yy_st            --运营门店
    FROM hc_yy AS a
    JOIN (SELECT a.store_code
                ,a.pos_store_id 
            FROM cmdm.dim_pub_store_basic AS a
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
      ON a.shop_id = st.pos_store_id
    LEFT JOIN (SELECT material_code
                     ,parent_category_id
                     ,MAX(parent_category_name) AS parent_category_name
                FROM alg_prd.ads_jxc_material_grading_df
                WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
                GROUP BY  material_code
                    ,parent_category_id) AS b
           ON a.material_code = b.material_code
    LEFT JOIN st_order
      ON st.store_code = st_order.store_code
     AND a.material_code = st_order.material_code
     --WHERE st.store_code = '100959'
)
,hj_zz_cnl AS (
    SELECT store_code
          ,parent_category_id
          ,material_code
          ,biz_date
          ,material_base_unit
          ,SUM(algo_yy) AS algo_yy
          ,SUM(algo_st) AS algo_st
          ,SUM(yy_st) AS yy_st
          ,COUNT(1) AS zs
    FROM zz_cnl
    --WHERE store_code = '100959'
    GROUP BY store_code
            ,parent_category_id
            ,material_code
            ,biz_date
            ,material_base_unit
)
,inventory_count1 AS (
    SELECT
    t1.shop_id,st.store_code,t1.inventory_date,t1.material_code,sorting_inventory,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code,sorting_inventory
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
          --AND shop_id = 'C13352589C000000A60000000016E000'
          --AND material_code = '4733327'
        )
        WHERE rn = 1   
    ) t1
    JOIN (SELECT a.store_code
                            ,a.pos_store_id 
                        FROM cmdm.dim_pub_store_basic AS a
                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
                  ON t1.shop_id = st.pos_store_id
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,st.store_code,t1.inventory_date,t1.material_code,t1.sorting_inventory 
)
,inventory_count_two AS (
    SELECT
    t1.shop_id,st.store_code,MAX(t1.inventory_date) AS inventory_date,t1.material_code,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY SUBSTR(REPLACE(inventory_date,'-',''),1,8) DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
          AND SUBSTR(REPLACE(inventory_date,'-',''),1,8) <= '${today}' --今日及以前的近两次盘差
          GROUP BY shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8),material_code
        )
        WHERE rn <= 2
    ) t1
    JOIN (SELECT a.store_code
                            ,a.pos_store_id 
                        FROM cmdm.dim_pub_store_basic AS a
                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
                  ON t1.shop_id = st.pos_store_id
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    --WHERE st.store_code = '100959'
    --  AND t1.material_code = '3002825'
    group by t1.shop_id,st.store_code,t1.material_code 
)
,jrzt AS (
    SELECT store_code
      ,material_code
      ,SUM(onthewaynum) AS onthewaynum
    FROM alg_prd.ads_stock_opengoods_ontheway_hh_v2_df
    WHERE ds = '${today}'
    GROUP BY store_code
        ,material_code
)
----高低峰销量 
,up_low_sale AS (
    SELECT REPLACE(SUBSTR(b.date_time,1,10),'-','') AS adb_time
          ,st.store_code
          ,material_code
          ,CASE WHEN b.holiday_type = 1 
                  AND b.other_holiday_type = 1 
                  AND b.day_of_week <> 5  
                  THEN 1 ELSE 2 --1低峰 2高峰
              END AS is_gdf
          ,CASE WHEN b.holiday_type = 1 
                  AND b.other_holiday_type = 1 
                  AND b.day_of_week <> 5  
                  THEN a.avg_low_dailysales ELSE a.avg_hight_dailysales --1低峰 2高峰
              END AS gdf_qty
          ,CASE WHEN c.holiday_type = 1 
                  AND c.other_holiday_type = 1 
                  AND c.day_of_week <> 5  
                  THEN 1 ELSE 2 --1低峰 2高峰
              END AS is_gdf_1
          ,CASE WHEN c.holiday_type = 1 
                  AND c.other_holiday_type = 1 
                  AND c.day_of_week <> 5  
                  THEN a.avg_low_dailysales ELSE a.avg_hight_dailysales --1低峰 2高峰
              END AS gdf_qty_1
    FROM alg_prd.src_algo_material_inspec_hood_df AS a 
        JOIN (SELECT a.store_code
                    ,a.pos_store_id 
                FROM cmdm.dim_pub_store_basic AS a
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
        ON a.pos_store_id = st.pos_store_id
        LEFT JOIN cmdm.dim_date_ya AS b
        ON a.ds = REPLACE(SUBSTR(b.date_time,1,10),'-','')
        LEFT JOIN cmdm.dim_date_ya AS c
        ON a.ds = TO_CHAR(DATEADD(TO_DATE(REPLACE(SUBSTR(c.date_time,1,10),'-',''),'yyyymmdd'),-1,'dd'),'yyyymmdd')
    WHERE ds = '${today}'
)
--日期,门店名称,物料代码,物料名称,菜品预测准确率
--,是否估清,估清数量
--,是否连续高估（≥2天）,是否连续低估（≥2天）
--,近7日高估天数,近7日低估天数
--,昨日是否采纳,前日是否采纳,预测销量,昨日销量
--,昨日盘差,近2次盘差,今日是否估清风险,今日在途
--,明日是否估清风险,实时库存,今日预估消耗
--,预估明日期初,明日预估消耗,建议补货数量,
--建议补货单位
INSERT OVERWRITE TABLE alg_prd.ads_jxc_inventory_sales_warning_v3_df PARTITION (ds = '${bizdate_2}')
SELECT '${bizdate_2}' AS adb_time --开货日期
      ,st.area                  --所属仓
      ,ma.parent_category_id    --物料分类id
      ,ma.parent_category_name --物料分类名称
      ,st.store_code
      ,st.store_name
      ,ma.material_code --物料编码
      ,ma.material_name --物料名称
      ,ma.material_qty --物料推荐量
      ,mat.reduce_sale_num_today AS mat_qty --物料销售量
      --,SUM(ABS(dish_real_qty-dish_for_qty))/SUM(dish_real_qty) AS dish_ddr --菜品偏差率 
      ,dish_for_qty   --菜品预测量
      ,dish_real_qty  --菜品销售量
      --,NVL(mat_gq.gq_qty,0)/mat_gq.ql_qty --沽清率
      ,mat_gq.ql_qty  --销售物料 1 非沽清 0 沽清 DECODE(mat_gq.ql_qty,1,'否',0,'是','') AS ql_qty
      ,mat_gq.gq_qty  --沽清物料
      ,two_low_top.top2 --连续2天高估店品
      ,two_low_top.low2 --连续2天低估店品
      ,low_top_7.top7   --近7天高估天数
      ,low_top_7.low7   --近7天低估天数
      ,bz1.yy_st AS bz_adopt       --昨日是否采纳
      ,bz2.yy_st AS ys_adopt       --前日是否采纳
      ,pc1.change_amount           --昨日盘差
      ,pc2.change_amount AS change_amount_two          --近两次盘差
      ,jrzt.onthewaynum     --今日在途
      ,inventory.qc_qty     --实时库存 期初库存
      ,up_low_sale.is_gdf   --当前日期高低峰 1低峰 2高峰
      ,IF(inventory.qc_qty - NVL(gdf_qty,0)<=0 AND NVL(gdf_qty,0) > 0,'是','否') AS is_sell_out --今日是否估清风险
      ,IF(NVL(inventory.qc_qty,0) + NVL(jrzt.onthewaynum,0) - NVL(gdf_qty_1,0)<=0 AND NVL(gdf_qty,0) > 0,'是','否') AS is_sell_out_1 --明日是否沽清
      ,NVL(gdf_qty,0) AS gdf_qty --今日预估消耗
      ,NVL(inventory.qc_qty,0) + NVL(jrzt.onthewaynum,0) - NVL(gdf_qty,0) AS to_beg --预估明日期初
      ,NVL(gdf_qty_1,0) AS gdf_qty_1 --预估明日消耗
      ,IF(NVL(inventory.qc_qty,0) + NVL(jrzt.onthewaynum,0) - NVL(gdf_qty_1,0)<=0
            ,ABS(NVL(inventory.qc_qty,0) + NVL(jrzt.onthewaynum,0) - NVL(gdf_qty_1,0))
            ,0) AS re_sup --推荐补货量
      ,bz1.material_base_unit AS re_sup_unit
FROM st
LEFT JOIN ma_lat AS ma
  ON st.store_code = ma.store_code
 AND ma.biz_date = '${bizdate}'
LEFT JOIN dish_st
  ON st.store_code = dish_st.store_code
 AND ma.parent_category_id = dish_st.parent_category_id
 AND ma.material_code = dish_st.material_code
LEFT JOIN mat
  ON st.store_code = mat.store_code
 AND ma.parent_category_id = mat.parent_category_id
 AND ma.material_code = mat.material_code
 AND mat.busi_date = '${bizdate}'
LEFT JOIN mat_gq
  ON st.store_code = mat_gq.store_code
 AND ma.parent_category_id = mat_gq.parent_category_id
 AND ma.material_code = mat_gq.material_code
LEFT JOIN two_low_top
  ON st.store_code = two_low_top.store_code
 AND ma.parent_category_id = two_low_top.parent_category_id
 AND ma.material_code = two_low_top.material_code
LEFT JOIN low_top_7
  ON st.store_code = low_top_7.store_code
 AND ma.parent_category_id = low_top_7.parent_category_id
 AND ma.material_code = low_top_7.material_code
LEFT JOIN hj_zz_cnl AS bz1
  ON st.store_code = bz1.store_code
 AND ma.parent_category_id = bz1.parent_category_id
 AND ma.material_code = bz1.material_code
 AND bz1.biz_date = '${bizdate_2}'
LEFT JOIN hj_zz_cnl AS bz2
  ON st.store_code = bz2.store_code
 AND ma.parent_category_id = bz2.parent_category_id
 AND ma.material_code = bz2.material_code
 AND bz2.biz_date = '${bizdate_3}'
LEFT JOIN inventory_count1 AS pc1 
  ON  st.store_code = pc1.store_code
 AND pc1.inventory_date = '${bizdate_1}'
 AND ma.material_code = pc1.material_code
LEFT JOIN inventory_count_two AS pc2
  ON  st.store_code = pc2.store_code
 --AND pc2.inventory_date = '${bizdate_1}'
 AND ma.material_code = pc2.material_code
LEFT JOIN jrzt
  ON  st.store_code = jrzt.store_code
 AND ma.material_code = jrzt.material_code
LEFT JOIN inventory
  ON  st.store_code = inventory.store_code
 AND ma.material_code = inventory.material_code
 AND inventory.ds = '${today}'
LEFT JOIN up_low_sale
  ON  st.store_code = up_low_sale.store_code
 AND ma.material_code = up_low_sale.material_code
--WHERE st.store_name = '天津六店'
WHERE ma.parent_category_name NOT IN ('杂货','手作饮品类','员工餐','其他')
;
