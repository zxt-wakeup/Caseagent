--- 
SELECT 
            shop_id,material_code,
            set_low_goods_arrived,
            set_tall_goods_arrived,
            one_low_goods_arrived,
            one_tall_goods_arrived
        FROM alg_prd.dws_chain_scm_material_wlj_dwl_df a 
        WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_wlj_dwl_df') and shop_name='西安五十四店'
        and material_code='4040242';

----
SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and a.store_name='西安五十四店';


---
WITH s_14 AS (
    SELECT shop_id,material_code,available_stock AS one_stock
FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df
WHERE ds = '${today_14}'||'11'
AND REPLACE(SUBSTR(change_time,1,10),'-','') = '${today_14}'
)
,s_bz AS (
    SELECT shop_id,material_code,available_stock AS evening_stock
FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df
WHERE ds = '${bizdate}'||'11'
AND REPLACE(SUBSTR(change_time,1,10),'-','') = '${bizdate}'
)
,cz_xs AS (
        SELECT a.shop_id,a.material_code
        ,NVL(a.one_stock,0)
        ,NVL(b.evening_stock,0)
        ,(NVL(b.evening_stock,0) -NVL(a.one_stock,0))*0.053 AS lss_stock,
         (NVL(b.evening_stock,0) -NVL(a.one_stock,0))*0.0957 AS top_stock
        FROM s_14 AS a
        JOIN s_bz as b
        WHERE a.shop_id = b.shop_id
        AND a.material_code = b.material_code
)
,ly AS (
    SELECT shop_id
          ,material_code
          ,replace(SUBSTR(update_time,1,10),'-','') AS update_time
    FROM udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
    AND count_type = '5'
    GROUP BY shop_id,material_code,replace(SUBSTR(update_time,1,10),'-','')
)
,tb AS (
            SELECT a.shop_id
                  ,a.shop_name
                  ,a.material_code
                  ,a.is_dh_ds
                  ,a.busi_date
                  ,a.is_working_day
                  ,a.add_order_goods --到货
                  --,a.REDUCE_SALE AS QQQ
                  ,CASE WHEN ABS(lss_stock)/REDUCE_SALE < 0.2 AND ABS(top_stock)/REDUCE_SALE < 0.2
                  THEN IF(is_working_day = 0,REDUCE_SALE + lss_stock,REDUCE_SALE + top_stock)
                  ELSE a.REDUCE_SALE END AS REDUCE_SALE  --销售
            FROM (
                SELECT a.shop_id
                      ,a.shop_name
                      ,a.material_code
                      ,TO_CHAR(DATEADD(TO_DATE(a.busi_date,'yyyymmdd'),2,'dd'),'yyyymmdd') AS is_dh_ds
                      ,a.busi_date,d.is_working_day
                      ,SUM(IF(a.change_type = 'ADD_ORDER_GOODS',a.change_amount,0)) AS add_order_goods
                      ,SUM(IF(
                          a.change_type IN ('REDUCE_SALE')
                          OR (ly.update_time IS NOT NULL AND
                                    a.change_type IN ('SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST')
                                            )
                      ,ABS(a.change_amount),0)) AS REDUCE_SALE --销售
                      FROM alg_prd.dws_chain_scm_material_record_df AS a
                      JOIN alg_prd.day_high_low_peaks AS d
                      ON a.busi_date = d.date_time
                      LEFT JOIN ly 
                             ON a.shop_id = ly.shop_id
                            AND a.material_code = ly.material_code
                            AND a.busi_date = ly.update_time
                      WHERE ds = '${bizdate}'
                      AND a.change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE'
                                            ,'SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用
                                            )
                      AND is_type IN ('1','2')
                      group by a.shop_id
                      ,a.shop_name
                      ,a.material_code
                      ,a.busi_date,d.is_working_day
            ) AS a 
            LEFT JOIN cz_xs AS b
             ON a.shop_id = b.shop_id
            AND a.material_code = b.material_code 
            )
,tb_d AS (
            SELECT a.shop_id
                  ,a.shop_name
                  ,a.material_code
                  ,a.is_dh_ds
                  ,a.busi_date
                  ,a.is_working_day
                  ,a.add_order_goods --到货
                  --,a.REDUCE_SALE AS QQQ
                  ,CASE WHEN ABS(lss_stock)/REDUCE_SALE < 0.2 AND ABS(top_stock)/REDUCE_SALE < 0.2
                  THEN IF(is_working_day = 0,REDUCE_SALE + lss_stock,REDUCE_SALE + top_stock)
                  ELSE a.REDUCE_SALE END AS REDUCE_SALE  --销售
            FROM (
                SELECT a.shop_id
                        ,a.shop_name
                        ,a.material_code
                        ,TO_CHAR(DATEADD(TO_DATE(a.busi_date,'yyyymmdd'),2,'dd'),'yyyymmdd') AS is_dh_ds
                        ,a.busi_date,d.is_working_day
                        ,SUM(IF(a.change_type = 'ADD_ORDER_GOODS',a.change_amount,0)) AS add_order_goods
                        ,SUM(IF(a.change_type = 'REDUCE_SALE'                                    
                          OR (ly.update_time IS NOT NULL AND
                                    a.change_type IN ('SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST')
                                            )
                        ,ABS(a.change_amount),0)) AS REDUCE_SALE--销售
                        FROM alg_prd.dws_chain_scm_material_record_df AS a
                        JOIN alg_prd.day_high_low_peaks AS d
                        ON a.busi_date = d.date_time
                        LEFT JOIN ly 
                             ON a.shop_id = ly.shop_id
                            AND a.material_code = ly.material_code
                            AND a.busi_date = ly.update_time
                        WHERE ds = '${bizdate}'
                      AND a.change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE'
                                            ,'SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                                            ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用
                                            )
                        AND is_type IN ('1','3')
                        group by a.shop_id
                        ,a.shop_name
                        ,a.material_code
                        ,a.busi_date,d.is_working_day
            ) AS a 
            LEFT JOIN cz_xs AS b
             ON a.shop_id = b.shop_id
            AND a.material_code = b.material_code            
            )
--全国 单物料
,tb1_qg_d AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb_d
    --WHERE shop_name = '金华三店'
    --WHERE material_code = '1000155'
    GROUP BY material_code
            ,is_working_day
    ) 
--全国 单物料
,qg_d AS (
SELECT hz.material_code 
      ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
      ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
FROM (SELECT material_code 
        FROM tb1_qg_d
        GROUP BY material_code) hz
LEFT JOIN tb1_qg_d AS d
    ON hz.material_code = d.material_code
   AND d.is_working_day = '0'
LEFT JOIN tb1_qg_d AS g1
    ON hz.material_code = g1.material_code
   AND g1.is_working_day = '1'
LEFT JOIN tb1_qg_d AS g2
    ON hz.material_code = g2.material_code
   AND g2.is_working_day = '2'
   )
--单店 单物料
,tb1_d AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,shop_name
        ,material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb_d
    --WHERE shop_name = '金华三店'
    --AND material_code = '1000155'
    GROUP BY shop_id
        ,shop_name
        ,material_code
        ,is_working_day
    )
,hz_d AS (
    SELECT shop_id
        ,shop_name
        ,material_code 
    FROM tb1_d
    GROUP BY shop_id
        ,shop_name
        ,material_code
)
--单店 单物料
,dd_d AS (
SELECT hz.shop_id
      ,hz.shop_name
      ,hz.material_code 
      ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
      ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
FROM hz_d AS hz
LEFT JOIN tb1_d AS d
    ON hz.shop_id = d.shop_id
   AND hz.material_code = d.material_code
   AND d.is_working_day = '0'
LEFT JOIN tb1_d AS g1
    ON hz.shop_id = g1.shop_id
   AND hz.material_code = g1.material_code
   AND g1.is_working_day = '1'
LEFT JOIN tb1_d AS g2
    ON hz.shop_id = g2.shop_id
   AND hz.material_code = g2.material_code
   AND g2.is_working_day = '2'
   )
--全国
,tb1_qg AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
        ,COUNT(1)
    FROM tb
    --WHERE shop_name = '金华三店'
    --WHERE material_code = '1000155'
    WHERE material_code='4040242'
    GROUP BY material_code
            ,is_working_day
    ) 
select * from tb1_qg;
--全国
,qg AS (
SELECT hz.material_code 
      ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
      ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
    ,NVL(g1.reduce_sale,g2.reduce_sale)
    ,NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)
    ,NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)
    ,NVL(d.add_order_goods,0)
    ,g1.add_order_goods as a123
    ,g2.add_order_goods as a1234
FROM (SELECT material_code 
        FROM tb1_qg
        GROUP BY material_code) hz
LEFT JOIN tb1_qg AS d
    ON hz.material_code = d.material_code
   AND d.is_working_day = '0'
LEFT JOIN tb1_qg AS g1
    ON hz.material_code = g1.material_code
   AND g1.is_working_day = '1'
LEFT JOIN tb1_qg AS g2
    ON hz.material_code = g2.material_code
   AND g2.is_working_day = '2'
where hz.material_code='4040242'
   )
select * from qg;
--单店
,tb1 AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,shop_name
        ,material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb
    --WHERE shop_name = '金华三店'
    --AND material_code = '1000155'
    GROUP BY shop_id
        ,shop_name
        ,material_code
        ,is_working_day
    )
,hz AS (
    SELECT shop_id
        ,shop_name
        ,material_code 
    FROM tb1
    GROUP BY shop_id
        ,shop_name
        ,material_code
)
--单店
,dd AS (
SELECT hz.shop_id
      ,hz.shop_name
      ,hz.material_code 
      ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
      ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
        *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
FROM hz
LEFT JOIN tb1 AS d
    ON hz.shop_id = d.shop_id
   AND hz.material_code = d.material_code
   AND d.is_working_day = '0'
LEFT JOIN tb1 AS g1
    ON hz.shop_id = g1.shop_id
   AND hz.material_code = g1.material_code
   AND g1.is_working_day = '1'
LEFT JOIN tb1 AS g2
    ON hz.shop_id = g2.shop_id
   AND hz.material_code = g2.material_code
   AND g2.is_working_day = '2'
   )
,dwl AS (
SELECT dd.shop_id
      ,dd.shop_name
      ,dd.material_code 
      ,NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_df  --低峰比例
      ,NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_gf  --高峰比例
      ,NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0) AS gdf_dh  --高低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.d_add_order_goods
            ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                * 
                (NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
            ) AS d_add_order_goods --低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.g_add_order_goods
            ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                * 
                (NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
            ) AS g_add_order_goods --高峰到货
FROM dd_d AS dd
LEFT JOIN qg_d AS qg
       ON dd.material_code = qg.material_code
)
,wlj AS (
SELECT dd.shop_id
      ,dd.shop_name
      ,dd.material_code 
      ,NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_df  --低峰比例
      ,NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_gf  --高峰比例
      ,NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0) AS gdf_dh  --高低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)=0,qg.d_add_order_goods
            ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.d_add_order_goods
                    ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                        * 
                        (NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                    ) 
            ) AS d_add_order_goods --低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)=0,qg.g_add_order_goods
            ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.g_add_order_goods
                    ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                        * 
                        (NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                    )
            ) AS g_add_order_goods --高峰到货
        ,dd.d_add_order_goods as a1,qg.g_add_order_goods as q1
FROM dd 
LEFT JOIN qg
       ON dd.material_code = qg.material_code
where shop_name='西安五十四店' 
)
select * from wlj;



SELECT wlj.shop_id
      ,wlj.shop_name
      ,wlj.material_code 
      ,IF(ROUND(wlj.d_add_order_goods,2)>ROUND(wlj.g_add_order_goods,2),ROUND(wlj.g_add_order_goods,2),ROUND(wlj.d_add_order_goods,2)
            )  AS set_low_goods_arrived --物料集低峰到货
      ,IF(ROUND(wlj.d_add_order_goods,2)<ROUND(wlj.g_add_order_goods,2),ROUND(wlj.g_add_order_goods,2),ROUND(wlj.d_add_order_goods,2)
            )  AS set_tall_goods_arrived --物料集高峰到货
      ,IF(ROUND(dwl.d_add_order_goods,2)>ROUND(dwl.g_add_order_goods,2),ROUND(dwl.g_add_order_goods,2),ROUND(dwl.d_add_order_goods,2)
      )  AS one_low_goods_arrived --单物料低峰到货
      ,IF(ROUND(dwl.d_add_order_goods,2)<ROUND(dwl.g_add_order_goods,2),ROUND(dwl.g_add_order_goods,2),ROUND(dwl.d_add_order_goods,2)
      )  AS one_tall_goods_arrived --单物料高峰到货
FROM wlj
LEFT JOIN dwl
       ON wlj.shop_id = dwl.shop_id
   AND wlj.material_code = dwl.material_code
where shop_name='西安五十四店' 
   ;
---
with table1 as (
SELECT a.shop_id
        ,a.shop_name
        ,a.material_code
        ,TO_CHAR(DATEADD(TO_DATE(a.busi_date,'yyyymmdd'),2,'dd'),'yyyymmdd') AS is_dh_ds
        ,a.busi_date,d.is_working_day
        ,SUM(IF(a.change_type = 'ADD_ORDER_GOODS',a.change_amount,0)) AS add_order_goods
        FROM alg_prd.dws_chain_scm_material_record_df AS a
        JOIN alg_prd.day_high_low_peaks AS d
        ON a.busi_date = d.date_time
        WHERE ds = '${bizdate}'
        AND a.change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE'
                            ,'SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                            ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                            ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                            ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                            ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用
                            )
        AND is_type IN ('1','2') and material_code='4040242' 
        group by a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.busi_date,d.is_working_day)
select material_code,is_working_day,sum(add_order_goods)/COUNT(1),sum(add_order_goods),COUNT(1) FROM table1 GROUP BY material_code,is_working_day;


---
select * from alg_prd.dws_chain_scm_material_record_df 
where shop_name='义乌一店' and material_code='4040242' and ds=20250507;

---
select * from alg_prd.dws_chain_scm_material_record_df 
where shop_name='义乌一店' and material_code='4040242' and ds=20250507 
    and material_replace_code='40156' and change_type='ADD_ORDER_GOODS';

----

SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount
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
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${today_14}', 'yyyymmdd')
     and shop_name='义乌一店' and a.material_code in (SELECT
        material_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N' and material_group_id='40156')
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
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'));


---
WITH replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code),
material_change_base AS
 (SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount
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
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${today_14}', 'yyyymmdd')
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
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,(a.change_amount * NVL(loss.loss_rate,1)) AS change_amount,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
    where c.material_replace_code = '40156' 
    )
select * from material_change where  shop_name='义乌一店';