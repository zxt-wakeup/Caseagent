--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-09-25 15:06:06
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（统计学计算菜品点击率）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--今日工作日明日工作日
--今日工作日明日节假日
--今日节假日明日节假日
--今日节假日明日节假日

WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date  UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date
    )
,jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
        FROM cmdm.dim_date_ya
        WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
          AND replace(substr(date_time,1,10),'-','') NOT IN ('20231023','20231101')
          )
,fd AS (
        SELECT forecast_date
            ,CASE 
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 1 --今日工作日明日工作日
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 2 --今日工作日明日节假日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 3 --今日节假日明日工作日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 4 --今日节假日明日节假日
            ELSE NULL END AS date_type
        FROM t_date AS a)
,dish AS (SELECT store_code,dish_unicode
            FROM cmdm.dim_itm_dish
            WHERE ds = MAX_PT('cmdm.dim_itm_dish')
            AND is_delete = 'N' 
            AND is_sale = 'Y'
            --AND dish_unicode in ('1004363','1004364')
            --AND store_code = '113966'
            GROUP BY store_code,dish_unicode)
,st AS (--门店
        SELECT store_code 
              ,dish_unicode
              ,date_type
              ,SUM(sale_quantity) AS dish_qty
              ,SUM(IF(NVL(sale_quantity,0) = 0,0,real_qty)) AS table_qty
        FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
        WHERE ds >= '${bizdate_21}'
        --AND store_code = '100644'
        AND EXISTS(SELECT 1 FROM dish WHERE a.store_code = dish.store_code AND a.dish_unicode = dish.dish_unicode)
        GROUP BY store_code,dish_unicode,date_type )
,dc AS (--大仓合计
        SELECT a.area
            ,dish_unicode
            ,date_type
            ,SUM(dish_qty) AS dish_qty
            ,SUM(table_qty) AS table_qty
        FROM udi.ods_chain_scm_white_shop_list_receive_df AS a
        LEFT JOIN(
                SELECT store_code,pos_store_id AS shop_id,store_name
                FROM cmdm.dim_pub_store_basic_lite 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            ) AS conn
        ON conn.shop_id = a.shop_id
        LEFT JOIN (SELECT store_code --门店
                        ,dish_unicode
                        ,date_type
                        ,dish_qty
                        ,table_qty
                    FROM st) AS c
                ON c.store_code = conn.store_code
        WHERE a.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        GROUP BY a.area
            ,dish_unicode
            ,date_type)
,dcst AS (--大仓按门店拆分
        SELECT a.area
              ,a.dish_unicode
              ,a.date_type
              ,a.dish_qty
              ,a.table_qty
              ,conn.store_code
              ,c.table_qty/a.table_qty AS st_ro
        FROM dc AS a
        JOIN udi.ods_chain_scm_white_shop_list_receive_df AS aa
          ON a.area = aa.area
         AND aa.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        JOIN(
                SELECT store_code,pos_store_id AS shop_id,store_name
                FROM cmdm.dim_pub_store_basic_lite 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            ) AS conn
        ON conn.shop_id = aa.shop_id
        JOIN (SELECT store_code --门店
                        ,dish_unicode
                        ,date_type
                        ,dish_qty
                        ,table_qty
                    FROM st) AS c
                 ON c.store_code = conn.store_code
                AND c.dish_unicode = a.dish_unicode
                AND c.date_type = a.date_type
        --WHERE conn.store_code IN ('100644','101139','101737')
)
,dish_tp AS ( --酒水分类
        SELECT dish_unicode
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT('cmdm.dim_itm_dish')
        AND is_delete = 'N' 
        AND is_sale = 'Y'
        AND dish_type_parent_code IN ('13','3360')
        GROUP BY dish_unicode)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_ratio_statistics_di PARTITION (ds = '${bizdate}')
SELECT a.forecast_date
      ,a.date_type
      ,st.store_code
      ,st.dish_unicode
      ,(NVL(st.dish_qty,0) * 5 + NVL(dcst.dish_qty,0) * dcst.st_ro) 
        /
       (NVL(st.table_qty,0) * 5 + NVL(dcst.table_qty,0) * dcst.st_ro)
       AS fit_ro
      ,'门店点击率:' || ROUND(NVL(st.dish_qty,0)/st.table_qty,6) --门店点击率
       || '大仓点击率:' ||ROUND(NVL(dcst.dish_qty,0)/dcst.table_qty,6) --大仓点击率
       || '门店菜品:' ||st.dish_qty      --门店菜品
       || '门店桌数:' ||st.table_qty     --门店桌数
       || '大仓菜品:' ||dcst.dish_qty    --大仓菜品
       || '大仓桌数:' ||dcst.table_qty   --大仓桌数
       || '门店大仓占比系数:' ||ROUND(dcst.st_ro,6)       --门店大仓占比系数
       || '所属大仓:' || dcst.area
      AS version
FROM fd AS a
JOIN st
  ON a.date_type = st.date_type
LEFT JOIN dcst
  ON st.date_type = dcst.date_type
 AND st.store_code = dcst.store_code
 AND st.dish_unicode = dcst.dish_unicode
WHERE st.dish_unicode NOT IN (SELECT dish_unicode FROM dish_tp)
--WHERE st.store_code = '109151'
--  AND st.dish_unicode IN ('41051','41052')
;

-------酒水
WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date  UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date
    )
,jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
        FROM cmdm.dim_date_ya
        WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
          AND replace(substr(date_time,1,10),'-','') NOT IN ('20231023','20231101')
          )
,fd AS (
        SELECT forecast_date
            ,CASE 
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 1 --今日工作日明日工作日
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 2 --今日工作日明日节假日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 3 --今日节假日明日工作日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 4 --今日节假日明日节假日
            ELSE NULL END AS date_type
        FROM t_date AS a)
,dish AS (SELECT store_code,dish_unicode
            FROM cmdm.dim_itm_dish
            WHERE ds = MAX_PT('cmdm.dim_itm_dish')
            AND is_delete = 'N' 
            AND is_sale = 'Y'
            --AND dish_unicode in ('1004363','1004364')
            --AND store_code = '113966'
            GROUP BY store_code,dish_unicode)
,st AS (--门店
        SELECT store_code 
              ,dish_unicode
              ,date_type
              ,SUM(sale_quantity) AS dish_qty
              ,SUM(IF(NVL(sale_quantity,0) = 0,0,real_qty)) AS table_qty
        FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
        WHERE ds >= '${bizdate_14}'
        --AND store_code = '100644'
        AND EXISTS(SELECT 1 FROM dish WHERE a.store_code = dish.store_code AND a.dish_unicode = dish.dish_unicode)
        GROUP BY store_code,dish_unicode,date_type )
,dc AS (--大仓合计
        SELECT a.area
            ,dish_unicode
            ,date_type
            ,SUM(dish_qty) AS dish_qty
            ,SUM(table_qty) AS table_qty
        FROM udi.ods_chain_scm_white_shop_list_receive_df AS a
        LEFT JOIN(
                SELECT store_code,pos_store_id AS shop_id,store_name
                FROM cmdm.dim_pub_store_basic_lite 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            ) AS conn
        ON conn.shop_id = a.shop_id
        LEFT JOIN (SELECT store_code --门店
                        ,dish_unicode
                        ,date_type
                        ,dish_qty
                        ,table_qty
                    FROM st) AS c
                ON c.store_code = conn.store_code
        WHERE a.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        GROUP BY a.area
            ,dish_unicode
            ,date_type)
,dcst AS (--大仓按门店拆分
        SELECT a.area
              ,a.dish_unicode
              ,a.date_type
              ,a.dish_qty
              ,a.table_qty
              ,conn.store_code
              ,c.table_qty/a.table_qty AS st_ro
        FROM dc AS a
        JOIN udi.ods_chain_scm_white_shop_list_receive_df AS aa
          ON a.area = aa.area
         AND aa.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        JOIN(
                SELECT store_code,pos_store_id AS shop_id,store_name
                FROM cmdm.dim_pub_store_basic_lite 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            ) AS conn
        ON conn.shop_id = aa.shop_id
        JOIN (SELECT store_code --门店
                        ,dish_unicode
                        ,date_type
                        ,dish_qty
                        ,table_qty
                    FROM st) AS c
                 ON c.store_code = conn.store_code
                AND c.dish_unicode = a.dish_unicode
                AND c.date_type = a.date_type
        --WHERE conn.store_code IN ('100644','101139','101737')
)
,dish_tp AS ( --酒水分类
        SELECT dish_unicode
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT('cmdm.dim_itm_dish')
        AND is_delete = 'N' 
        AND is_sale = 'Y'
        AND dish_type_parent_code IN ('13','3360')
        GROUP BY dish_unicode)
,yy_tp AS (SELECT dish_unicode
    FROM alg_prd.ods_forecast_dish_sale_ratio_statistics_di 
    WHERE ds = '${bizdate}'
    GROUP BY dish_unicode
)
INSERT INTO TABLE alg_prd.ods_forecast_dish_sale_ratio_statistics_di PARTITION (ds = '${bizdate}')
SELECT a.forecast_date
      ,a.date_type
      ,st.store_code
      ,st.dish_unicode
      ,(NVL(st.dish_qty,0) * 5 + NVL(dcst.dish_qty,0) * dcst.st_ro) 
        /
       (NVL(st.table_qty,0) * 5 + NVL(dcst.table_qty,0) * dcst.st_ro)
       AS fit_ro
      ,'门店点击率:' || ROUND(NVL(st.dish_qty,0)/st.table_qty,6) --门店点击率
       || '大仓点击率:' ||ROUND(NVL(dcst.dish_qty,0)/dcst.table_qty,6) --大仓点击率
       || '门店菜品:' ||st.dish_qty      --门店菜品
       || '门店桌数:' ||st.table_qty     --门店桌数
       || '大仓菜品:' ||dcst.dish_qty    --大仓菜品
       || '大仓桌数:' ||dcst.table_qty   --大仓桌数
       || '门店大仓占比系数:' ||ROUND(dcst.st_ro,6)       --门店大仓占比系数
       || '所属大仓:' || dcst.area
      AS version
FROM fd AS a
JOIN st
  ON a.date_type = st.date_type
LEFT JOIN dcst
  ON st.date_type = dcst.date_type
 AND st.store_code = dcst.store_code
 AND st.dish_unicode = dcst.dish_unicode
WHERE st.dish_unicode IN (SELECT dish_unicode FROM dish_tp)
  AND st.dish_unicode NOT IN (SELECT dish_unicode FROM yy_tp)
--WHERE st.store_code = '109151'
--  AND st.dish_unicode IN ('41051','41052')
;
