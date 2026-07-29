--odps sql 
--********************************************************************--
--创建时间:2024-03-11 16:44:33
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  mbr_id
        ,mbr_level_code
        ,reg_time
        ,mbr_mobile
        ,reg_channel
        ,NVL(mbr_discnt_name,"") AS mbr_discnt_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND      mbr_mobile = "raMH8/itx7LV+/5OuhNSgw=="

--加解密函数
SELECT ENCRYPT_DECRYPT('15847845760','encrypt')
UNION 
SELECT ENCRYPT_DECRYPT('4GE2SuEUp88ultQZos72vA==','decrypt')
UNION 
SELECT ENCRYPT_DECRYPT('17620136926','encrypt')
UNION 
SELECT ENCRYPT_DECRYPT('qgVqqXW3VbfjREZLEruVFg==','decrypt')
UNION 
SELECT ENCRYPT_DECRYPT('qgVqqXW3VbfjREZLEruVFg==','dwecrypt')


SELECT ENCRYPT_DECRYPT("13459872694","encrypt")

--消费情况

SELECT
    a.*
    FROM
(
    SELECT
    mbr_id
    ,bill_time
    ,store_code
    ,bill_money
    ,coupon_money
    ,*
    FROM
    edw_prd.dwd_trd_pos_bill_di
    where ds=${bizdate}
    AND  
    mbr_id = 'n-99538114073920'
    WHERE ((ds=${bizdate} and bill_time<='${fbizdate} 23:59:59') or (ds=${yesterday} and bill_time>='${fbizdate} 00:00:00')) and mbr_id IS NOT NULL
) a JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=${bizdate}
) b on a.store_code = b.store_code
WHERE mbr_id = 'n-99538114073920'



SELECT
    a.*
    ，b.city_name
    FROM
(
    SELECT
    -- mbr_id
    -- ,bill_time
    -- ,store_code
    -- ,bill_money
    -- ,coupon_money
    *
    FROM
    edw_prd.dwd_trd_pos_bill_di
    where 
    ds BETWEEN '20240225' AND '20240311'
    AND  
    mbr_id = 'n-101391242361696'
) a JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds="20230311"
) b on a.store_code = b.store_code
-- WHERE mbr_id = 'n-99538114073920'


--登陆桌台
SELECT customer_key AS mbr_id,store_id,table_id,login_time,login_terminal
FROM udi.src_cust_info_collection_hi 
WHERE ds BETWEEN '20240225' AND '20240311'
AND customer_key = "n-101391242361696"


