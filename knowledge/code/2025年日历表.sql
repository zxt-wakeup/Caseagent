
with
date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       ,holiday_type
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8,9)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
       ,holiday_type
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024','2025','2026') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')   
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    AND a.holiday_type IN ('3','4','5','6','7','10','8','9') 
     )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )
SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1 UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2 UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4 UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5

----2025日历表
SELECT *
FROM cmdm.dim_date_ya
;

SELECT *
FROM cmdm_dev.dim_date_ya 

insert into cmdm_dev.dim_date_ya 
SELECT cur_day AS date_key,
       TO_DATE(cur_day,'yyyy-mm-dd') AS date_time,
       2025 AS calendar_year,
       0 AS is_first_half_year,
       0 AS half_year_name,
       0 AS is_leap_year,
       0 AS quarter_of_year,
       0 AS quarter_name,
       CAST(SUBSTR(cur_day,6,2) AS INT) AS month_of_year,
       0 AS month_of_year_name,
       CAST(week_year_day AS INT) AS week_of_year,
       CAST(week_day + 1 AS INT) AS day_of_week,
       week_china AS day_of_week_name,
       CAST(SUBSTR(cur_day,9,2) AS INT) AS day_of_month,
       0 AS day_of_year,
       0 AS is_last_day_of_month,
       CAST(IF(week_day IN ('5','6'),1,0) AS INT) AS is_weekend,
       0 AS is_holiday,
       0 AS lunar_date,
       0 AS is_solar_term,
       0 AS solar_term_name,
       CAST(IF(week_day NOT IN ('5','6'),1,0) AS INT) AS is_working_day,
       CAST(CASE 
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250101') THEN 10  --元旦
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250126') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204','20250205','20250206') THEN 8 --春节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250127','20250205','20250206') THEN 9 --春节前后两天
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250208') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250212') THEN 8 --元宵节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250214') THEN 8 --情人节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250404','20250405','20250406') THEN 3 --清明节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250427') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250501','20250502','20250503','20250504','20250505') THEN 4 --劳动节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250531','20250601','20250602') THEN 5 --端午节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250928','20251011') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250930','20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008') THEN 7   --国庆       
        WHEN week_day IN ('5','6') THEN 2
       ELSE 1 END AS INT) 
        AS holiday_type,
       CAST(CASE WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250101') THEN 1
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250212') THEN 2 --元宵节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250214') THEN 8 --情人节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250308','20250511') THEN 4 --母亲节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250601') THEN 5 --儿童节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250615') THEN 6 --父亲节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20250829') THEN 7 --七夕
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20251101') THEN 9 --万圣
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20251225') THEN 10 --圣诞
        ELSE 1 END AS INT)      
        AS other_holiday_type
FROM cmdm.dim_pub_day
WHERE ys = '2025'




----2026日历表
SELECT *
FROM cmdm.dim_date_ya
;


SELECT *
FROM cmdm_dev.dim_date_ya 

--truncate table cmdm_dev.dim_date_ya;


select *
FROM cmdm.dim_pub_day
WHERE ys = '2026'

--insert into cmdm.dim_date_ya 
insert into cmdm_dev.dim_date_ya 
SELECT cur_day AS date_key,
       TO_DATE(cur_day,'yyyy-mm-dd') AS date_time,
       2026 AS calendar_year,
       0 AS is_first_half_year,
       0 AS half_year_name,
       0 AS is_leap_year,
       0 AS quarter_of_year,
       0 AS quarter_name,
       CAST(SUBSTR(cur_day,6,2) AS INT) AS month_of_year,
       0 AS month_of_year_name,
       CAST(week_year_day AS INT) AS week_of_year,
       CAST(week_day + 1 AS INT) AS day_of_week,
       week_china AS day_of_week_name,
       CAST(SUBSTR(cur_day,9,2) AS INT) AS day_of_month,
       0 AS day_of_year,
       0 AS is_last_day_of_month,
       CAST(IF(week_day IN ('5','6'),1,0) AS INT) AS is_weekend,
       0 AS is_holiday,
       0 AS lunar_date,
       0 AS is_solar_term,
       0 AS solar_term_name,
       CAST(IF(week_day NOT IN ('5','6'),1,0) AS INT) AS is_working_day,
       CAST(CASE 
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260101','20260102','20260103') THEN 10  --元旦
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260104') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260215','20260216','20260217','20260218','20260219','20260220','20260221','20260222','20260223') THEN 8 --春节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260212','20260224','20260225') THEN 9 --春节前后两天
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260228') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260303') THEN 8 --元宵节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260214') THEN 8 --情人节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260404','20260405','20260406') THEN 3 --清明节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260509') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260501','20260502','20260503','20260504','20260505') THEN 4 --劳动节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260619','20260620','20260621') THEN 5 --端午节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260920','20261010') THEN 1   --调休
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260925','20260926','20260927') THEN 6   --国庆  
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20261001','20261002','20261003','20261004','20261005','20261006','20261007') THEN 7   --国庆       
        WHEN week_day IN ('5','6') THEN 2
       ELSE 1 END AS INT) 
        AS holiday_type,
       CAST(CASE WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260101') THEN 1
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260303') THEN 2 --元宵节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260214') THEN 8 --情人节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260308','20260510') THEN 4 --母亲节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260601') THEN 5 --儿童节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260621') THEN 6 --父亲节
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20260819') THEN 7 --七夕
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20261101') THEN 9 --万圣
        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') IN ('20261225') THEN 10 --圣诞
        ELSE 1 END AS INT)      
        AS other_holiday_type
FROM cmdm.dim_pub_day
WHERE ys = '2026'
