--odps sql 
--********************************************************************--
--创建时间:2025-10-10 14:52:18
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
------门店区域BOM
dish_n AS (SELECT dish_code,MAX(dish_name) AS dish_name
         FROM cmdm.dim_itm_dish a
         WHERE a.ds = MAX_PT('cmdm.dim_itm_dish')
         GROUP BY dish_code
           )
,md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
-----开货配置店物料
,st_mat AS (SELECT  x.pos_store_id AS shop_id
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
                    x.pos_store_id
)
,gl AS (
    SELECT a.store_code,a.dish_code,b.material_code,b.material_name
      ,b.dish_unicode,b.standard_relate_id,materia_relate_id
      ,mat_tp.category_name
      ,st.pos_store_id AS shop_id
      ,st.store_name
      ,st.city_name
      ,st.manager_region_name
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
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
                        udi.src_aidish_pro_bom_stock_consume_df a
                        --alg_prd.src_aidish_pro_bom_stock_consume_df_test a
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND b.rn = 1
            LEFT JOIN udi.ods_chain_scm_material_category_rel_df AS mat_tp
                   ON b.material_code = mat_tp.material_code
                  AND mat_tp.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            LEFT JOIN cmdm.dim_pub_store_basic  AS st
                   ON a.store_code = st.store_code
                  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
        WHERE EXISTS(
              SELECT 1
              FROM st_mat
              WHERE st.pos_store_id = st_mat.shop_id
              --这里只限制了智能开货门店，没有限制智能开货消耗品物料的数量
          )
          --AND a.store_code = '100644'
          --AND a.dish_code = '10030271'          
)
,kh AS (
    --过去30天开过货的物料
    SELECT a.shop_id,
        a.material_code  
    FROM udi.ods_chain_scm_material_change_record_df AS a
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${today-30}', 'yyyymmdd')
        --AND a.change_time <= TO_DATE('${bizdate}', 'yyyymmdd')
        AND a.change_type = 'ADD_ORDER_GOODS'
    GROUP BY a.shop_id,
        a.material_code
    UNION
    --销售日理论库存
    SELECT a.shop_id,a.material_code
    FROM gl AS a
    JOIN alg_prd.dwd_small_start_inventory_df AS b
       ON a.shop_id = b.shop_id
      AND a.material_code = b.material_code
      AND b.ds = MAX_PT('alg_prd.dwd_small_start_inventory_df')
    WHERE sales_inventory > 0
      AND a.category_name = '米面杂粮干货'
    GROUP BY a.shop_id,a.material_code
    
)
,zjb AS ( --菜品在售中间表
    SELECT a.shop_id
        ,a.dish_code
        ,a.dish_unicode
        ,a.materia_relate_id
        ,SUM(if(b.material_code IS NOT NULL ,1,0)) AS mat_num
    FROM gl AS a
    LEFT JOIN kh AS b
        ON a.shop_id = b.shop_id
        AND a.material_code = b.material_code
    GROUP BY a.shop_id
        ,a.dish_code
        ,a.dish_unicode
        ,a.materia_relate_id
)
--菜品是否在售，门店是否在售、日期，门店、地区，城市，大区经理，菜品后台分类(粥品、凉菜、酱料)，菜品编码，菜品名
INSERT OVERWRITE TABLE alg_prd.ads_algo_condiment_dish_sell_di PARTITION (ds = '${today}')
SELECT '${today}' AS date_time
      ,a.shop_id
      ,a.store_code
      ,MAX(a.store_name) AS store_name
      ,dc.area  --大区
      ,a.city_name  --城市
      ,a.manager_region_name --大区经理
      ,a.dish_code --菜品编码
      ,a.dish_unicode --菜品短编码
      ,dish_tp.dish_name --菜品名称
      ,MIN(CASE WHEN EXISTS(SELECT 1 FROM zjb 
                    WHERE a.shop_id = zjb.shop_id 
                    AND a.dish_code = zjb.dish_code
                    AND mat_num = 0
                    ) THEN 0
            ELSE 1
             END) AS is_sale  --菜品是否在售
FROM gl AS a
LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS dc
  ON dc.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
 AND a.shop_id = dc.shop_id
LEFT JOIN dish_n AS dish_tp 
  ON a.dish_code = dish_tp.dish_code
--WHERE a.store_name = '北京四十五店'
GROUP BY a.shop_id
      ,a.store_code
      ,dc.area  --大区
      ,a.city_name  --城市
      ,a.manager_region_name --大区经理
      ,a.dish_code --菜品编码
      ,a.dish_unicode --菜品短编码
      ,dish_tp.dish_name --菜品名称
;


INSERT OVERWRITE TABLE alg_prd.ads_algo_condiment_dish_sell_di_back PARTITION (ds = '${today}')
SELECT date_time
      ,a.dish_code --菜品编码
      ,MAX(is_sale) AS mainland_sell_status  --菜品是否在售
      ,0 AS status
FROM alg_prd.ads_algo_condiment_dish_sell_di AS a
WHERE a.ds = '${today}'
GROUP BY date_time
      ,a.dish_code --菜品编码
;
