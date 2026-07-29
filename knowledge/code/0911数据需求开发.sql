数据口径
大区:陈骁、郭晶晶、黄科、邵志东(北京区域)，可以剔除非智能开货门店
大盘时间:大月中大盘时间8.13、月底大盘时间8.31，拿两个时间的大盘复核数据作为期初和期末
到货量:交货日期是8.13~8.31的，都作为门店的订货量
物料明细:表中用途为料台和外送的
逻辑
1.月中大盘结果作为期初，月底大盘结果作为期末
2.期初+到货量-期末，为一段时间的耗用量
3.耗用量按照营销日历的高低峰和实际桌数，拆到高低峰桌均用量
4.9.1日作为开货日，根据8.31的期末，结合门店备货天数，计算9.1当日的推荐开货量
5.推荐开货量和门店实际开货量进行对比，如一致计为采纳
6.最终看下采纳情况，不同物料分类、小类，及总体的采纳


-----小料台
CREATE TABLE uat.ll_0912 AS 
WITH tb AS (
    SELECT manager_region_name,store_code,store_name,pos_store_id AS shop_id
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                AND (st.manager_region_name IN ('陈骁','郭晶晶','黄科')
                                  OR (st.manager_region_name IN ('邵志东') AND st.store_name like '北京%')
                                )
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,pd AS (
    SELECT shop_id,material_code,change_time,new_amount,
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date
      ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
FROM udi.ods_chain_scm_material_change_record_df a
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
    AND a.change_time >= TO_DATE(20250812, 'yyyymmdd')
    AND a.change_time <= TO_DATE(20250901, 'yyyymmdd')
    AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT') 
     AND a.material_code IN ('1000025','1000087','1000110','1000147','1000151','1000165','1000166','1000185','1000231','1000921','1001046','1001052',
                             '1001971','1013398','1013415','1013464','3000001','3000013','3000107','3000121','3000362','3001051','3001245','3001510',
                             '3001662','3001683','3001975','3008233','3008805','3011419','3011429','3012119','3013333','3013363','3013365','3013404',
                             '3013407','3013455','3013653','3013659','3013660','3013663','3013665','3023763','3024381','3024659','3024674','3025392',
                             '3026746','3711638','3715672','3720121','3720122','3723699','3723700','3725805','3727493','3728354','3728735','4000687',
                             '4000760','4000970','4001029','4002837','4003284','4016695','4016894','4018042','4018352','4018353','4018773','4018779',
                             '4019450','4020676','4020738','4021398','4021415','4022762','4024248','4025221','4025759','4026399','4026404','4026716',
                             '4026941','4027675','4027833','4027919','4027921','4027973','4028139','4028226','4028302','4028303','4028630','4030484',
                             '4030485','4031654','4032088','4039751','4039752','4040196','4040197','4040309','4041343','4042632','4043183','4043184',
                             '4043185','4043186','4043187','4043188','4043189','4043190','4043191','4043192','4043194','4043961','4045180','4045619',
                             '4046127','4046350','4046423','4046683','4046789','4046796','4047259','4047260','4047397','4047431','4047705','4048071',
                             '4048399','4048927','4048928','4049257','4049668','4050549','4051482','4051751','4052269','4052926','4053472','4053942',
                             '4054115','4054116','4054237','4054743','4055156','4055157','4055407','4056372','4056514','4056734','4056735','4056766',
                             '4057003','4057421','4057641','4057642','4058250','4058444','4058949','4059087','4117139','4128474','4129463','4135214',
                             '4207855','4216627','4233057','4502679','4509897','4700031','4700160','4700522','4701339','4703068','4717605','4719033',
                             '4720041','4725452','4742652','4768601','4781259')
    --AND shop_name = '杭州四十四店'
)
,pd_2 AS (
    SELECT shop_id,material_code,change_time,new_amount,busi_date
    FROM pd
    WHERE rn = 2
)
,pd_1 AS (
    SELECT shop_id,material_code,change_time,new_amount,busi_date
    FROM pd
    WHERE rn = 1
)
,material_change_base AS
 (SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(a.new_amount, 0), 2) AS new_amount,
         pd_1.new_amount AS end_amount,
         pd_2.new_amount AS start_amount,
         pd_1.busi_date AS end_date,
         pd_2.busi_date AS start_date,
         b.store_code
    FROM udi.ods_chain_scm_material_change_record_df a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
    LEFT JOIN pd_2
           ON a.shop_id = pd_2.shop_id
          AND a.material_code = pd_2.material_code
    LEFT JOIN pd_1
           ON a.shop_id = pd_1.shop_id
          AND a.material_code = pd_1.material_code
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= NVL(pd_2.change_time,TO_DATE(20250813, 'yyyymmdd'))
     AND a.change_time <= NVL(pd_1.change_time,TO_DATE(20250831, 'yyyymmdd'))
     AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT','ADD_ORDER_GOODS') 
     AND a.material_code IN ('1000025','1000087','1000110','1000147','1000151','1000165','1000166','1000185','1000231','1000921','1001046','1001052',
                             '1001971','1013398','1013415','1013464','3000001','3000013','3000107','3000121','3000362','3001051','3001245','3001510',
                             '3001662','3001683','3001975','3008233','3008805','3011419','3011429','3012119','3013333','3013363','3013365','3013404',
                             '3013407','3013455','3013653','3013659','3013660','3013663','3013665','3023763','3024381','3024659','3024674','3025392',
                             '3026746','3711638','3715672','3720121','3720122','3723699','3723700','3725805','3727493','3728354','3728735','4000687',
                             '4000760','4000970','4001029','4002837','4003284','4016695','4016894','4018042','4018352','4018353','4018773','4018779',
                             '4019450','4020676','4020738','4021398','4021415','4022762','4024248','4025221','4025759','4026399','4026404','4026716',
                             '4026941','4027675','4027833','4027919','4027921','4027973','4028139','4028226','4028302','4028303','4028630','4030484',
                             '4030485','4031654','4032088','4039751','4039752','4040196','4040197','4040309','4041343','4042632','4043183','4043184',
                             '4043185','4043186','4043187','4043188','4043189','4043190','4043191','4043192','4043194','4043961','4045180','4045619',
                             '4046127','4046350','4046423','4046683','4046789','4046796','4047259','4047260','4047397','4047431','4047705','4048071',
                             '4048399','4048927','4048928','4049257','4049668','4050549','4051482','4051751','4052269','4052926','4053472','4053942',
                             '4054115','4054116','4054237','4054743','4055156','4055157','4055407','4056372','4056514','4056734','4056735','4056766',
                             '4057003','4057421','4057641','4057642','4058250','4058444','4058949','4059087','4117139','4128474','4129463','4135214',
                             '4207855','4216627','4233057','4502679','4509897','4700031','4700160','4700522','4701339','4703068','4717605','4719033',
                             '4720041','4725452','4742652','4768601','4781259')
     AND NOT EXISTS
   (SELECT 1
            FROM (SELECT pos_store_id,
                         dish_code,
                         SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                    FROM cmdm.dim_itm_dish
                   WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                   GROUP BY pos_store_id, dish_code) d
           WHERE dish_status = 0
             AND a.shop_id = d.pos_store_id
             AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') = d.dish_code)
                     )
,material_change AS (
    SELECT 
        a.shop_id
        ,d.store_name AS shop_name
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,a.change_type
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.old_amount       --扣减前
        ,a.change_amount    --变更量
        ,a.new_amount       --扣减后
        ,c.conversion_scale,
        a.start_amount,
        a.end_amount,
        a.start_date,
        a.end_date,
        a.store_code
    FROM 
        material_change_base a
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
    WHERE EXISTS(SELECT 1 FROM tb WHERE a.shop_id = tb.shop_id)
    --AND d.store_name = '合肥二店'
    --AND a.material_code = '1000025'
    )
,rl AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS use_date
        ,date_attribute
    FROM alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
),qty AS (
    SELECT store_code,ds,SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di
    WHERE ds > 20250813
    AND ds <= 20250831
    AND model = 'final'
    GROUP BY store_code,ds
) 
SELECT   a.shop_id
        ,a.store_code
        ,a.shop_name
        ,a.material_code
        ,a.material_unit
        ,a.material_unit_code
        ,a.busi_date
        ,IF(change_type ='ADD_ORDER_GOODS',a.change_amount,0) AS change_amount    --变更量,
        ,a.start_date
        ,a.end_date
        ,a.start_amount
        ,a.end_amount
        ,qty.real_qty
        ,rl.date_attribute
        --,a.start_amount + SUM(IF(change_type ='ADD_ORDER_GOODS',a.change_amount,0)) - a.end_amount AS consume
FROM material_change AS a
JOIN qty
  ON qty.ds = a.busi_date
  AND qty.store_code = a.store_code
JOIN rl
  ON rl.use_date = a.busi_date
;

SELECT *
FROM uat.ll_0911
;

 
WITH tb AS (
    SELECT manager_region_name,store_code,store_name,pos_store_id AS shop_id
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                AND (st.manager_region_name IN ('陈骁','郭晶晶','黄科')
                                  OR (st.manager_region_name IN ('邵志东') AND st.store_name like '北京%')
                                )
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,khpl AS (
    SELECT shop_id, start_date,MAX(day_diff) AS day_diff
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = 20250831
      AND start_date = 20250901
      AND shop_id IN (
        SELECT shop_id
          FROM tb
       )
    GROUP BY shop_id,start_date
)
,mx AS (
    SELECT a.shop_id
      ,a.store_code
      ,a.shop_name
      ,a.material_code
      ,a.material_unit
      ,a.material_unit_code
      ,a.start_date
      ,a.end_date
      ,a.start_amount
      ,a.end_amount
      ,SUM(change_amount) AS change_amount
      ,SUM(real_qty) AS real_qty
      ,a.start_amount + SUM(change_amount) - a.end_amount AS xhl --消耗量
      ,(a.start_amount + SUM(change_amount) - a.end_amount)/SUM(real_qty) AS zjyl --桌均用量
      ,SUM(IF(date_attribute = 1,1,0)) AS gf_day
      ,SUM(IF(date_attribute = 2,1,0)) AS df_day
      ,SUM(IF(date_attribute = 1,real_qty,0))/SUM(IF(date_attribute = 1,1,0)) AS gf_avg_day --高峰平均桌数
      ,SUM(IF(date_attribute = 2,real_qty,0))/SUM(IF(date_attribute = 2,1,0)) AS df_avg_day --低峰平均桌数
      ,IF(a.start_date IS NOT NULL,1,0) AS is_wx
      ,MAX(khpl.day_diff) AS day_diff
FROM uat.ll_0912 AS a
LEFT JOIN khpl
       ON a.shop_id = khpl.shop_id
GROUP BY a.shop_id
      ,a.store_code
      ,a.shop_name
      ,a.material_code
      ,a.material_unit
      ,a.material_unit_code
      ,a.start_date
      ,a.end_date
      ,a.start_amount
      ,a.end_amount
      ,a.start_amount
      ,a.end_amount
)
,tj_kh AS (
    SELECT a.shop_id
        ,a.store_code
        ,a.shop_name
        ,a.material_code
        ,a.material_unit
        ,a.material_unit_code
        ,a.xhl --消耗量
        ,a.zjyl --桌均用量
        ,a.gf_day
        ,a.df_day      
        ,a.end_amount --期末库存
        ,a.gf_avg_day --高峰平均桌数
        ,a.df_avg_day --低峰平均桌数
        ,a.gf_avg_day*a.zjyl AS gf_avg_amount --高峰平均用量
        ,a.df_avg_day*a.zjyl AS df_avg_amount --低峰平均用量
        ,a.is_wx
        ,NVL(day_diff,1) AS day_diff
        ,NVL(CASE WHEN NVL(day_diff,1) = 1 THEN a.df_avg_day*a.zjyl
                WHEN NVL(day_diff,1) = 2 THEN a.df_avg_day*a.zjyl*2
                WHEN NVL(day_diff,1) = 3 THEN a.df_avg_day*a.zjyl*2 + a.gf_avg_day*a.zjyl*1
            END --预测量
        - IF(a.end_amount - 2*(a.df_avg_day*a.zjyl)<0,0,a.end_amount - 2*(a.df_avg_day*a.zjyl)) ----期末 - 期间用量 低峰
        ,0) AS khl
    FROM mx AS a
)
--今日实际下单
,real_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code,order_data  
        ,MIN(IF(c.material_unit_code = c.material_base_unit_code,1,0)) AS is_unit
        ,MIN(c.unit_molecule/c.unit_denominator) AS is_zh
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '20250901' AND hh = '23'
        AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '20250901' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '20250901') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    WHERE order_data = '20250901'
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
),store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,country_name,province_name,city_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = '20250901'
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '20250901') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = '20250901'
),mat_type AS (
    SELECT MAX(parent_category_id) AS parent_category_id
          ,MAX(parent_category_name) AS parent_category_name
          ,MAX(category_id) AS category_id
          ,MAX(category_name) AS category_name
          ,material_code
    FROM alg_prd.ads_jxc_material_grading_df 
    WHERE ds = '20250901'
    GROUP BY material_code
)
,zz AS (
    SELECT a.shop_id
        ,a.store_code
        ,a.shop_name
        ,a.material_code
        ,a.material_unit
        ,a.material_unit_code
        ,a.xhl --消耗量
        ,a.zjyl --桌均用量
        ,a.gf_day
        ,a.df_day      
        ,a.end_amount --期末库存
        ,a.gf_avg_day --高峰平均桌数
        ,a.df_avg_day --低峰平均桌数
        ,a.gf_avg_amount --高峰平均用量
        ,a.df_avg_amount --低峰平均用量
        ,a.is_wx
        ,a.day_diff
        ,IF(a.khl<=0,0,a.khl) AS khl
        ,order_date_real.is_unit --是否基本单位下单
        ,NVL(order_date_real.real_order,0) AS real_order  --实际下单量
        ,NVL(order_date_real.is_zh,1) AS is_zh --转换量
        ,NVL(order_date_real.real_order,0)/NVL(order_date_real.is_zh,1) AS real_order_zh --实际下单量 转整规格
        ,CEIL(IF(a.khl<=0,0,a.khl)/NVL(order_date_real.is_zh,1)) AS real_order_zh_ceil --预测下单量 转整规格
        ,parent_category_name --一级名称
        ,category_name  --二级名称
    FROM tj_kh AS a
JOIN store_information
  ON a.shop_id = store_information.shop_id
LEFT JOIN 
    real_order order_date_real
ON  store_information.customer_code = order_date_real.customer_code 
AND a.material_code = order_date_real.sap_product_code
JOIN mat_type
  ON mat_type.material_code = a.material_code
)
,mat_name AS (
    SELECT material_code,MAX(material_name) AS material_name
    FROM uds.ads_supply_scm_material_unit_conversion_view_df
    WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
    GROUP BY material_code
)
SELECT --parent_category_name AS "一级分类",
      --category_name AS "二级分类",
      --zz.material_code AS "物料编码",
      --mat_name.material_name AS "物料名称",
      st.manager_region_name AS "大区",
      --zz.shop_name AS "门店名称",
      COUNT(1) AS "总量"
      ,SUM(IF(real_order_zh = real_order_zh_ceil,1,0)) AS "采纳数据量"
      ,SUM(IF(real_order_zh = real_order_zh_ceil,1,0))/COUNT(1) AS "采纳率"
      ,SUM(IF(is_wx = 1,1,0)) AS "盘点物料数量"
      ,SUM(IF(is_wx = 1 AND real_order_zh = real_order_zh_ceil,1,0)) AS "盘点物料采纳数据量"
      ,SUM(IF(is_wx = 1 AND real_order_zh = real_order_zh_ceil,1,0))/SUM(IF(is_wx = 1,1,0)) AS "盘点物料采纳率"

FROM zz
JOIN cmdm.dim_pub_store_basic AS st ON zz.store_code = st.store_code AND st.ds = 20250901
JOIN mat_name ON zz.material_code = mat_name.material_code 
GROUP BY st.manager_region_name--,parent_category_name--,category_name--,zz.material_code,mat_name.material_name
;
