--odps sql 
--********************************************************************--
--创建时间:2025-03-10 16:58:53
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SELECT 
*
FROM 
volce_cdp.ads_alg_dish_recommend_df
WHERE ds = '20250911'


SELECT 
mbr_label,count(1) cnt
FROM 
volce_cdp.ads_alg_dish_recommend_df
WHERE ds = '20251029'
GROUP BY mbr_label ORDER BY cnt desc

set odps.sql.type.system.odps2 = true;
select dish_code
            from alg_prd.src_feishu_taste_dish_df
            where ds=20250701 and dish_category_code in ('3003')
            group by dish_code


SELECT a.mbr_id,total_pos_cnt,b.dish_code,b.schedule_name,b.dish_price,b.order_dish_time
FROM 
(
    select mbr_id,MAX(total_pos_cnt) total_pos_cnt
    from volce_cdp.ads_cdp_mbr_order_dish_preference_df
    where ds = '{bizdate}'
    and dish_category_code in ('3003')
    and is_pref_flag = 1 
    GROUP BY mbr_id limit 1000
)a 
LEFT  JOIN   
(
    SELECT mbr_id,a.dish_code,schedule_name,dish_price,order_dish_time
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df')
        group by dish_code
    ) b
    ON a.dish_code = b.dish_code
    where a.ds >= '20250101' 
    GROUP BY mbr_id,a.dish_code,schedule_name,dish_price,order_dish_time

)b ON a.mbr_id=b.mbr_id
GROUP BY a.mbr_id,total_pos_cnt,b.dish_code,b.schedule_name,b.dish_price,b.order_dish_time


SELECT ds,dish_name,sum(quantity) sale_cnt,sum(actual_price*quantity) sale_amt
from edw_prd.dwd_trd_order_di 
WHERE ds >= '20250901' and store_name='北京三十五店' and dish_name not LIKE '%锅%' and actual_price>0 and quantity>0
    and dish_name not LIKE '%自选%'
GROUP BY ds,dish_name


select * from 
udi.ods_ipms_pro_dish_type_df 
where ds=MAX_PT('udi.ods_ipms_pro_dish_type_df')




SELECT *
FROM alg_prd.ads_alg_dish_preference_label_di
WHERE ds>=20220101

5F07E1E5BE074955000163E32F6DB000
5F07E34A554F3723000163E0E565E000
C25A97FCD00000008E0000000035700A

4462


SELECT 
    * 
FROM 
volce_cdp.ads_alg_dish_recommend_df
WHERE ds=MAX_PT('volce_cdp.ads_alg_dish_recommend_df');

SELECT *
            FROM udi.src_feishu_dish_category_df
            WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') and dish_category_code in ('3003')
            GROUP BY dish_code

--修改表sale_detail的列名customer_name为customer。
ALTER TABLE volce_cdp.ads_alg_dish_recommend_df 
    change COLUMN recommend_desc rename TO dish_rank_str;

ALTER TABLE volce_cdp.ads_alg_dish_recommend_df  
    change COLUMN dish_rank_str comment '菜品推荐列表-简化';


SELECT store_code,store_name
    ,COLLECT_SET(a.dish_code) dish_lst
    ,SIZE(COLLECT_SET(a.dish_code)) dish_cnt
from cmdm.dim_itm_dish a 
INNER JOIN (
    select dish_code
    from alg_prd.src_feishu_taste_dish_df
    where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df')
    group by dish_code
)b ON a.dish_code=b.dish_code
where a.ds=MAX_PT('cmdm.dim_itm_dish') 
and a.dish_code is not null and a.dish_code<>'' 
and dish_name NOT LIKE '%测试%'  and is_delete='N' and is_sale='Y'
GROUP BY store_code,store_name
ORDER BY dish_cnt DESC





CREATE TABLE fy_001 LIFECYCLE 10 AS 
select pos_id,store_name,mbr_id,dish_code,dish_name,ds
from edw_prd.dwd_trd_order_di 
where ds between to_char(dateadd(CURRENT_DATE(),-90,'dd'),'yyyymmdd') and to_char(dateadd(CURRENT_DATE(),-1,'dd'),'yyyymmdd')--取近90天
and nvl(dish_abnormal_status,'') not in ('retreat','freeCharge','gift','freeBenefit')--去除退赠免黑海权益



SELECT 
FROM 
(
    select mbr_id
    from volce_cdp.ads_cdp_mbr_order_dish_preference_df
    where ds = MAX_PT('volce_cdp.ads_cdp_mbr_order_dish_preference_df')
    and dish_category = '口味标签-辣'
    and is_pref_flag = 1 
)a 
LEFT JOIN 
(
    select pos_id,store_name,mbr_id,dish_code,dish_name,ds
    from edw_prd.dwd_trd_order_di 
    where ds between to_char(dateadd(CURRENT_DATE(),-90,'dd'),'yyyymmdd') and to_char(dateadd(CURRENT_DATE(),-1,'dd'),'yyyymmdd')--取近90天
    and nvl(dish_abnormal_status,'') not in ('retreat','freeCharge','gift','freeBenefit')--去除退赠免黑海权益
)



SELECT * FROM 
udi.src_feishu_dish_category_df
WHERE ds = '20250512'



with base as (
SELECT a.mbr_id,total_pos_cnt,mbr_level_name,b.dish_code,b.schedule_name,b.dish_price,b.order_dish_time
FROM 
(
    select mbr_id,MAX(total_pos_cnt) total_pos_cnt
    from volce_cdp.ads_cdp_mbr_order_dish_preference_df
    where ds = '${bizdate}'
    and dish_category_code in ('3003')
    and is_pref_flag = 1 
    GROUP BY mbr_id limit 1000000
)a 
INNER JOIN 
(
    SELECT mbr_id,a.dish_code,schedule_name,dish_price,order_dish_time
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
        group by dish_code
    ) b
    ON a.dish_code = b.dish_code
    where a.ds >= '20250101' 
    GROUP BY mbr_id,a.dish_code,schedule_name,dish_price,order_dish_time

)b ON a.mbr_id=b.mbr_id
LEFT JOIN 
(
    select * from cmdm.dim_mbr_basic 
    WHERE ds='${bizdate}'  
)c ON a.mbr_id=c.mbr_id
GROUP BY a.mbr_id,total_pos_cnt,mbr_level_name,b.dish_code,b.schedule_name,b.dish_price,b.order_dish_time
)

SELECT 
mbr_id,COLLECT_SET(dish_code) dish_lst,SIZE(COLLECT_LIST()(dish_code)) dish_cnt
FROM 
base 
GROUP BY mbr_id
HAVING dish_cnt>=10


select a.dish_code,max(dish_price) dish_price
from alg_prd.src_feishu_taste_dish_df a 
LEFT JOIN edw_prd.dwd_trd_order_di b on a.dish_code=b.dish_code
where a.ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and b.ds>20250101
and dish_category_code in ('3003')
group by a.dish_code