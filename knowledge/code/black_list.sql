--@exclude_output=alg_prd.ods_black_list_day
--@exclude_output=edw_prd.dwd_black_list_day
--@exclude_output=alg_prd_dev.ods_black_list_day
--@exclude_input=cmdm.dim_pub_day
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-08-22 15:30:00
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
CREATE TABLE alg_prd_dev.ods_black_list_day 
(
 store_code string COMMENT '门店ID',
 category   string COMMENT '分类',
 dish_code  string COMMENT '菜品ID',
 type       string
)
COMMENT '算法黑名单表'
PARTITIONED BY
(
    ds      STRING,
    source  STRING  
)
;

INSERT INTO TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT '*','*','*',1,'20220804','manual'
UNION ALL 
SELECT '*','*','*',1,'20220910','manual'
UNION ALL 
SELECT '*','*','*',1,'20220803','manual'
UNION ALL 
SELECT '*','*','*',1,'20220805','manual'
;

INSERT INTO TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT '*','*','*',1,'20220911','manual'
UNION ALL 
SELECT '*','*','*',1,'20220912','manual'
;

INSERT INTO TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT '*','*','*',1,'20220909','manual'

;

SELECT * FROM alg_prd.ods_black_list_day
WHERE ds >0
;


SELECT
  store_code,
  category,
  dish_code,
  adb_time
 FROM edw_prd.dwd_black_list_day
 ;
INSERT INTO edw_prd.dwd_black_list_day 
SELECT '*','*','*','20220909'
union ALL 
SELECT '*','*','*','20220910'
union ALL 
SELECT '*','*','*','20220911'
union ALL 
SELECT '*','*','*','20220912'
union ALL 
SELECT '*','*','*','20220913'
UNION ALL 
SELECT '*','*','*','20220930'
union ALL 
SELECT '*','*','*','20221001'
union ALL 
SELECT '*','*','*','20221002'
union ALL 
SELECT '*','*','*','20221003'
union ALL 
SELECT '*','*','*','20221004'
union ALL 
SELECT '*','*','*','20221005'
union ALL 
SELECT '*','*','*','20221006'
union ALL 
SELECT '*','*','*','20221007'
union ALL 
SELECT '*','*','*','20221008'
union ALL 
SELECT '*','*','*','20221009'
;
INSERT INTO TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT '*','*','*',1,'20220930','manual'
union ALL 
SELECT '*','*','*',1,'20221001','manual'
union ALL 
SELECT '*','*','*',1,'20221002','manual'
union ALL 
SELECT '*','*','*',1,'20221003','manual'
union ALL 
SELECT '*','*','*',1,'20221004','manual'
union ALL 
SELECT '*','*','*',1,'20221005','manual'
union ALL 
SELECT '*','*','*',1,'20221006','manual'
union ALL 
SELECT '*','*','*',1,'20221007','manual'
union ALL 
SELECT '*','*','*',1,'20221008','manual'
union ALL 
SELECT '*','*','*',1,'20221009','manual'
;

SELECT store_code,
category,
dish_code,
type,
ds,
source FROM alg_prd.ods_black_list_day WHERE ds >0 AND source = 'manual'

--插入 20221010 之后到 2023123 1的所有节日日期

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
     )
,date_ya3 AS 
    (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,9 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,-1,'dd')
    WHERE rn1 = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya2)
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    )
,data AS
(SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya3
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4)
INSERT INTO TABLE alg_prd.ods_black_list_day PARTITION (ds,source)

SELECT 
'*','*','*',1,TO_CHAR(date_time,'yyyymmdd'),'manual'

FROM data where TO_CHAR(date_time,'yyyymmdd') >= '20231228'


SELECT *
FROM alg_prd.ods_black_list_day
WHERE ds >= 20231201
;


INSERT OVERWRITE TABLE alg_prd.ods_black_list_day PARTITION (ds,source)
SELECT 
'*','*','*',1,20231230,'manual'
;

--删除分区
alter table alg_prd.ods_black_list_day drop if exists partition(ds=20240218);