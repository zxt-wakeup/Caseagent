--odps sql 
--********************************************************************--
--创建时间:2023-06-14 14:34:25
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--平湖所有营业门店（6.05-6.12），绍兴所有营业门店（6.06-6.12），广州所有营业门店（6.08-6.12）

--CREATE TABLE uat.ph_test LIFECYCLE 3 AS

--1.平湖（6.05-6.12）
SELECT  
store_name,a.mbr_id,mbr_mobile,mbr_level_name,discount_bill,pad_score_cnt,pos_city_cnt,if_normal
FROM    (
            --使用优惠订单数
            SELECT  a.store_name
                    ,a.mbr_id
                    ,SUM(IF(c.mbr_id IS NULL,0,1)) AS discount_bill
            FROM    (
                        SELECT  pos_id
                                ,store_name
                                ,mbr_id
                                ,store_code
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN '20230605' AND '20230612' --ds='20230613'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  pos_store_id
                                ,store_code
                                ,city_name
                        FROM    cmdm.dim_pub_store_basic
                        WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                        AND     store_status_code = 0
                        AND     city_name = '平湖市'
                    ) b
            ON      a.store_code = b.store_code
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,check_code
                            FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
                            WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
                            AND     benefit_type = '0'
                            AND     is_hx = 'Y'
                            AND     verifi_time BETWEEN '2023-06-05 00:00:00' AND '2023-06-12 23:59:59' --AND mbr_id = '1-10840748574' AND check_code = '5C95CA88EE3CA07A020040FF877D8000'--
                            GROUP BY mbr_id
                                     ,check_code
                        ) c
            ON      a.mbr_id = c.mbr_id
            AND     a.pos_id = c.check_code
            GROUP BY a.mbr_id
                    ,a.store_name
        ) a 
--会员pad使用捞币次数
LEFT JOIN   (
                SELECT  mbr_id
                        ,COUNT(*) AS pad_score_cnt
                FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
                WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
                AND     order_bill_time BETWEEN '2023-06-05 00:00:00' AND '2023-06-12 23:59:59'
                AND     source = 'pad'
                AND     pay_score IS NOT NULL
                GROUP BY mbr_id
            ) d
ON      a.mbr_id = d.mbr_id 
--会员信息
LEFT JOIN   (
                SELECT  mbr_mobile
                        ,mbr_level_name
                        ,mbr_id
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                AND     mbr_status_code = '0'
            ) f
ON      a.mbr_id = f.mbr_id 
--最近30天消费城市数
LEFT JOIN   (
                SELECT  a.mbr_id
                        ,COUNT(DISTINCT b.city_name) AS pos_city_cnt
                FROM    (
                            SELECT  mbr_id
                                    ,store_code
                            FROM    edw_prd.dwd_trd_pos_bill_di a --会员最近30天消费城市数
                            WHERE   ds BETWEEN '20230514' AND '20230613' --ds='20230613'
                            AND     mbr_id IS NOT NULL
                            AND     
EXISTS(
                                        SELECT  1
                                        FROM    (
                                                    SELECT  mbr_id
                                                    FROM    (
                                                                SELECT  pos_id
                                                                        ,store_name
                                                                        ,mbr_id
                                                                        ,store_code
                                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                                WHERE   ds BETWEEN '20230605' AND '20230612' --ds='20230613'
                                                                AND     mbr_id IS NOT NULL
                                                            ) a
                                                    JOIN    (
                                                                SELECT  pos_store_id
                                                                        ,store_code
                                                                        ,city_name
                                                                FROM    cmdm.dim_pub_store_basic
                                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                AND     store_status_code = 0
                                                                AND     city_name = '平湖市'
                                                            ) b
                                                    ON      a.store_code = b.store_code
                                                    GROUP BY mbr_id
                                                ) b
                                        WHERE   a.mbr_id = b.mbr_id
                                    ) 
                        ) a
                JOIN    (
                            SELECT  pos_store_id
                                    ,store_code
                                    ,city_name
                            FROM    cmdm.dim_pub_store_basic
                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                            AND     store_status_code = 0
                        ) b
                ON      a.store_code = b.store_code
                GROUP BY a.mbr_id
            ) g
ON      a.mbr_id = g.mbr_id

--设备是否异常
LEFT JOIN 
(

SELECT 
a.mbr_id,IF((a.device_cnt>3 OR b.people_cnt>3),'异常'，'正常') AS if_normal
FROM 
(
--近30天内登录过的设备>3
SELECT  mbr_id
        ,COUNT(DISTINCT device_id) AS device_cnt
FROM    (
            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
            FROM    udi.src_shence_events_di a
            WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                        SELECT  mbr_id
                        FROM    (
                                    SELECT  pos_id
                                            ,store_name
                                            ,mbr_id
                                            ,store_code
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   ds BETWEEN '20230605' AND '20230612' --ds='20230613'
                                    AND     mbr_id IS NOT NULL
                                ) a
                        JOIN    (
                                    SELECT  pos_store_id
                                            ,store_code
                                            ,city_name
                                    FROM    cmdm.dim_pub_store_basic
                                    WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                    AND     store_status_code = 0
                                    AND     city_name = '平湖市'
                                ) b
                        ON      a.store_code = b.store_code
                        GROUP BY mbr_id
                    ) 
            AND     CONCAT(ys,ms,ds) <= '20230613'
            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
        ) a
GROUP BY mbr_id
) a 

LEFT JOIN 
( 
--登录的设备的30天内登录过的会员数>3
SELECT  
a.mbr_id,count(b.people_cnt) AS people_cnt
FROM    (
            SELECT  mbr_id
                    ,device_id
            FROM    (
                        SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                        FROM    udi.src_shence_events_di a
                        WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                    SELECT  mbr_id
                                    FROM    (
                                                SELECT  pos_id
                                                        ,store_name
                                                        ,mbr_id
                                                        ,store_code
                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                WHERE   ds BETWEEN '20230605' AND '20230612' --ds='20230613'
                                                AND     mbr_id IS NOT NULL
                                            ) a
                                    JOIN    (
                                                SELECT  pos_store_id
                                                        ,store_code
                                                        ,city_name
                                                FROM    cmdm.dim_pub_store_basic
                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                AND     store_status_code = 0
                                                AND     city_name = '平湖市'
                                            ) b
                                    ON      a.store_code = b.store_code
                                    GROUP BY mbr_id
                                ) 
                        AND     CONCAT(ys,ms,ds) <= '20230613'
                        AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                        AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                        AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                    ) a
            GROUP BY mbr_id
                     ,device_id
        ) a
LEFT JOIN   (
                SELECT  
                        device_id
                        ,COUNT(DISTINCT mbr_id ) AS people_cnt
                FROM    (
                            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                            FROM    udi.src_shence_events_di a
                            WHERE   CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) IN (
                                        SELECT  device_id
                                        FROM    (
                                                    SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                                            ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                                            ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                                            ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                                                    FROM    udi.src_shence_events_di a
                                                    WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                                                SELECT  mbr_id
                                                                FROM    (
                                                                            SELECT  pos_id
                                                                                    ,store_name
                                                                                    ,mbr_id
                                                                                    ,store_code
                                                                            FROM    edw_prd.dwd_trd_pos_bill_di
                                                                            WHERE   ds BETWEEN '20230605' AND '20230612' --ds='20230613'
                                                                            AND     mbr_id IS NOT NULL
                                                                        ) a
                                                                JOIN    (
                                                                            SELECT  pos_store_id
                                                                                    ,store_code
                                                                                    ,city_name
                                                                            FROM    cmdm.dim_pub_store_basic
                                                                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                            AND     store_status_code = 0
                                                                            AND     city_name = '平湖市'
                                                                        ) b
                                                                ON      a.store_code = b.store_code
                                                                GROUP BY mbr_id
                                                            ) 
                                                    AND     CONCAT(ys,ms,ds) <= '20230613'
                                                    AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                                                    AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                                                    AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                                                ) a
                                        GROUP BY device_id
                                    ) 
                            AND     CONCAT(ys,ms,ds) <= '20230613'
                            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                        ) a
                GROUP BY device_id
            ) b
            ON a.device_id = b.device_id
            GROUP BY a.mbr_id

) b  
ON a.mbr_id = b.mbr_id

) h  
ON 
a.mbr_id = h.mbr_id;









 













--DROP TABLE uat.sx_test;
CREATE TABLE uat.sx_test LIFECYCLE 3 AS

--2.绍兴所有营业门店（6.06-6.12）
SELECT  
store_name,a.mbr_id,mbr_mobile,mbr_level_name,discount_bill,pad_score_cnt,pos_city_cnt,if_normal
FROM    (
            --使用优惠订单数
            SELECT  a.store_name
                    ,a.mbr_id
                    ,SUM(IF(c.mbr_id IS NULL,0,1)) AS discount_bill
            FROM    (
                        SELECT  pos_id
                                ,store_name
                                ,mbr_id
                                ,store_code
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN '20230606' AND '20230612' --ds='20230613'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  pos_store_id
                                ,store_code
                                ,city_name
                        FROM    cmdm.dim_pub_store_basic
                        WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                        AND     store_status_code = 0
                        AND     city_name = '绍兴市'
                    ) b
            ON      a.store_code = b.store_code
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,check_code
                            FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
                            WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
                            AND     benefit_type = '0'
                            AND     is_hx = 'Y'
                            AND     verifi_time BETWEEN '2023-06-06 00:00:00' AND '2023-06-12 23:59:59' --AND mbr_id = '1-10840748574' AND check_code = '5C95CA88EE3CA07A020040FF877D8000'--
                            GROUP BY mbr_id
                                     ,check_code
                        ) c
            ON      a.mbr_id = c.mbr_id
            AND     a.pos_id = c.check_code
            GROUP BY a.mbr_id
                    ,a.store_name
        ) a 
--会员pad使用捞币次数
LEFT JOIN   (
                SELECT  mbr_id
                        ,COUNT(*) AS pad_score_cnt
                FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
                WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
                AND     order_bill_time BETWEEN '2023-06-06 00:00:00' AND '2023-06-12 23:59:59'
                AND     source = 'pad'
                AND     pay_score IS NOT NULL
                GROUP BY mbr_id
            ) d
ON      a.mbr_id = d.mbr_id 
--会员信息
LEFT JOIN   (
                SELECT  mbr_mobile
                        ,mbr_level_name
                        ,mbr_id
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                AND     mbr_status_code = '0'
            ) f
ON      a.mbr_id = f.mbr_id 
--最近30天消费城市数
LEFT JOIN   (
                SELECT  a.mbr_id
                        ,COUNT(DISTINCT b.city_name) AS pos_city_cnt
                FROM    (
                            SELECT  mbr_id
                                    ,store_code
                            FROM    edw_prd.dwd_trd_pos_bill_di a --会员最近30天消费城市数
                            WHERE   ds BETWEEN '20230514' AND '20230613' --ds='20230613'
                            AND     mbr_id IS NOT NULL
                            AND     
EXISTS(
                                        SELECT  1
                                        FROM    (
                                                    SELECT  mbr_id
                                                    FROM    (
                                                                SELECT  pos_id
                                                                        ,store_name
                                                                        ,mbr_id
                                                                        ,store_code
                                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                                WHERE   ds BETWEEN '20230606' AND '20230612' --ds='20230613'
                                                                AND     mbr_id IS NOT NULL
                                                            ) a
                                                    JOIN    (
                                                                SELECT  pos_store_id
                                                                        ,store_code
                                                                        ,city_name
                                                                FROM    cmdm.dim_pub_store_basic
                                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                AND     store_status_code = 0
                                                                AND     city_name = '绍兴市'
                                                            ) b
                                                    ON      a.store_code = b.store_code
                                                    GROUP BY mbr_id
                                                ) b
                                        WHERE   a.mbr_id = b.mbr_id
                                    ) 
                        ) a
                JOIN    (
                            SELECT  pos_store_id
                                    ,store_code
                                    ,city_name
                            FROM    cmdm.dim_pub_store_basic
                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                            AND     store_status_code = 0
                        ) b
                ON      a.store_code = b.store_code
                GROUP BY a.mbr_id
            ) g
ON      a.mbr_id = g.mbr_id

--设备是否异常
LEFT JOIN 
(

SELECT 
a.mbr_id,IF((a.device_cnt>3 OR b.people_cnt>3),'异常'，'正常') AS if_normal
FROM 
(
--近30天内登录过的设备>3
SELECT  mbr_id
        ,COUNT(DISTINCT device_id) AS device_cnt
FROM    (
            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
            FROM    udi.src_shence_events_di a
            WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                        SELECT  mbr_id
                        FROM    (
                                    SELECT  pos_id
                                            ,store_name
                                            ,mbr_id
                                            ,store_code
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   ds BETWEEN '20230606' AND '20230612' --ds='20230613'
                                    AND     mbr_id IS NOT NULL
                                ) a
                        JOIN    (
                                    SELECT  pos_store_id
                                            ,store_code
                                            ,city_name
                                    FROM    cmdm.dim_pub_store_basic
                                    WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                    AND     store_status_code = 0
                                    AND     city_name = '绍兴市'
                                ) b
                        ON      a.store_code = b.store_code
                        GROUP BY mbr_id
                    ) 
            AND     CONCAT(ys,ms,ds) <= '20230613'
            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
        ) a
GROUP BY mbr_id
) a 

LEFT JOIN 
( 
--登录的设备的30天内登录过的会员数>3
SELECT  
a.mbr_id,count(b.people_cnt) AS people_cnt
FROM    (
            SELECT  mbr_id
                    ,device_id
            FROM    (
                        SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                        FROM    udi.src_shence_events_di a
                        WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                    SELECT  mbr_id
                                    FROM    (
                                                SELECT  pos_id
                                                        ,store_name
                                                        ,mbr_id
                                                        ,store_code
                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                WHERE   ds BETWEEN '20230606' AND '20230612' --ds='20230613'
                                                AND     mbr_id IS NOT NULL
                                            ) a
                                    JOIN    (
                                                SELECT  pos_store_id
                                                        ,store_code
                                                        ,city_name
                                                FROM    cmdm.dim_pub_store_basic
                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                AND     store_status_code = 0
                                                AND     city_name = '绍兴市'
                                            ) b
                                    ON      a.store_code = b.store_code
                                    GROUP BY mbr_id
                                ) 
                        AND     CONCAT(ys,ms,ds) <= '20230613'
                        AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                        AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                        AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                    ) a
            GROUP BY mbr_id
                     ,device_id
        ) a
LEFT JOIN   (
                SELECT  
                        device_id
                        ,COUNT(DISTINCT mbr_id ) AS people_cnt
                FROM    (
                            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                            FROM    udi.src_shence_events_di a
                            WHERE   CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) IN (
                                        SELECT  device_id
                                        FROM    (
                                                    SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                                            ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                                            ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                                            ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                                                    FROM    udi.src_shence_events_di a
                                                    WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                                                SELECT  mbr_id
                                                                FROM    (
                                                                            SELECT  pos_id
                                                                                    ,store_name
                                                                                    ,mbr_id
                                                                                    ,store_code
                                                                            FROM    edw_prd.dwd_trd_pos_bill_di
                                                                            WHERE   ds BETWEEN '20230606' AND '20230612' --ds='20230613'
                                                                            AND     mbr_id IS NOT NULL
                                                                        ) a
                                                                JOIN    (
                                                                            SELECT  pos_store_id
                                                                                    ,store_code
                                                                                    ,city_name
                                                                            FROM    cmdm.dim_pub_store_basic
                                                                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                            AND     store_status_code = 0
                                                                            AND     city_name = '绍兴市'
                                                                        ) b
                                                                ON      a.store_code = b.store_code
                                                                GROUP BY mbr_id
                                                            ) 
                                                    AND     CONCAT(ys,ms,ds) <= '20230613'
                                                    AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                                                    AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                                                    AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                                                ) a
                                        GROUP BY device_id
                                    ) 
                            AND     CONCAT(ys,ms,ds) <= '20230613'
                            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                        ) a
                GROUP BY device_id
            ) b
            ON a.device_id = b.device_id
            GROUP BY a.mbr_id

) b  
ON a.mbr_id = b.mbr_id

) h  
ON 
a.mbr_id = h.mbr_id;




































































































--DROP TABLE uat.gz_test;
CREATE TABLE uat.gz_test LIFECYCLE 3 AS

--3.广州所有营业门店（6.08-6.12）
SELECT  
store_name,a.mbr_id,mbr_mobile,mbr_level_name,discount_bill,pad_score_cnt,pos_city_cnt,if_normal
FROM    (
            --使用优惠订单数
            SELECT  a.store_name
                    ,a.mbr_id
                    ,SUM(IF(c.mbr_id IS NULL,0,1)) AS discount_bill
            FROM    (
                        SELECT  pos_id
                                ,store_name
                                ,mbr_id
                                ,store_code
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN '20230608' AND '20230612' --ds='20230613'
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  pos_store_id
                                ,store_code
                                ,city_name
                        FROM    cmdm.dim_pub_store_basic
                        WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                        AND     store_status_code = 0
                        AND     city_name = '广州市'
                    ) b
            ON      a.store_code = b.store_code
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,check_code
                            FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
                            WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
                            AND     benefit_type = '0'
                            AND     is_hx = 'Y'
                            AND     verifi_time BETWEEN '2023-06-08 00:00:00' AND '2023-06-12 23:59:59' --AND mbr_id = '1-10840748574' AND check_code = '5C95CA88EE3CA07A020040FF877D8000'--
                            GROUP BY mbr_id
                                     ,check_code
                        ) c
            ON      a.mbr_id = c.mbr_id
            AND     a.pos_id = c.check_code
            GROUP BY a.mbr_id
                    ,a.store_name
        ) a 
--会员pad使用捞币次数
LEFT JOIN   (
                SELECT  mbr_id
                        ,COUNT(*) AS pad_score_cnt
                FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
                WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
                AND     order_bill_time BETWEEN '2023-06-08 00:00:00' AND '2023-06-12 23:59:59'
                AND     source = 'pad'
                AND     pay_score IS NOT NULL
                GROUP BY mbr_id
            ) d
ON      a.mbr_id = d.mbr_id 
--会员信息
LEFT JOIN   (
                SELECT  mbr_mobile
                        ,mbr_level_name
                        ,mbr_id
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                AND     mbr_status_code = '0'
            ) f
ON      a.mbr_id = f.mbr_id 
--最近30天消费城市数
LEFT JOIN   (
                SELECT  a.mbr_id
                        ,COUNT(DISTINCT b.city_name) AS pos_city_cnt
                FROM    (
                            SELECT  mbr_id
                                    ,store_code
                            FROM    edw_prd.dwd_trd_pos_bill_di a --会员最近30天消费城市数
                            WHERE   ds BETWEEN '20230514' AND '20230613' --ds='20230613'
                            AND     mbr_id IS NOT NULL
                            AND     
EXISTS(
                                        SELECT  1
                                        FROM    (
                                                    SELECT  mbr_id
                                                    FROM    (
                                                                SELECT  pos_id
                                                                        ,store_name
                                                                        ,mbr_id
                                                                        ,store_code
                                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                                WHERE   ds BETWEEN '20230608' AND '20230612' --ds='20230613'
                                                                AND     mbr_id IS NOT NULL
                                                            ) a
                                                    JOIN    (
                                                                SELECT  pos_store_id
                                                                        ,store_code
                                                                        ,city_name
                                                                FROM    cmdm.dim_pub_store_basic
                                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                AND     store_status_code = 0
                                                                AND     city_name = '广州市'
                                                            ) b
                                                    ON      a.store_code = b.store_code
                                                    GROUP BY mbr_id
                                                ) b
                                        WHERE   a.mbr_id = b.mbr_id
                                    ) 
                        ) a
                JOIN    (
                            SELECT  pos_store_id
                                    ,store_code
                                    ,city_name
                            FROM    cmdm.dim_pub_store_basic
                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                            AND     store_status_code = 0
                        ) b
                ON      a.store_code = b.store_code
                GROUP BY a.mbr_id
            ) g
ON      a.mbr_id = g.mbr_id

--设备是否异常
LEFT JOIN 
(

SELECT 
a.mbr_id,IF((a.device_cnt>3 OR b.people_cnt>3),'异常'，'正常') AS if_normal
FROM 
(
--近30天内登录过的设备>3
SELECT  mbr_id
        ,COUNT(DISTINCT device_id) AS device_cnt
FROM    (
            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
            FROM    udi.src_shence_events_di a
            WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                        SELECT  mbr_id
                        FROM    (
                                    SELECT  pos_id
                                            ,store_name
                                            ,mbr_id
                                            ,store_code
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   ds BETWEEN '20230608' AND '20230612' --ds='20230613'
                                    AND     mbr_id IS NOT NULL
                                ) a
                        JOIN    (
                                    SELECT  pos_store_id
                                            ,store_code
                                            ,city_name
                                    FROM    cmdm.dim_pub_store_basic
                                    WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                    AND     store_status_code = 0
                                    AND     city_name = '广州市'
                                ) b
                        ON      a.store_code = b.store_code
                        GROUP BY mbr_id
                    ) 
            AND     CONCAT(ys,ms,ds) <= '20230613'
            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
        ) a
GROUP BY mbr_id
) a 

LEFT JOIN 
( 
--登录的设备的30天内登录过的会员数>3
SELECT  
a.mbr_id,count(b.people_cnt) AS people_cnt
FROM    (
            SELECT  mbr_id
                    ,device_id
            FROM    (
                        SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                        FROM    udi.src_shence_events_di a
                        WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                    SELECT  mbr_id
                                    FROM    (
                                                SELECT  pos_id
                                                        ,store_name
                                                        ,mbr_id
                                                        ,store_code
                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                WHERE   ds BETWEEN '20230608' AND '20230612' --ds='20230613'
                                                AND     mbr_id IS NOT NULL
                                            ) a
                                    JOIN    (
                                                SELECT  pos_store_id
                                                        ,store_code
                                                        ,city_name
                                                FROM    cmdm.dim_pub_store_basic
                                                WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                AND     store_status_code = 0
                                                AND     city_name = '广州市'
                                            ) b
                                    ON      a.store_code = b.store_code
                                    GROUP BY mbr_id
                                ) 
                        AND     CONCAT(ys,ms,ds) <= '20230613'
                        AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                        AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                        AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                    ) a
            GROUP BY mbr_id
                     ,device_id
        ) a
LEFT JOIN   (
                SELECT  
                        device_id
                        ,COUNT(DISTINCT mbr_id ) AS people_cnt
                FROM    (
                            SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                            FROM    udi.src_shence_events_di a
                            WHERE   CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) IN (
                                        SELECT  device_id
                                        FROM    (
                                                    SELECT  CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
                                                            ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                                                            ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                                                            ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                                                    FROM    udi.src_shence_events_di a
                                                    WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                                                                SELECT  mbr_id
                                                                FROM    (
                                                                            SELECT  pos_id
                                                                                    ,store_name
                                                                                    ,mbr_id
                                                                                    ,store_code
                                                                            FROM    edw_prd.dwd_trd_pos_bill_di
                                                                            WHERE   ds BETWEEN '20230608' AND '20230612' --ds='20230613'
                                                                            AND     mbr_id IS NOT NULL
                                                                        ) a
                                                                JOIN    (
                                                                            SELECT  pos_store_id
                                                                                    ,store_code
                                                                                    ,city_name
                                                                            FROM    cmdm.dim_pub_store_basic
                                                                            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
                                                                            AND     store_status_code = 0
                                                                            AND     city_name = '广州市'
                                                                        ) b
                                                                ON      a.store_code = b.store_code
                                                                GROUP BY mbr_id
                                                            ) 
                                                    AND     CONCAT(ys,ms,ds) <= '20230613'
                                                    AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                                                    AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                                                    AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                                                ) a
                                        GROUP BY device_id
                                    ) 
                            AND     CONCAT(ys,ms,ds) <= '20230613'
                            AND     CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('20230613','yyyymmdd'),-30,'dd'),'yyyymmdd')
                            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad')
                        ) a
                GROUP BY device_id
            ) b
            ON a.device_id = b.device_id
            GROUP BY a.mbr_id

) b  
ON a.mbr_id = b.mbr_id

) h  
ON 
a.mbr_id = h.mbr_id





































