--odps sql 
--********************************************************************--
--创建时间:2025-02-24 17:02:27
--创建者:杜娅丽-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  store_code
        ,store_name
FROM    cmdm.dim_pub_store_basic
WHERE   store_name IN (
            SELECT  st.store_name
            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
            JOIN    cmdm.dim_pub_store_basic AS st
            ON      a.shop_id = st.pos_store_id
            AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
            AND     a.config_id = 10062
            AND     a.dr = 'N'
        ) 
AND     ds = MAX_PT('cmdm.dim_pub_store_basic')


SELECT  store_code
        ,store_name
FROM    (
            SELECT  store_code
                    ,store_name
                    ,pos_store_id
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
        ) a
JOIN    (
            SELECT  shop_id
            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
            WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
            AND     a.config_id = 10062
            AND     a.dr = 'N'
        ) b
ON      a.pos_store_id = b.shop_id



--------门店粒度的统计
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
select
     tb.store_code,tb.store_name
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    ,SUM(ABS(c.forecast_num-a.real_qty))/SUM(real_qty) AS ddr_lq
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= '20250120'
      AND ds <= '20250223'
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
 left join (select * from forecast_data_laoqin_test) c 
    on a.store_code = c.store_code
   AND a.ds = replace(c.forecast_date,'-','')
  GROUP BY tb.store_code,tb.store_name
  ORDER BY SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) DESC
;



----日期粒度的统计
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
select
     ds
    ,count(DISTINCT a.store_code)
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS pbadcase
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS nbadcase
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS abadcase
    ,SUM(c.forecast_num)/COUNT(1) AS forecast_qty_lq
    ,SUM(IF(c.forecast_num>a.real_qty,c.forecast_num-a.real_qty,0))/SUM(real_qty) AS pdr_lq
    ,SUM(IF(c.forecast_num<a.real_qty,a.real_qty-c.forecast_num,0))/SUM(real_qty) AS ndr_lq
    ,SUM(ABS(a.real_qty-c.forecast_num))/SUM(real_qty) AS ddr_lq
    ,SUM(IF(c.forecast_num-a.real_qty>5 AND (c.forecast_num-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS pbadcase_lq
    ,SUM(IF(a.real_qty-c.forecast_num>5 AND (a.real_qty-c.forecast_num)/a.real_qty>0.2,1,0))/COUNT(1) AS nbadcase_lq
    ,SUM(IF(ABS(a.real_qty-c.forecast_num)>5 AND ABS(a.real_qty-c.forecast_num)/a.real_qty>0.2,1,0))/COUNT(1) AS abadcase_lq
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= '20250324'
      AND ds <= '20250330'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
join (select * from forecast_data_laoqin_test) c 
    on a.store_code = c.store_code
   AND a.ds = replace(c.forecast_date,'-','')
  GROUP BY ds
;


select replace('2025-01-18','-','')





select * from alg_prd.dim_date 
where date_key >= '20250401' and date_key <= '20250411'



select ds,data_time,adb_time,count(1),count(distinct store_code)
from udi.src_oss_table_dq_df
where ds >= '20250328'
group by ds,data_time,adb_time;


select adb_time,count(1),count(distinct store_code)
from udi.src_oss_table_dq_df
where ds >= '20250328'
group by adb_time;



----日期粒度的统计--新表
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
select
     a.ds
    ,count(DISTINCT a.store_code)
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS pbadcase
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS nbadcase
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS abadcase
    ,SUM(c.forecast_qty)/COUNT(1) AS forecast_qty_lq
    ,SUM(IF(c.forecast_qty>a.real_qty,c.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr_lq
    ,SUM(IF(c.forecast_qty<a.real_qty,a.real_qty-c.forecast_qty,0))/SUM(real_qty) AS ndr_lq
    ,SUM(ABS(a.real_qty-c.forecast_qty))/SUM(real_qty) AS ddr_lq
    ,SUM(IF(c.forecast_qty-a.real_qty>5 AND (c.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS pbadcase_lq
    ,SUM(IF(a.real_qty-c.forecast_qty>5 AND (a.real_qty-c.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS nbadcase_lq
    ,SUM(IF(ABS(a.real_qty-c.forecast_qty)>5 AND ABS(a.real_qty-c.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS abadcase_lq
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= '20260112'
      AND ds <= '20260125'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
join (select * from udi.src_oss_table_dq_df
        where ds >= '20260112'
          AND ds <= '20260125'
          and forecast_qty >= 0
          and forecast_qty <= 1000
) c 
    on a.store_code = c.store_code
   AND a.ds = c.ds
  GROUP BY a.ds
;



-----销量预测偏差分布
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
,px AS (
        select
            1 AS k,
            a.ds,
            a.store_code
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
            ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
            ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
            ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
            ,SUM(c.forecast_qty)/COUNT(1) AS forecast_qty_lq
            ,SUM(IF(c.forecast_qty>a.real_qty,c.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr_lq
            ,SUM(IF(c.forecast_qty<a.real_qty,a.real_qty-c.forecast_qty,0))/SUM(real_qty) AS ndr_lq
            ,SUM(ABS(a.real_qty-c.forecast_qty))/SUM(real_qty) AS ddr_lq
        FROM 
            (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= '20260112'
            AND ds <= '20260125'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) a 
        JOIN tb 
        ON a.store_code = tb.store_code
        join (select * from udi.src_oss_table_dq_df
                where ds >= '20260112'
                AND ds <= '20260125'
                and forecast_qty >= 0
                and forecast_qty <= 1000
        ) c 
            on a.store_code = c.store_code
        AND a.ds = c.ds
        GROUP BY a.ds,
            a.store_code
)
,pk_c AS (
    SELECT ds,store_code
      ,(SELECT COUNT(1) FROM px) AS cnt
      ,ddr
      ,row_number() OVER (PARTITION BY k ORDER BY ddr ASC) AS rn
      ,ddr_lq
      ,row_number() OVER (PARTITION BY k ORDER BY ddr_lq ASC) AS rn1
    FROM px
)
,final_n as (
SELECT cnt
      ,AVG(IF(rn>0 AND rn<=(cnt/10)*1,ddr,NULL)) AS "算法均分_10"
      ,AVG(IF(rn>(cnt/10)*1 AND rn<=(cnt/10)*2,ddr,NULL)) AS "算法均分_20"
      ,AVG(IF(rn>(cnt/10)*2 AND rn<=(cnt/10)*3,ddr,NULL)) AS "算法均分_30"
      ,AVG(IF(rn>(cnt/10)*3 AND rn<=(cnt/10)*4,ddr,NULL)) AS "算法均分_40"
      ,AVG(IF(rn>(cnt/10)*4 AND rn<=(cnt/10)*5,ddr,NULL)) AS "算法均分_50"
      ,AVG(IF(rn>(cnt/10)*5 AND rn<=(cnt/10)*6,ddr,NULL)) AS "算法均分_60"
      ,AVG(IF(rn>(cnt/10)*6 AND rn<=(cnt/10)*7,ddr,NULL)) AS "算法均分_70"
      ,AVG(IF(rn>(cnt/10)*7 AND rn<=(cnt/10)*8,ddr,NULL)) AS "算法均分_80"
      ,AVG(IF(rn>(cnt/10)*8 AND rn<=(cnt/10)*9,ddr,NULL)) AS "算法均分_90"
      ,AVG(IF(rn>(cnt/10)*9 AND rn<=(cnt/10)*10,ddr,NULL)) AS "算法均分_100"
      ,AVG(IF(rn1>0 AND rn1<=(cnt/10)*1,ddr_lq,NULL)) AS "劳勤均分_10"
      ,AVG(IF(rn1>(cnt/10)*1 AND rn1<=(cnt/10)*2,ddr_lq,NULL)) AS "劳勤均分_20"
      ,AVG(IF(rn1>(cnt/10)*2 AND rn1<=(cnt/10)*3,ddr_lq,NULL)) AS "劳勤均分_30"
      ,AVG(IF(rn1>(cnt/10)*3 AND rn1<=(cnt/10)*4,ddr_lq,NULL)) AS "劳勤均分_40"
      ,AVG(IF(rn1>(cnt/10)*4 AND rn1<=(cnt/10)*5,ddr_lq,NULL)) AS "劳勤均分_50"
      ,AVG(IF(rn1>(cnt/10)*5 AND rn1<=(cnt/10)*6,ddr_lq,NULL)) AS "劳勤均分_60"
      ,AVG(IF(rn1>(cnt/10)*6 AND rn1<=(cnt/10)*7,ddr_lq,NULL)) AS "劳勤均分_70"
      ,AVG(IF(rn1>(cnt/10)*7 AND rn1<=(cnt/10)*8,ddr_lq,NULL)) AS "劳勤均分_80"
      ,AVG(IF(rn1>(cnt/10)*8 AND rn1<=(cnt/10)*9,ddr_lq,NULL)) AS "劳勤均分_90"
      ,AVG(IF(rn1>(cnt/10)*9 AND rn1<=(cnt/10)*10,ddr_lq,NULL)) AS "劳勤均分_100"
FROM pk_c
GROUP BY cnt
)
select 
'自研' as "来源"
,cnt as "店日数量"
,算法均分_10 as "1分位"
,算法均分_20 as "2分位"
,算法均分_30 as "3分位"
,算法均分_40 as "4分位"
,算法均分_50 as "5分位"
,算法均分_60 as "6分位"
,算法均分_70 as "7分位"
,算法均分_80 as "8分位"
,算法均分_90 as "9分位"
,算法均分_100 as "10分位"
from final_n
UNION ALL 
select 
'劳勤' as "来源"
,cnt as "店日数量"
,劳勤均分_10 as "1分位"
,劳勤均分_20 as "2分位"
,劳勤均分_30 as "3分位"
,劳勤均分_40 as "4分位"
,劳勤均分_50 as "5分位"
,劳勤均分_60 as "6分位"
,劳勤均分_70 as "7分位"
,劳勤均分_80 as "8分位"
,劳勤均分_90 as "9分位"
,劳勤均分_100 as "10分位"
from final_n
;


--偏差分布
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
,px AS (
        select
            a.ds,
            1 AS k,
            a.store_code
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
            ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
            ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
            ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
            ,SUM(c.forecast_qty)/COUNT(1) AS forecast_qty_lq
            ,SUM(IF(c.forecast_qty>a.real_qty,c.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr_lq
            ,SUM(IF(c.forecast_qty<a.real_qty,a.real_qty-c.forecast_qty,0))/SUM(real_qty) AS ndr_lq
            ,SUM(ABS(a.real_qty-c.forecast_qty))/SUM(real_qty) AS ddr_lq
        FROM 
            (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= '20260112'
            AND ds <= '20260125'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) a 
        JOIN tb 
        ON a.store_code = tb.store_code
        join (select * from udi.src_oss_table_dq_df
                where ds >= '20260112'
                AND ds <= '20260125'
                and forecast_qty >= 0
                and forecast_qty <= 1000
        ) c 
            on a.store_code = c.store_code
        AND a.ds = c.ds
        GROUP BY a.ds,
            a.store_code
)
,pk_c AS (
    SELECT ds,store_code
      ,(SELECT COUNT(1) FROM px) AS cnt
      ,ddr
      ,row_number() OVER (PARTITION BY k ORDER BY ddr DESC) AS rn
      ,ddr_lq
      ,row_number() OVER (PARTITION BY k ORDER BY ddr_lq DESC) AS rn1
    FROM px
)
,final_n as (
SELECT cnt
      ,COUNT(IF(ddr>0 AND ddr<=0.05,1,NULL)) AS "算法偏差率_5"
      ,COUNT(IF(ddr>0.05 AND ddr<=0.1,1,NULL)) AS "算法偏差率_10"
      ,COUNT(IF(ddr>0.1 AND ddr<=0.15,1,NULL)) AS "算法偏差率_15"
      ,COUNT(IF(ddr>0.15 AND ddr<=0.2,1,NULL)) AS "算法偏差率_20"
      ,COUNT(IF(ddr>0.20 AND ddr<=0.25,1,NULL)) AS "算法偏差率_25"
      ,COUNT(IF(ddr>0.25 AND ddr<=0.3,1,NULL)) AS "算法偏差率_30"
      ,COUNT(IF(ddr>0.30 AND ddr<=0.35,1,NULL)) AS "算法偏差率_35"
      ,COUNT(IF(ddr>0.35 AND ddr<=0.4,1,NULL)) AS "算法偏差率_40"
      ,COUNT(IF(ddr>0.4 AND ddr<=0.45,1,NULL)) AS "算法偏差率_45"
      ,COUNT(IF(ddr>0.45,1,NULL)) AS "算法偏差率_45+"
      ,COUNT(IF(ddr_lq>0 AND ddr_lq<=0.05,1,NULL)) AS "劳勤偏差率_5"
      ,COUNT(IF(ddr_lq>0.05 AND ddr_lq<=0.1,1,NULL)) AS "劳勤偏差率_10"
      ,COUNT(IF(ddr_lq>0.1 AND ddr_lq<=0.15,1,NULL)) AS "劳勤偏差率_15"
      ,COUNT(IF(ddr_lq>0.15 AND ddr_lq<=0.2,1,NULL)) AS "劳勤偏差率_20"
      ,COUNT(IF(ddr_lq>0.20 AND ddr_lq<=0.25,1,NULL)) AS "劳勤偏差率_25"
      ,COUNT(IF(ddr_lq>0.25 AND ddr_lq<=0.3,1,NULL)) AS "劳勤偏差率_30"
      ,COUNT(IF(ddr_lq>0.30 AND ddr_lq<=0.35,1,NULL)) AS "劳勤偏差率_35"
      ,COUNT(IF(ddr_lq>0.35 AND ddr_lq<=0.4,1,NULL)) AS "劳勤偏差率_40"
      ,COUNT(IF(ddr_lq>0.4 AND ddr_lq<=0.45,1,NULL)) AS "劳勤偏差率_45"
      ,COUNT(IF(ddr_lq>0.45,1,NULL)) AS "劳勤偏差率_45+"
FROM pk_c
GROUP BY cnt
)
select 
'自研' as "来源"
,cnt as "店日数量"
,算法偏差率_5/cnt as "偏差率_5"
,算法偏差率_10/cnt as "偏差率_10"
,算法偏差率_15/cnt as "偏差率_15"
,算法偏差率_20/cnt as "偏差率_20"
,算法偏差率_25/cnt as "偏差率_25"
,算法偏差率_30/cnt as "偏差率_30"
,算法偏差率_35/cnt as "偏差率_35"
,算法偏差率_40/cnt as "偏差率_40"
,算法偏差率_45/cnt as "偏差率_45"
,`算法偏差率_45+`/cnt as "偏差率_45+"
from final_n
UNION ALL 
select 
'劳勤' as "来源"
,cnt as "店日数量"
,劳勤偏差率_5/cnt as "偏差率_5"
,劳勤偏差率_10/cnt as "偏差率_10"
,劳勤偏差率_15/cnt as "偏差率_15"
,劳勤偏差率_20/cnt as "偏差率_20"
,劳勤偏差率_25/cnt as "偏差率_25"
,劳勤偏差率_30/cnt as "偏差率_30"
,劳勤偏差率_35/cnt as "偏差率_35"
,劳勤偏差率_40/cnt as "偏差率_40"
,劳勤偏差率_45/cnt as "偏差率_45"
,`劳勤偏差率_45+`/cnt as "偏差率_45+"
from final_n
;

















-------门店粒度的分布，整体看一周内数据，门店层面偏差区间分布比例关系
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
,px AS (
        select
            1 AS k,
            a.store_code
            ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
            ,SUM(a.real_qty)/COUNT(1) AS real_qty
            ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
            ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
            ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
            ,SUM(c.forecast_qty)/COUNT(1) AS forecast_qty_lq
            ,SUM(IF(c.forecast_qty>a.real_qty,c.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr_lq
            ,SUM(IF(c.forecast_qty<a.real_qty,a.real_qty-c.forecast_qty,0))/SUM(real_qty) AS ndr_lq
            ,SUM(ABS(a.real_qty-c.forecast_qty))/SUM(real_qty) AS ddr_lq
        FROM 
            (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= '20250915'
            AND ds <= '20250921'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) a 
        JOIN tb 
        ON a.store_code = tb.store_code
        join (select * from udi.src_oss_table_dq_df
                where ds >= '20250915'
                AND ds <= '20250921'
                and forecast_qty >= 0
        ) c 
            on a.store_code = c.store_code
        AND a.ds = c.ds
        GROUP BY a.store_code
)
,pk_c AS (
    SELECT store_code
      ,(SELECT COUNT(1) FROM px) AS cnt
      ,ddr
      ,row_number() OVER (PARTITION BY k ORDER BY ddr DESC) AS rn
      ,ddr_lq
      ,row_number() OVER (PARTITION BY k ORDER BY ddr_lq DESC) AS rn1
    FROM px
)
,final_n as (
SELECT cnt
      ,COUNT(IF(ddr>0 AND ddr<=0.03,1,NULL)) AS "算法偏差率_3"
      ,COUNT(IF(ddr>0.03 AND ddr<=0.05,1,NULL)) AS "算法偏差率_5"
      ,COUNT(IF(ddr>0.05 AND ddr<=0.1,1,NULL)) AS "算法偏差率_10"
      ,COUNT(IF(ddr>0.1 AND ddr<=0.15,1,NULL)) AS "算法偏差率_15"
      ,COUNT(IF(ddr>0.15 AND ddr<=0.2,1,NULL)) AS "算法偏差率_20"
      ,COUNT(IF(ddr>0.20 AND ddr<=0.25,1,NULL)) AS "算法偏差率_25"
      ,COUNT(IF(ddr>0.25 AND ddr<=0.3,1,NULL)) AS "算法偏差率_30"
      ,COUNT(IF(ddr>0.30 AND ddr<=0.35,1,NULL)) AS "算法偏差率_35"
      ,COUNT(IF(ddr>0.35 AND ddr<=0.4,1,NULL)) AS "算法偏差率_40"
      ,COUNT(IF(ddr>0.4 AND ddr<=0.45,1,NULL)) AS "算法偏差率_45"
      ,COUNT(IF(ddr>0.45,1,NULL)) AS "算法偏差率_45+"
      ,COUNT(IF(ddr_lq>0 AND ddr_lq<=0.03,1,NULL)) AS "劳勤偏差率_3"
      ,COUNT(IF(ddr_lq>0.03 AND ddr_lq<=0.05,1,NULL)) AS "劳勤偏差率_5"
      ,COUNT(IF(ddr_lq>0.05 AND ddr_lq<=0.1,1,NULL)) AS "劳勤偏差率_10"
      ,COUNT(IF(ddr_lq>0.1 AND ddr_lq<=0.15,1,NULL)) AS "劳勤偏差率_15"
      ,COUNT(IF(ddr_lq>0.15 AND ddr_lq<=0.2,1,NULL)) AS "劳勤偏差率_20"
      ,COUNT(IF(ddr_lq>0.20 AND ddr_lq<=0.25,1,NULL)) AS "劳勤偏差率_25"
      ,COUNT(IF(ddr_lq>0.25 AND ddr_lq<=0.3,1,NULL)) AS "劳勤偏差率_30"
      ,COUNT(IF(ddr_lq>0.30 AND ddr_lq<=0.35,1,NULL)) AS "劳勤偏差率_35"
      ,COUNT(IF(ddr_lq>0.35 AND ddr_lq<=0.4,1,NULL)) AS "劳勤偏差率_40"
      ,COUNT(IF(ddr_lq>0.4 AND ddr_lq<=0.45,1,NULL)) AS "劳勤偏差率_45"
      ,COUNT(IF(ddr_lq>0.45,1,NULL)) AS "劳勤偏差率_45+"
FROM pk_c
GROUP BY cnt
)
select 
'自研' as "来源"
,cnt as "店数量"
,算法偏差率_3/cnt as "偏差率_3"
,算法偏差率_5/cnt as "偏差率_5"
,算法偏差率_10/cnt as "偏差率_10"
,算法偏差率_15/cnt as "偏差率_15"
,算法偏差率_20/cnt as "偏差率_20"
,算法偏差率_25/cnt as "偏差率_25"
,算法偏差率_30/cnt as "偏差率_30"
,算法偏差率_35/cnt as "偏差率_35"
,算法偏差率_40/cnt as "偏差率_40"
,算法偏差率_45/cnt as "偏差率_45"
,`算法偏差率_45+`/cnt as "偏差率_45+"
from final_n
UNION ALL 
select 
'劳勤' as "来源"
,cnt as "店数量"
,劳勤偏差率_3/cnt as "偏差率_3"
,劳勤偏差率_5/cnt as "偏差率_5"
,劳勤偏差率_10/cnt as "偏差率_10"
,劳勤偏差率_15/cnt as "偏差率_15"
,劳勤偏差率_20/cnt as "偏差率_20"
,劳勤偏差率_25/cnt as "偏差率_25"
,劳勤偏差率_30/cnt as "偏差率_30"
,劳勤偏差率_35/cnt as "偏差率_35"
,劳勤偏差率_40/cnt as "偏差率_40"
,劳勤偏差率_45/cnt as "偏差率_45"
,`劳勤偏差率_45+`/cnt as "偏差率_45+"
from final_n
;











---核查
select version,status,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds='${today}'
GROUP BY version,status;

select status,count(1) from alg_prd.ads_algo_material_recommend_check_df
where ds='${todayhh}' group by status ;




=======日历信息计算
select calendar_year,
quarter_of_year,
month_of_year,
month_of_year_name,count(1)
from alg_prd.dim_date
group by calendar_year,
quarter_of_year,
month_of_year,
month_of_year_name;

select * from alg_prd.dim_date limit 10;


select date_key
,day_of_week
,day_of_week_name
,is_working_day
,is_weekend
,is_holiday
,is_solar_term
,solar_term_name
,holiday_type
,other_holiday_type
,holiday_tag
,other_holiday_tag
from alg_prd.dim_date
where date_key >= 20230101
;



select * 
from alg_prd_dev.dim_date_event;




=====节假日系数
select data_time
,is_holiday_all
,is_calendar_type
,is_calendar_type_name
,is_calendar_day
,is_calendar_period
,AVG(forecast_qty)
,AVG(real_qty)
,AVG(gf_real_qty)
,AVG(df_real_qty)
,AVG(forecast_qty)/AVG(real_qty)
,sum(forecast_qty)/sum(real_qty)
from alg_prd.dws_forecast_table_holiday_di
where ds >= 20230101
group by data_time
,is_holiday_all
,is_calendar_type
,is_calendar_type_name
,is_calendar_day
,is_calendar_period
;





======五一效果与历史对比
WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
select
     a.ds
    ,count(DISTINCT a.store_code)
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS pbadcase
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS nbadcase
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS abadcase
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ((ds >= '20250426'
      AND ds <= '20250511') 
      or (ds >= '20240427'
      AND ds <= '20240512'))
    AND calc_date_t = 1
    AND model_name = 'holiday'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY a.ds
;



select pos_store_id,store_name,longitude,latitude from cmdm.dim_pub_store_basic where ds=max_pt('cmdm.dim_pub_store_basic')
    and store_status_code = 0 and store_type = '大陆'
;


select actors,name,city_name,show_time,show_status,venue 
from alg_prd.ods_algo_showinfo_df
where ds = '20250608'
group by actors,name,city_name,show_time,show_status,venue
;





select *
from alg_prd.dwd_forecast_dish_sale_data_di 
where ds = '20250816'
and type='dish'
and store_code='101936' and material_code='4003280'
;



SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
WHERE ds > '20250811'
AND ds <= '20250820'
AND model = 'final' and store_code='101936' and dish_code='10020051'
;





SELECT ds,store_code,material_code,dish_unicode,materia_relate_id 
    FROM alg_prd_dev.dwd_material_relate_priority_df
WHERE ds >= '2025081610' and ds <= '2025081619'
and store_code = '101936'
and dish_unicode in ('41052','41051')
AND rn = 1;



WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)

select store_code,bom_relate_id,dish_code
from d_bom
where store_code = '101936' and dish_code='10020051'



---优先级计算
SELECT store_code,material_code,dish_unicode,materia_relate_id 
    FROM alg_prd.dwd_material_relate_priority_df
WHERE ds = '20250816'
and material_code='4003280'
and store_code = '101936'
AND rn = 1




SELECT 
    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
    ,priority
FROM 
    udi.src_aidish_pro_bom_stock_consume_df 
WHERE 
    ds = '20250816' AND status = 'Y' AND dr ='N'
    and bom_relate_id = 'C2705955F00000008E00000000357003'



select *
from alg_prd_dev.dwd_forecast_dish_sale_data_di 
where ds >= '2025082010' and ds <= '2025082017'
and store_code = '101936' and material_code='4003280'








------20251113 演唱会
select *
from alg_prd.ods_algo_showinfo_df
where ds = 20251111








-----badcase 门店分布统计


WITH tb AS (
    SELECT  store_code
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) a
    JOIN    (
                SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                WHERE   a.ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     a.config_id = 10062
                AND     a.dr = 'N'
            ) b
    ON      a.pos_store_id = b.shop_id
)
,ri_dian_bad AS (select
     a.ds
    ,a.store_code
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0)) AS abadcase
    FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= '20250701'
      AND ds <= '20251225'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY a.ds,a.store_code
)

SELECT store_code,sum(abadcase),count(1)
FROM ri_dian_bad
group by store_code


;





with table1 as (
select store_code,sum(real_qty) as real_qty,sum(forecast_qty) as forecast_qty,adb_time,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=20250701
and model = 'final'
and adb_time<'${today}'
and real_qty<>0
GROUP BY store_code,adb_time,ds

)
,store as (
select store_code,store_old_code,store_name,pos_store_id from argo_2.ads_algo_gyl_base_organization_day_df
where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df'))
,table2 as (
select t1.store_code,real_qty,adb_time,forecast_qty,
nvl(a.store_name,b.store_name) as store_name,
nvl(a.pos_store_id,b.pos_store_id) as pos_store_id
from table1 t1
left join store a
on t1.store_code=a.store_code
left join store b
on t1.store_code=b.store_old_code
)
,open_store as (
    select pos_store_id from 
    alg_prd.ads_openstore_material_df
    where ds = MAX_PT('alg_prd.ads_openstore_material_df')
    GROUP BY pos_store_id
)
,table3 as (
select pos_store_id,store_name,adb_time,real_qty,forecast_qty from table2
where pos_store_id in (select pos_store_id from open_store)
)
,bdc as (
SELECT 
    pos_store_id,
    store_name,
    adb_time,
    real_qty,
    forecast_qty,
    CASE 
        WHEN ABS(forecast_qty - real_qty) / real_qty > 0.2 
             AND ABS(forecast_qty - real_qty) > 5 
        THEN 1 
        ELSE 0 
    END AS flag
FROM table3
WHERE real_qty IS NOT NULL 
  AND forecast_qty IS NOT NULL  
ORDER BY pos_store_id, adb_time
)

    SELECT 
        store_name,
        SUM(flag) AS badcase_num
    FROM bdc
    GROUP BY store_name