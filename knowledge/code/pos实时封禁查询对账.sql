--odps sql 
--********************************************************************--
--创建时间:2023-12-04 09:56:21
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
mbr_id
,count(1) as pos_cnt
,count(distinct store_code) as pos_store_cnt
,count(distinct city_name) as pos_city_cnt
FROM
(

SELECT member_id as mbr_id,shop_id ,from_unixtime(int(bill_time/1000)) as bill_time
FROM udi.src_pos_pro_table_bill_hi
WHERE ds = ${yesterday} --这里有个坑，这个小时级别的账单表，当天的数据更新到了前一天的分区
AND pay_status=2
AND from_unixtime(int(bill_time/1000))<="${ftoday} ${lasthour}:59:59"
AND member_id IS NOT NULL AND member_id <> ''
-- AND member_id = 'n-82012330'
) a
JOIN (
    SELECT pos_store_id,store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds= MAX_PT("cmdm.dim_pub_store_basic") and store_status_code=0
) b on a.shop_id = b.pos_store_id
group by mbr_id
HAVING count(distinct city_name)>=2








SELECT
mbr_id
,count(DISTINCT b.store_code)
,count(DISTINCT b.city_name)
FROM
(
    SELECT
    mbr_id
    ,bill_time
    ,store_code
    ,bill_money
    ,coupon_money
    ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"), DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
    FROM
    edw_prd.dwd_trd_pos_bill_di
    WHERE ds=${bizdate}
    AND mbr_id <>'' AND mbr_id IS NOT NULL 
) a 
JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=${bizdate}
) b on a.store_code = b.store_code
GROUP BY mbr_id
HAVING count(DISTINCT b.store_code) >= 4
OR 
count(DISTINCT b.city_name) >= 4






SELECT
mbr_id
,count(DISTINCT b.store_code)
,count(DISTINCT b.city_name)
FROM
(
    SELECT
    mbr_id
    ,bill_time
    ,store_code
    ,bill_money
    ,coupon_money
    ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"), DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
    FROM
    edw_prd.dwd_trd_pos_bill_di
    WHERE ds=${bizdate}
    AND mbr_id <>'' AND mbr_id IS NOT NULL 
) a 
JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=${bizdate}
) b on a.store_code = b.store_code
GROUP BY mbr_id
HAVING count(DISTINCT b.city_name) >= 3