--odps sql 
--********************************************************************--
--创建时间:2024-09-23 10:12:38
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table_base AS 
    (SELECT
    store_code,
    ds,
    time,
    real_tabs_num,
    capacity,
    total_table,
    busi_table_cou,
    busi_table_rate,
    pre_num,
    pre_store_num,
    NVL(pre_store_trade_num,0) AS pre_store_trade_num,
    max_tab_num,
    empty_tab,
    candidate,
    candidate_success,
    candidate_fail,
    user_cancel,
    ftl,
    disperse_num
    ,1 AS flg
    FROM alg_prd.dwd_put_in_foundation_di
    WHERE ds >= '20220101' 
    )
,date_ya1 AS 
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
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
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
,date_ya AS (
    SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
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
	AND area_city_id IS NOT NULL
    )
INSERT OVERWRITE TABLE  alg_prd.ods_forecast_put_jjr_start_df PARTITION (ds='${bizdate}')
SELECT 
    a.ds
    ,TO_CHAR(b.date_time,'yyyymmdd') AS flag
    ,a.store_code
    ,a.time
    ,a.capacity
    ,c.area_city_id
    ,c.area_level
    ,c.pro_id
    ,c.mj
    ,d.day_of_week
    ,b.rn
    ,b.holiday
    ,b.holiday_day
    ,a.real_tabs_num
    ,a.total_table
    ,a.busi_table_cou
    ,a.busi_table_rate
    ,a.pre_num
    ,a.pre_store_num
    ,a.pre_store_trade_num
    ,a.max_tab_num
    ,a.empty_tab
    ,a.candidate
    ,a.candidate_success
    ,a.candidate_fail
    ,a.user_cancel
    ,a.ftl
    ,a.disperse_num
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.ds = TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= '${bizdate}'
--AND a.store_code = '113668'
;
