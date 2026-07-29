--odps sql 
--********************************************************************--
--创建时间:2024-04-02 10:14:01
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--2.0验证近7天消费次数是否准确
SELECT  
mbr_id
,COUNT(DISTINCT a.pos_id) AS pos_cnt_7
,COUNT(DISTINCT a.store_code) AS store_cnt_7
,COUNT(DISTINCT b.city_name) AS pos_city_7
FROM    (
            SELECT  
                    mbr_id
                    ,store_code
                    ,pos_id
                    ，*
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds <= '${bizdate}'
            AND     ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd')
            -- AND     pay_status = '2'
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
            AND     mbr_id = 'n-101218391166240'
        ) a
JOIN    (
            SELECT  
                    store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
HAVING mbr_id = 'n-101218391166240'






--特征表
  select
  ds,
  mbr_id
  ,nvl(feature[0],"") as mbr_level
  ,feature[1] as mbr_mobile
  ,nvl(feature[3],0) as pos_cnt
  ,nvl(feature[4],0.0) as bill_money
  ,nvl(feature[5],0.0) as coupon_money
  ,nvl(feature[6],"") as consume_store
  ,nvl(feature[7],"") as consume_city
  ,ARRAY_REMOVE(SPLIT(nvl(feature[9],""),","),"") as time_span
  ,nvl(feature[10],0) as login_cnt
  ,nvl(feature[13],0) as score_cnt
  ,nvl(feature[14],0) as score_amt
  ,nvl(feature[17],1) as mobile_mbr_cnt
  ,nvl(feature[18],0) as mobile_cnt
  ,nvl(feature[19],"") as last_logoff_time
  ,nvl(feature[20],0) as head_score_cnt
  ,nvl(feature[21],0) as head_score_cmt
  ,nvl(feature[22],"") as last_score_time
  ,nvl(feature[42],0) as mobile_banned_cnt
  ,nvl(feature[43],0) as mobile_reg_cnt
  ,nvl(feature[44],0) as in_whitelist
  ,row_number() over (partition by mbr_id order by ds desc) as rn
  from
  (
    select
    key as mbr_id
    ,split(feature,'\\|') as feature
    ,ds
    from alg_prd.dwd_anticheat_feature_di
    -- where ds <= "${bizdate}"
    -- and ds >= "${ds_30}"
    where ds <= "20240401"
    and ds >= "20240326"
    and type="mbr"
    AND key = 'n-101218391166240'
  ) a









-- COUNT(DISTINCT a1.pos_id)

-- 1.0 后期迭代：统计日消费次数
WITH  pos AS (
    SELECT
        a.*
        ,b.city_name
        ,LAG(a.bill_time,1) OVER (PARTITION BY a.mbr_id ORDER BY bill_time) as last_bill_time
        FROM
    (
        SELECT
        mbr_id
        ,bill_time
        ,store_code
        ,bill_money
        ,coupon_money
        ,pos_id
        ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"), DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
        FROM
        edw_prd.dwd_trd_pos_bill_di
        WHERE ((ds=${bizdate} and bill_time<='${fbizdate} 23:59:59') or (ds=${yesterday} and bill_time>='${fbizdate} 00:00:00')) and mbr_id IS NOT NULL
        AND mbr_id = '0300000055366654'
    ) a JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_code = b.store_code
)
    SELECT
        mbr_id
        ,COUNT(1) AS pos_num
        -- ,COUNT(DISTINCT pos_id)
        ,SUM(bill_money) AS bill_money
        ,SUM(coupon_money) AS coupon_money
        ,CONCAT_WS(",",COLLECT_SET(store_code))  AS stores
        ,CONCAT_WS(",",COLLECT_SET(city_name))  AS citys
        ,CONCAT_WS(",",COLLECT_SET(cast(dining_time AS STRING))) AS dining_time
        ,CONCAT_WS(",",COLLECT_LIST(cast(time_span AS STRING))) AS time_span
    FROM
    (SELECT 
        pos.*
        ,IF(ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(last_bill_time,"yyyy-mm-dd hh:mi:ss"),DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(last_bill_time,"yyyy-mm-dd hh:mi:ss"),"mi"),99999 ) as time_span
    FROM
        pos
    ) a 
    GROUP BY mbr_id 
    HAVING mbr_id = '0300000055366654'
