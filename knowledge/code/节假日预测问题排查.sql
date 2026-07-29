
WITH table_base AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE 
        ds>='20200101'
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')   
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
SELECT 
    a.ds,TO_CHAR(b.date_time,'yyyymmdd') AS flag,a.store_code,a.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,d.day_of_week
    ,b.rn,b.holiday,b.holiday_day,a.qty
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.flg = b.flg
AND DATEDIFF(b.date_time,TO_DATE(a.ds,'yyyymmdd'),'dd') <=13
AND a.ds <= TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= '20231219'
AND a.store_code = '100644'
ORDER BY a.store_code,a.ds
;



-----
WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
,table_base1 AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE  ds <= 20231219 AND ds >= TO_CHAR(DATEADD(TO_DATE(20231219,'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds IN (SELECT TO_CHAR(date_time,'yyyymmdd') FROM cmdm.dim_date_ya WHERE day_of_week >= 6)
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,table_base AS 
  (SELECT store_code,time_region,median(qty) med,1 AS flg FROM table_base1 GROUP BY store_code,time_region
  )
SELECT TO_CHAR(a.date_time,'yyyymmdd') AS ds,b.store_code,b.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,a.rn,a.holiday,a.holiday_day
    ,b.med
FROM date_ya a
INNER JOIN table_base b ON a.flg = b.flg
INNER JOIN store_data c ON b.store_code = c.store_code
WHERE a.date_time >= DATEADD(TO_DATE(20231219,'yyyymmdd'),1,'dd')
AND a.date_time < DATEADD(TO_DATE(20231219,'yyyymmdd'),8,'dd')
;

SELECT DATEADD(TO_DATE(20231219,'yyyymmdd'),1,'dd');
SELECT DATEADD(TO_DATE(20231219,'yyyymmdd'),6,'dd');



WITH table_base AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE 
        ds>='20200101'
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')   
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
SELECT 
    a.ds,TO_CHAR(b.date_time,'yyyymmdd') AS flag,a.store_code,a.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,d.day_of_week
    ,b.rn,b.holiday,b.holiday_day,a.qty
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.flg = b.flg
AND DATEDIFF(b.date_time,TO_DATE(a.ds,'yyyymmdd'),'dd') <=13
AND a.ds <= TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= 20231219
  AND a.store_code = '100644'
ORDER BY a.store_code,a.ds


WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
,table_base1 AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE  ds <= 20231219 AND ds >= TO_CHAR(DATEADD(TO_DATE(20231219,'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds IN (SELECT TO_CHAR(date_time,'yyyymmdd') FROM cmdm.dim_date_ya WHERE day_of_week >= 6)
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,table_base AS 
  (SELECT store_code,time_region,median(qty) med,1 AS flg FROM table_base1 GROUP BY store_code,time_region
  )
SELECT TO_CHAR(a.date_time,'yyyymmdd') AS ds,b.store_code,b.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,a.rn,a.holiday,a.holiday_day
    ,b.med
FROM date_ya a
INNER JOIN table_base b ON a.flg = b.flg
INNER JOIN store_data c ON b.store_code = c.store_code
WHERE a.date_time >= DATEADD(TO_DATE(20231219,'yyyymmdd'),1,'dd')
AND a.date_time < DATEADD(TO_DATE(20231219,'yyyymmdd'),8,'dd')