---分城市和日期查看偏差
WITH tb AS (
    SELECT  store_code
            ,city_name
            ,store_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,city_name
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
     a.ds,
     tb.city_name,
     tb.store_name,
    count(DISTINCT a.store_code)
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
    WHERE ds >= '20250630'
      AND ds <= '20250706'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
join (select * from udi.src_oss_table_dq_df
        where ds >= '20250630'
          AND ds <= '20250706'
) c 
    on a.store_code = c.store_code
   AND a.ds = c.ds
GROUP BY a.ds,
     tb.city_name,
     tb.store_name
;
---原始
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
    -- a.ds,
    count(DISTINCT a.store_code)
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
    WHERE ds >= '20250630'
      AND ds <= '20250706'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
join (select * from udi.src_oss_table_dq_df
        where ds >= '20250630'
          AND ds <= '20250706'
) c 
    on a.store_code = c.store_code
   AND a.ds = c.ds
;


--算法预测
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
            WHERE ds >= '20250630'
            AND ds <= '20250706'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) a 
        JOIN tb 
        ON a.store_code = tb.store_code
        join (select * from udi.src_oss_table_dq_df
                where ds >= '20250630'
                AND ds <= '20250706'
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
;


--分位数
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
            WHERE ds >= '20250630'
            AND ds <= '20250706'
            AND calc_date_t = 1
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) a 
        JOIN tb 
        ON a.store_code = tb.store_code
        join (select * from udi.src_oss_table_dq_df
                where ds >= '20250630'
                AND ds <= '20250706'
        ) c 
            on a.store_code = c.store_code
        AND a.ds = c.ds
        GROUP BY a.ds,
            a.store_code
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
SELECT cnt
      ,COUNT(IF(ddr>0 AND ddr<=0.05,1,NULL)) AS "算法百分位_5"
      ,COUNT(IF(ddr>0.05 AND ddr<=0.1,1,NULL)) AS "算法百分位_10"
      ,COUNT(IF(ddr>0.1 AND ddr<=0.15,1,NULL)) AS "算法百分位_15"
      ,COUNT(IF(ddr>0.15 AND ddr<=0.2,1,NULL)) AS "算法百分位_20"
      ,COUNT(IF(ddr>0.20 AND ddr<=0.25,1,NULL)) AS "算法百分位_25"
      ,COUNT(IF(ddr>0.25 AND ddr<=0.3,1,NULL)) AS "算法百分位_30"
      ,COUNT(IF(ddr>0.30 AND ddr<=0.35,1,NULL)) AS "算法百分位_35"
      ,COUNT(IF(ddr>0.35 AND ddr<=0.4,1,NULL)) AS "算法百分位_40"
      ,COUNT(IF(ddr>0.4 AND ddr<=0.45,1,NULL)) AS "算法百分位_45"
      ,COUNT(IF(ddr>0.45,1,NULL)) AS "算法百分位_45+"
      ,COUNT(IF(ddr_lq>0 AND ddr_lq<=0.05,1,NULL)) AS "劳勤百分位_5"
      ,COUNT(IF(ddr_lq>0.05 AND ddr_lq<=0.1,1,NULL)) AS "劳勤百分位_10"
      ,COUNT(IF(ddr_lq>0.1 AND ddr_lq<=0.15,1,NULL)) AS "劳勤百分位_15"
      ,COUNT(IF(ddr_lq>0.15 AND ddr_lq<=0.2,1,NULL)) AS "劳勤百分位_20"
      ,COUNT(IF(ddr_lq>0.20 AND ddr_lq<=0.25,1,NULL)) AS "劳勤百分位_25"
      ,COUNT(IF(ddr_lq>0.25 AND ddr_lq<=0.3,1,NULL)) AS "劳勤百分位_30"
      ,COUNT(IF(ddr_lq>0.30 AND ddr_lq<=0.35,1,NULL)) AS "劳勤百分位_35"
      ,COUNT(IF(ddr_lq>0.35 AND ddr_lq<=0.4,1,NULL)) AS "劳勤百分位_40"
      ,COUNT(IF(ddr_lq>0.4 AND ddr_lq<=0.45,1,NULL)) AS "劳勤百分位_45"
      ,COUNT(IF(ddr_lq>0.45,1,NULL)) AS "劳勤百分位_45+"
FROM pk_c
GROUP BY cnt
;