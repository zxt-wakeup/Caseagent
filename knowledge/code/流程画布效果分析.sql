
--- 
drop table if exists alg_prd_dev.hzy_mbr_id_siyu1218_chuda;
CREATE TABLE alg_prd_dev.hzy_mbr_id_siyu1218_chuda as 
select 
a.ds,
GET_JSON_OBJECT(a.payload,'$.TextPayload.text')payload_text,
a.externaluserid,
b.unionid,
b.mbr_id,
case
    when payload LIKE '%mflldtcTwPFqpiC%' then '(算法)89折最高抵扣30元（120起用）'
    when payload LIKE '%MpA6jmnG8bQDfCg%' then '(算法)9折最高抵扣15元'
    when payload LIKE '%KNuFWPB2sF9zxGv%' then '(算法)9折最高抵扣20元'
    when payload LIKE '%GDy5Xe2A4mR349r%' then '(算法)9折最高抵扣25元'
    when payload LIKE '%eq7kmhxVnHh2Khe%' then '(算法)9折最高抵扣30元'
    when payload LIKE '%8jo9EgZf9OWhMUo%' then '(算法)满100减10'
    when payload LIKE '%iqIGZd6YPqjJLba%' then '(算法)满150减15'
    when payload LIKE '%ZlMGCMMfazdUY6o%' then '(算法)满200减15'
    when payload LIKE '%3ltCVls7KaavrVj%' then '(算法)满200减20'
    when payload LIKE '%zE37zMpUNBpLIGD%' then '(算法)满300减30'
    when payload LIKE '%fF66olG1BahN52A%' then '(算法)菜品88折最高抵扣35元（120起用）'
    when payload LIKE '%juXjH5iYgppYxrJ%' then '(算法)菜品85折最高抵扣35元（120起用）'
    when payload LIKE '%0KWGfhG0Qlu9H1a%' then '(算法)菜品88折最高抵扣30元（120起用）'
    when payload LIKE '%549LsBfLFFQLFEp%' then '(算法)菜品85折最高抵扣30元（120起用）'
    else '无匹配优惠'
end as discount_info
from 
(SELECT   
TO_CHAR(FROM_UNIXTIME(BIGINT(timestamp / 1000)),'yyyymmdd') AS ds  ,
externaluserid,
payload
FROM    udi.ods_private_customer_chat_data_df
WHERE   ds = '20241218'
AND     roomid = 'nan'
AND     (payload LIKE '%mflldtcTwPFqpiC%'
OR      payload LIKE '%MpA6jmnG8bQDfCg%'
OR      payload LIKE '%KNuFWPB2sF9zxGv%'
OR      payload LIKE '%GDy5Xe2A4mR349r%'
OR      payload LIKE '%eq7kmhxVnHh2Khe%'
OR      payload LIKE '%8jo9EgZf9OWhMUo%'
OR      payload LIKE '%iqIGZd6YPqjJLba%'
OR      payload LIKE '%ZlMGCMMfazdUY6o%'
OR      payload LIKE '%3ltCVls7KaavrVj%'
OR      payload LIKE '%zE37zMpUNBpLIGD%'
OR      payload LIKE '%fF66olG1BahN52A%'
OR      payload LIKE '%juXjH5iYgppYxrJ%'
OR      payload LIKE '%0KWGfhG0Qlu9H1a%'
OR      payload LIKE '%549LsBfLFFQLFEp%')
)a
left join 
(select wx_ext_userid
       ,unionid
       ,mbr_id
       ,ds
from cmdm.dim_mbr_private_basic
where ds = '${bizdate}'
group by wx_ext_userid
        ,unionid
        ,mbr_id
        ,ds)b 
 on a.externaluserid = b.wx_ext_userid;
 --
select ds,count(1) from alg_prd_dev.hzy_mbr_id_siyu1218_chuda GROUP BY ds;

 --
 with table1 as (
 select *,if(discount_info like "%菜品%",1,0) as exp1 from 
 (SELECT *，ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds ASC) AS rn from alg_prd_dev.hzy_mbr_id_siyu1218_chuda where mbr_id is not NULL) 
 where rn = 1 and ds>=20241130),

 mbr_gp as (
    select exp1,count(1) as 总人数 from table1 GROUP BY exp1
),
pos_bill as (
    select a.exp1,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,count(1)/c.总人数 AS 召回率
    FROM  table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id and b.ds>=a.ds and b.ds<=REPLACE(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),14,'dd'),1,10),'-','')
    LEFT JOIN mbr_gp c on a.exp1 = c.exp1
    WHERE b.ds>20241101 and b.mbr_id is not NULL  GROUP BY a.exp1,c.总人数
)
SELECT * from pos_bill;
---
 --
 with table1 as (
 select *,if(discount_info not like "%菜品%",'对照组',discount_info) as exp1 from 
 (SELECT *，ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds ASC) AS rn from alg_prd_dev.hzy_mbr_id_siyu1218_chuda where mbr_id is not NULL) 
 where rn = 1 and ds>=20241130),

 mbr_gp as (
    select exp1,count(1) as 总人数 from table1 GROUP BY exp1
),
pos_bill as (
    select a.exp1,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,count(1)/c.总人数 AS 召回率
    FROM  table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id and b.ds>=a.ds and b.ds<=REPLACE(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),30,'dd'),1,10),'-','')
    LEFT JOIN mbr_gp c on a.exp1 = c.exp1
    WHERE b.ds>20241101 and b.mbr_id is not NULL  GROUP BY a.exp1,c.总人数
)
SELECT * from pos_bill;


-- 
set odps.sql.hive.compatible=true;
select REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),30,'dd'),1,10),'-','');