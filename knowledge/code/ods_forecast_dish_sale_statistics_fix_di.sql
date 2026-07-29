--@exclude_input=alg_prd.dish_click_holiday
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-10-12 16:33:10
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（菜品点击率修正数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
    SELECT NVL((SELECT new_date
            FROM alg_prd.dish_click_holiday
            WHERE ds = 19700101
            AND old_date = '${bizdate}'),'${bizdate}') AS new_date
)
,old AS ( --剔除动促的影响
    SELECT a.store_code
        ,a.dish_unicode
        --,a.sale_quantity
        ,CASE WHEN b.store_code IS NOT NULL 
                AND c.ev_ratio > 1 
                AND c.ev_ratio <= 2.5 
                THEN NVL(b.qty/c.ev_ratio,0) + IF(a.sale_quantity - b.qty > 0,a.sale_quantity - b.qty,0)
                WHEN b.store_code IS NOT NULL 
                AND c.ev_ratio > 2.5 
                THEN NVL(b.qty/2.5,0) + IF(a.sale_quantity - b.qty > 0,a.sale_quantity - b.qty,0)
        ELSE a.sale_quantity END  sale_quantity  --修正动促数量
        ,a.real_qty
        ,a.ratio 
        ,a.date_type
        ,(SELECT new_date
                FROM alg_prd.dish_click_holiday
                WHERE ds = 19700101
                AND old_date = '${bizdate}') AS version
        ,a.ds
    FROM alg_prd.ods_forecast_dish_sale_statistics_di AS a 
    LEFT JOIN (
                SELECT  store_code
                        ,area_city_id
                        ,MAX(area_city_name) AS area_city_name
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                --AND     store_type = '大陆'
                --AND     store_status_code = '0'
                GROUP BY store_code
                        ,area_city_id
            ) AS ct
    ON      a.store_code = ct.store_code
    LEFT JOIN alg_prd.dwd_urgent_history_df AS b
        ON a.store_code = b.store_code
        AND a.dish_unicode = b.dish_unicode
        AND b.ds = (SELECT new_date FROM tb)
    LEFT JOIN alg_prd.dwd_urgent_replace_ratio_df AS c
        ON b.dish_unicode = c.dish_unicode
        AND ct.area_city_id = c.area_city_id
        AND c.ds = (SELECT new_date FROM tb)
    WHERE a.ds = (SELECT new_date FROM tb)
)
,blk AS (  --店品黑名单
        SELECT split_part(txzt_text,',',1)   AS store_name  --门店名称
                  ,split_part(txzt_text,',',2,2) AS dish_unicode 
                  ,split_part(txzt_text,',',3,3) AS dish_name
                  ,split_part(txzt_text,',',4,4) AS st_time        --物料编码
                  ,split_part(txzt_text,',',5,5) AS end_time
             FROM(SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                            FROM alg_prd.src_forecast_dish_black_df
                            WHERE ds = MAX_PT('alg_prd.src_forecast_dish_black_df')))
,bl AS ( --拿到门店信息
        SELECT m.store_code
              ,blk.dish_unicode
              ,blk.st_time
              ,blk.end_time
        FROM blk
        JOIN cmdm.dim_pub_store_basic AS m
        ON blk.store_name = m.store_name
        AND m.ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,data_replace AS (
    SELECT store_code          --门店编码
           ,dish_unicode 
           ,sale_quantity
           ,real_qty     
           ,ratio
           ,ds
           ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day     --星期
        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_unicode,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di a
    WHERE ds >= '${start}'
      AND ds < '${bizdate}'
      AND NOT EXISTS(SELECT 1 --日期+门店+菜品
                    FROM bl b
                    where b.st_time <= a.ds 
                      and b.end_time >= a.ds
                      AND a.store_code = b.store_code
                      AND a.dish_unicode = b.dish_unicode   
                      )
      AND NVL(real_qty,0) > 5
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_statistics_fix_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.dish_unicode
      ,CASE WHEN b2.dish_unicode IS NULL THEN a.sale_quantity ELSE c.sale_quantity END AS sale_quantity
      ,CASE WHEN b2.dish_unicode IS NULL THEN a.real_qty ELSE c.real_qty END AS real_qty
      ,CASE WHEN b2.dish_unicode IS NULL THEN a.ratio ELSE c.ratio END AS ratio
      ,a.date_type
      ,a.version
FROM 
    old a
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag,store_code,dish_unicode 
    FROM bl b
    WHERE b.st_time <= '${bizdate}' 
      and b.end_time >= '${bizdate}'
    ) b2 
ON  a.ds = b2.flag
AND a.store_code = b2.store_code
AND a.dish_unicode = b2.dish_unicode
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code AND a.dish_unicode = c.dish_unicode
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
--WHERE a.store_code = '100644'
--  AND a.dish_unicode = '70040'
;

