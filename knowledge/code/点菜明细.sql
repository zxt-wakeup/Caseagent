--odps sql 
--********************************************************************--
--创建时间:2025-04-29 19:19:31
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE fy_001 LIFECYCLE 10 AS 
select pos_id,store_name,mbr_id,dish_code,dish_name,ds
from edw_prd.dwd_trd_order_di 
where ds between to_char(dateadd(CURRENT_DATE(),-90,'dd'),'yyyymmdd') and to_char(dateadd(CURRENT_DATE(),-1,'dd'),'yyyymmdd')--取近90天
and nvl(dish_abnormal_status,'') not in ('retreat','freeCharge','gift','freeBenefit')--去除退赠免黑海权益
and dish_code in ('90003985'
,'09040049'
,'09040051'
,'09040197'
,'09060100'
,'90004578'
,'90003943'
,'90004631'
,'90003985'
,'09040049'
,'09040051'
,'09040197'
,'09060100'
,'90004578'
,'90006029'
,'90003886'
,'90003259'
,'70002338'
,'90006319'
,'90005995'
,'90006028'
,'9040151'
,'9040151'
,'90006026'
,'90006003'
,'90005998'
,'90003886'
,'90006024'
,'3010143'
,'3010143'
,'70002338'
,'90006033'
,'90003985'
,'90006016'
,'90003259'
,'3010019'
,'90006055'
,'90005986'
,'90006019'
,'90001517'
,'90005993'
,'90004071'
,'90006242'
,'90006006'
,'90005838'
,'3010019'
,'90003985'
,'90006007'
,'90006030'
,'90006034'
,'90006011'
,'90006025'
,'90006031'
,'90006175'
,'90006017'
,'90006014'
,'90006032'
,'90004071')


CREATE TABLE fy_002 LIFECYCLE 10 AS 
SELECT mbr_id,dish_code,ds FROM fy_001


SELECT count(distinct dish_code) from fy_002
;


CREATE TABLE IF NOT EXISTS alg_prd_dev.src_feishu_taste_dish_df(
	dish_small_category STRING COMMENT '子类名称',
    dish_code STRING COMMENT '菜品编码',
    dish_unicode STRING COMMENT '菜品短编码',
    dish_name_pad STRING COMMENT '菜品名称(门店pad显示名称)',
	dish_name STRING COMMENT '菜品名称(系统统一名称)')
PARTITIONED BY (ds STRING)
STORED AS ALIORC  
TBLPROPERTIES ('comment'='辣口味人群推荐菜品');

DROP TABLE alg_prd_dev.ads_alg_dish_recommend_df;
CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_alg_dish_recommend_df(
	mbr_id STRING COMMENT '会员id',
    mbr_label STRING COMMENT '人群标签',
	dish_rank STRING COMMENT '菜品推荐列表')
PARTITIONED BY (ds STRING)
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品推荐');

SELECT *,SIZE(SPLIT(dish_rank,','))
from
alg_prd_dev.ads_alg_dish_recommend_df
WHERE ds = '${bizdate}' AND 
 SIZE(SPLIT(dish_rank,','))<10;


SELECT count(1)
from
alg_prd.ads_alg_dish_recommend_df
WHERE ds = '${bizdate}'

SELECT * FROM 
udi.src_feishu_dish_category_df
WHERE ds = '20250512'


SELECT *
FROM volce_cdp.ads_alg_dish_recommend_df
WHERE ds = '20250511' AND mbr_id = '0100000051165276'
;


SELECT 
    mbr_id, 
    mbr_label,
    dish_rank_item,
    dish_name
FROM 
(
    SELECT
        mbr_id, 
        mbr_label,
        dish_rank_item
    FROM
        volce_cdp.ads_alg_dish_recommend_df
    LATERAL VIEW
        explode(split(dish_rank, ',')) tmp AS dish_rank_item
    WHERE ds = '20250511' AND mbr_id = '0100000051165276'
)a LEFT JOIN 
(
    select dish_code,dish_name from alg_prd.src_feishu_taste_dish_df
    WHERE ds = MAX_PT(alg_prd.src_feishu_taste_dish_df)
    GROUP BY dish_code,dish_name
)b ON a.dish_rank_item=b.dish_code


SELECT * from fy_001
WHERE mbr_id = '0100000051165276'




SELECT
    mbr_id, 
    mbr_label,
    dish_rank_item
FROM
    volce_cdp.ads_alg_dish_recommend_df
LATERAL VIEW
    explode(split(dish_rank, ',')) tmp AS dish_rank_item
WHERE
ds = '20250511';
;

 LATERAL VIEW
SELECT count(1)
FROM alg_prd.ads_alg_dish_recommend_df
WHERE ds = '20250511'




select dish_code,COUNT(1) cnt from alg_prd_dev.fy_002
GROUP BY dish_code
ORDER BY cnt DESC LIMIT 20
['09060100',
 '09040051',
 '70002338',
 '09040197',
 '09040049',
 '90003259',
 '90003886',
 '90003985',
 '90004071',
 '90006028',
 '90006319',
 '90005838',
 '90006006',
 '90006033',
 '90006030',
 '90006029',
 '90006242',
 '90006007',
 '90001517',
 '90006175']