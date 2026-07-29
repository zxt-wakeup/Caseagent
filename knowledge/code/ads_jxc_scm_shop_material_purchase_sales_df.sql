--odps sql 
--********************************************************************--
--创建时间:2026-01-13 14:06:12
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--odps sql 
--********************************************************************--
--创建时间:2023-08-17 14:08:59
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（推送进销存数据库每日店物料进销情况）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


set odps.sql.type.system.odps2 = true;
WITH dt_q AS (    
SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
FROM alg_prd.ads_alg_ieos_marketing_calendar_df AS c
WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
  AND REPLACE(SUBSTR(use_date,1,10),'-','') = '${bizdate}'
)
,dt_q_low AS (  --营业额
    SELECT dt_q.data_time
          ,nvl(l.store_code,0) AS store_code
          ,nvl(l.busi_type,0) AS busi_type
          ,nvl(l.income_tax,0)/1000 AS income_tax
          ,nvl(l.income_tax_all,0)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN alg_prd.ads_trd_krywm_store_bill_df AS l 
    ON dt_q.data_time = l.data_time
    AND l.ds = MAX_PT('alg_prd.ads_trd_krywm_store_bill_df')
)
,dt_q_new AS (    
SELECT dt_q.data_time
      ,dt_q.store_code
      ,l1.income_tax AS income_tax_xfc
      ,l2.income_tax AS income_tax_dhg
      ,l3.income_tax AS income_tax_bf
      ,dt_q.income_tax_all
FROM (SELECT data_time,store_code,income_tax_all FROM dt_q_low GROUP BY data_time,store_code,income_tax_all) AS dt_q
LEFT JOIN dt_q_low AS l1
  ON dt_q.data_time = l1.data_time
 AND dt_q.store_code = l1.store_code
 AND l1.busi_type = '下饭菜'
LEFT JOIN dt_q_low AS l2
  ON dt_q.data_time = l2.data_time
 AND dt_q.store_code = l2.store_code
 AND l2.busi_type = '大火锅'
LEFT JOIN dt_q_low AS l3
  ON dt_q.data_time = l3.data_time
 AND dt_q.store_code = l3.store_code
 AND l3.busi_type = '拌饭' 
)
,table_old_l AS (
SELECT COALESCE(b.pos_store_id,b1.pos_store_id) AS shop_id,a.ds
    ,SUM(forecast_qty) AS forecast_qty
    ,SUM(real_qty) AS real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM (
    select store_code,ds,forecast_qty,real_qty
    from alg_prd.ads_forecast_table_evaluation_di
    where ds = '${bizdate}'
    and model = 'final'
    union 
    select t1.store_code,t1.ds,t1.forecast_qty,t2.real_qty
    from
    (
        select pos_store_id,store_code,forecast_date as ds,forecast_qty
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = '${bizdate_1}'
        and to_char(DATE_ADD(to_date(ds,'yyyymmdd'),1),'yyyymmdd') = forecast_date
    ) t1
    left join (
        select busi_date,b.pos_id as pos_store_id,sum(table_num_in) as real_qty 
        from uds.ads_trd_second_brand_bus_report_di a 
        left join argo_2.src_yc_shop_hf b 
        on a.shop_id = b.third_party_shop
        where  a.ds>=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 7),
                                    'yyyymmdd')
        and brand_name = '焰请烤肉'
        AND b.ds = MAX_PT('argo_2.src_yc_shop_hf')
        GROUP BY busi_date,b.pos_id
    ) t2
    on t1.pos_store_id = t2.pos_store_id 
    and t1.ds = t2.busi_date
)  AS a 
left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
ON a.store_code = b.store_code
AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
left join argo_2.ads_algo_gyl_base_organization_day_df as b1
on a.store_code = b1.store_old_code
and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
JOIN alg_prd.ads_alg_ieos_marketing_calendar_df AS c
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
AND c.ds = '${bizdate}'
LEFT JOIN dt_q_new
  ON dt_q_new.store_code = a.store_code
  AND dt_q_new.data_time = a.ds
WHERE COALESCE(b.pos_store_id,b1.pos_store_id) is not null
--  a.ds = '${bizdate}'
-- AND a.model = 'final'
GROUP BY COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
        ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
        )
,table_old AS (
    SELECT a.pos_store_id AS shop_id
        ,a.store_code
        ,a.material_code
        ,b.ds
        ,if(c.category_level2 = '桌均',IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty),
            if(c.category_level2 like '%下饭菜%',income_tax_xfc,0) + 
            if(c.category_level2 like '%大火锅%',income_tax_dhg,0) +
            if(c.category_level2 like '%拌饭%',income_tax_bf,0) +
            if(c.category_level2 like '%外卖总营业额%',income_tax_all,0)
        ) AS real_qty
        -- ,CASE 
        --     WHEN category_level2 = '下饭菜' THEN income_tax_xfc
        --     WHEN category_level2 = '大火锅' THEN income_tax_dhg
        --     WHEN category_level2 = '拌饭' THEN income_tax_bf
        --     WHEN category_level2 = '外卖总营业额' THEN income_tax_all
        --     ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty) 
        -- END AS real_qty
        ,b.date_attribute
    FROM argo_2.dwd_jxc_consumables_strategy_deal_df AS a
    JOIN table_old_l AS b
    ON a.pos_store_id = b.shop_id
    join argo_2.dwd_mid_jxc_consumables_strategy_deal_df c
    on a.pos_store_id = c.pos_store_id 
    and a.material_code = c.material_code
    and c.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
    WHERE a.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
    AND b.ds = '${bizdate}'
)
,xlt AS (
    SELECT a.shop_id
      ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
      ,a.material_code
      ,a.one_table_use * b.real_qty AS sales_num
FROM argo_2.dwd_small_start_inventory_df as a
join table_old as b
on a.material_code = b.material_code    
and a.shop_id = b.shop_id
WHERE a.ds = '${bizdate}'
)
,tb_out AS (SELECT shop_id
                  ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
                  ,material_code
                  ,MAX(material_name) AS material_name
                  ,IF(change_type IN ('ADD_ORDER_GOODS'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS purchase_num
                  ,IF(change_type IN ('REDUCE_SALE'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS sales_num
                  ,GETDATE() AS etl_time
              FROM udi.ods_chain_scm_material_change_record_df AS a
                LEFT JOIN 
                    (SELECT 
                        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
                    FROM 
                        alg_prd.dwd_jxc_scm_stock_material_unit_df
                    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
                    ) b 
                ON a.material_code = b.material AND a.material_unit_code = b.material_unit
              WHERE ds = '${bizdate}'
              --AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
                AND change_time                             
                    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
              --AND shop_id = '480D739E96741771000163E32A492025'
              --AND material_code = '4733325'
              AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
              GROUP BY shop_id,material_code,change_type
              )
,tb AS (SELECT shop_id
                  ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
                  ,material_code
                  ,MAX(material_name) AS material_name
                  ,SUM(purchase_num) AS purchase_num
                  ,SUM(sales_num) AS sales_num
                  ,GETDATE() AS etl_time
        FROM tb_out
        GROUP BY shop_id,material_code)
,tb2 AS (
         SELECT  shop_id
                ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
                ,material_code
                ,MAX(material_name) AS material_name
                ,0 AS purchase_num
                ,0 AS sales_num
                ,GETDATE() AS etl_time
          FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df AS a
          WHERE ds > '${bizdate_14}'
            AND NOT EXISTS(SELECT 1
                            FROM tb
                            WHERE a.shop_id = tb.shop_id
                              AND a.material_code = tb.material_code
                            )
          GROUP BY shop_id,material_code
          )
,xj AS (
    SELECT tb2.shop_id
      ,tb2.data_time
      ,tb2.material_code
      ,tb2.material_name
      ,tb2.purchase_num
      ,tb2.sales_num 
      ,tb2.etl_time
    FROM tb2
    UNION
    SELECT tb.shop_id
        ,tb.data_time
        ,tb.material_code
        ,tb.material_name
        ,tb.purchase_num
        ,IF(NVL(xlt.sales_num,0) = 0 ,tb.sales_num,xlt.sales_num) AS sales_num
        ,tb.etl_time
    FROM tb
    LEFT JOIN xlt
        ON tb.shop_id = xlt.shop_id
    AND tb.material_code = xlt.material_code
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_shop_material_purchase_sales_df PARTITION (ds = '${bizdate}')
SELECT xj.shop_id
      ,xj.data_time
      ,xj.material_code
      ,xj.material_name
      ,b.purchase_num --昨日到货
      ,xj.sales_num 
      ,xj.etl_time
FROM xj
LEFT JOIN 
    (SELECT shop_id,material_code,data_time,SUM(purchase_num) AS purchase_num
        FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df
        WHERE ds >= '${bizdate_5}'
          AND ds <= '${bizdate}'
        GROUP BY shop_id,material_code,data_time) AS b
    ON xj.shop_id = b.shop_id
   AND xj.material_code = b.material_code
   AND xj.data_time = b.data_time
UNION
SELECT xj.shop_id
      ,NVL(TO_DATE(deliver_date,'yyyymmdd'),TO_DATE('${today}','yyyymmdd')) AS data_time
      ,xj.material_code
      ,xj.material_name
      ,xj.purchase_num 
      ,0 AS sales_num --预计到货日销售
      ,xj.etl_time
FROM xj
LEFT JOIN 
    (SELECT shop_id,material_code,MAX(deliver_date) AS deliver_date
        FROM argo_2.ads_algo_material_recommend_check_df 
        WHERE ds = '${bizdate}' || '11' 
        GROUP BY shop_id,material_code) AS b
    ON xj.shop_id = b.shop_id
   AND xj.material_code = b.material_code
;
