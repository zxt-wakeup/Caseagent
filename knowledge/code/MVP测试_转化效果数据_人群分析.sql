--odps sql 
--********************************************************************--
--创建时间:2023-08-16 17:06:46
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2023-08-16 13:33:41
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH store AS (
            SELECT  mbr_id,"测试" AS type
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = MAX_PT ("edw_prd.dws_mbr_belong_df")
            AND     belong_store_name IN ("北京八十九店","北京八十店","北京六十店","北京二十六店","北京七十一店","北京四十五店","北京二十三店","北京九十八店","北京九十四店","北京十九店","北京五十四店","北京八十六店","北京三十二店","北京八十七店","北京七十四店","北京五十九店","西安六十九店","西安四十六店","西安二十店","西安十一店","西安七店","西安二十九店","西安五十三店","西安十二店","西安二十六店","西安二店","西安三十八店","西安六店","西安三十三店","西安四十一店")   
            GROUP BY mbr_id

            UNION 

            SELECT  mbr_id,"对照" AS type
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = MAX_PT ("edw_prd.dws_mbr_belong_df")
            AND     belong_store_name IN ("北京十一店","北京六十六店","北京三十九店","北京四十店","北京八十五店","北京十六店","北京四十一店","北京三店","北京六十九店","北京五十一店","西安二十七店","西安新一店","西安二十四店","西安五十五店","西安八店","西安二十八店","西安四十八店","西安三十六店","西安四十店","西安二十三店","西安五十一店","西安三十七店","西安三十二店","西安五十二店","西安六十四店")
            GROUP BY mbr_id
)
,fir AS (
SELECT  a.mbr_id
        ,type
FROM    (
            SELECT  mbr_id
                    ,type
            FROM    store
            GROUP BY mbr_id
                     ,type
        ) a
JOIN    (
            SELECT  mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) <= '202306'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ""
            AND     pay_status = '2'
            AND     store_type = '大陆'
            GROUP BY mbr_id
            HAVING  COUNT(*) = 1 --换：历史首单用户数
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.mbr_id
         ,type
)
,sec AS (
SELECT  a.mbr_id
        , type
FROM    (
            SELECT  mbr_id
                    ,type
            FROM    store
            GROUP BY mbr_id
                     ,type
        ) a
JOIN    (
            SELECT  mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) <= '202306'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ""
            AND     pay_status = '2'
            AND     store_type = '大陆'
            GROUP BY mbr_id
            HAVING  COUNT(*) BETWEEN 2 AND 3 --换：历史消费2/3
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.mbr_id
         ,type
)
,fir2023 AS (
SELECT  a.mbr_id
        ,type
FROM    (
            SELECT  mbr_id
                    ,type
            FROM    store
            GROUP BY mbr_id
                     ,type
        ) a
JOIN    (
            SELECT  mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN  '20230101' AND '20230716'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ""
            AND     pay_status = '2'
            AND     store_type = '大陆'
            GROUP BY mbr_id
            HAVING  COUNT(*) = 1 --换：23年一单用户数（截止7.16）
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.mbr_id
         ,type
)
,sec2023 AS (
SELECT  a.mbr_id
        ,type
FROM    (
            SELECT  mbr_id
                    ,type
            FROM    store
            GROUP BY mbr_id
                     ,type
        ) a
JOIN    (
            SELECT  mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN  '20230101' AND '20230716'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ""
            AND     pay_status = '2'
            AND     store_type = '大陆'
            GROUP BY mbr_id
            HAVING  COUNT(*) BETWEEN 2 AND 3 --换：23年2/3单用户数（截止7.16）
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.mbr_id
         ,type
)
,fg AS (
SELECT  mbr_id,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= "20230717"
AND     pay_status = '2'
AND     mbr_id IS NOT NULL 
GROUP BY  mbr_id,ds
)
,quan AS (
SELECT  mbr_id,min(ds) AS ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN "20230717" AND "20230813"
AND     pay_status = '2'
AND     pos_id IN (
            SELECT  check_code
            FROM    edw_prd.dwd_mbr_new_coupon_record_df
            WHERE   ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
            AND     is_hx = "Y"
            AND     check_code IS NOT NULL
            GROUP BY check_code
        ) 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id,ds
)
,quan_mvp AS (
SELECT  mbr_id
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN "20230717" AND "20230813"
AND     pay_status = '2'
AND     pos_id IN (
            SELECT  check_code
            FROM    edw_prd.dwd_mbr_new_coupon_record_df
            WHERE   ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
            AND     is_hx = "Y"
            AND     remark IN ("私域-非首转二测试组1（滑牛肉半份免费券）","私域-首转二测试组1（7.9折）7.17-7.20","私域-首转二测试组2（5折锅底）7.17-7.20","私域-首转二测试组1北京7.18-20","私域-首转二测试组2 北京7.18-20","私域-首转二分层策略A-88券","私域-首转二分层策B-66券","私域-二三追四分层策略A-88券","私域-二三追四分层策略B-66券","A组_MVP北京_消费1单的会员_最近1次消费365天内","A组_MVP西安_消费1单的会员_最近1次消费365天内","B组_MVP北京_消费1单的会员_上次消费距今365天以前","B组_MVP西安_消费1单的会员_上次消费距今365天以前","A组_MVP测试_黑海保级85折","B组_MVP测试_金海保级79折","A组_MVP测试_二三转四8折","B组_MVP测试_二三转四299减66","外呼发券_MVP测试_会员跃迁全单8折","外呼兜底_MVP测试_会员跃迁全单8折","短信发券_MVP测试_会员跃迁全单8折","A组_MVP测试_二三转四补量_8折","B组_MVP测试_二三转四补量_299减66","私域-流量池mvp测试第三周小酥肉","MVP测试_23年消费1次用户","流量池mvp_服务通知_23年消费1单用户","流量池mvp_服务通知_23年消费2/3单用户","私域-mvp测试项目发券肥牛1","私域-mvp测试项目发券肥牛2-","私域-mvp测试项目发券7.9折1","私域-mvp测试项目发券7.9折2")
            AND     check_code IS NOT NULL
            GROUP BY check_code
        ) 
AND mbr_id IS NOT NULL 
GROUP BY mbr_id
)

SELECT 
type
,"1"
,COUNT(DISTINCT quan_mbr_id ) AS 用券人数
,COUNT(DISTINCT if(diff BETWEEN 1 AND 7,fg_mbr_id,NULL)) AS 7日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 14,fg_mbr_id,NULL) ) AS 14日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 30,fg_mbr_id,NULL) ) AS 30日内复购
FROM 
(
SELECT 
fir.mbr_id AS fir_mbr_id 
,fir.type
,quan.mbr_id AS quan_mbr_id
,quan.ds AS quan_ds
,fg.mbr_id AS fg_mbr_id
,fg.ds AS fg_ds
,DATEDIFF(TO_DATE(fg.ds,"yyyymmdd"),TO_DATE(quan.ds,"yyyymmdd"),"dd") AS diff
FROM 
fir
LEFT JOIN 
quan
ON fir.mbr_id = quan.mbr_id
LEFT JOIN 
fg
ON fir.mbr_id = fg.mbr_id
) a
GROUP BY type

UNION 

SELECT 
type
,"1"
,COUNT(DISTINCT quan_mbr_id ) AS 用券人数
,COUNT(DISTINCT if(diff BETWEEN 1 AND 7,fg_mbr_id,NULL)) AS 7日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 14,fg_mbr_id,NULL) ) AS 14日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 30,fg_mbr_id,NULL) ) AS 30日内复购
FROM 
(
SELECT 
sec.mbr_id AS sec_mbr_id 
,sec.type
,quan.mbr_id AS quan_mbr_id
,quan.ds AS quan_ds
,fg.mbr_id AS fg_mbr_id
,fg.ds AS fg_ds
,DATEDIFF(TO_DATE(fg.ds,"yyyymmdd"),TO_DATE(quan.ds,"yyyymmdd"),"dd") AS diff
FROM 
sec
LEFT JOIN 
quan
ON sec.mbr_id = quan.mbr_id
LEFT JOIN 
fg
ON sec.mbr_id = fg.mbr_id
) a
GROUP BY type


UNION 

SELECT 
type
,"1"
,COUNT(DISTINCT quan_mbr_id ) AS 用券人数
,COUNT(DISTINCT if(diff BETWEEN 1 AND 7,fg_mbr_id,NULL)) AS 7日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 14,fg_mbr_id,NULL) ) AS 14日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 30,fg_mbr_id,NULL) ) AS 30日内复购
FROM 
(
SELECT 
fir2023.mbr_id AS fir_mbr_id 
,fir2023.type
,quan.mbr_id AS quan_mbr_id
,quan.ds AS quan_ds
,fg.mbr_id AS fg_mbr_id
,fg.ds AS fg_ds
,DATEDIFF(TO_DATE(fg.ds,"yyyymmdd"),TO_DATE(quan.ds,"yyyymmdd"),"dd") AS diff
FROM 
fir2023
LEFT JOIN 
quan
ON fir2023.mbr_id = quan.mbr_id
LEFT JOIN 
fg
ON fir2023.mbr_id = fg.mbr_id
) a
GROUP BY type


UNION 

SELECT 
type
,"1"
,COUNT(DISTINCT quan_mbr_id ) AS 用券人数
,COUNT(DISTINCT if(diff BETWEEN 1 AND 7,fg_mbr_id,NULL)) AS 7日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 14,fg_mbr_id,NULL) ) AS 14日内复购
,COUNT(DISTINCT if(diff BETWEEN 1 AND 30,fg_mbr_id,NULL) ) AS 30日内复购
FROM 
(
SELECT 
sec2023.mbr_id AS sec_mbr_id 
,sec2023.type
,quan.mbr_id AS quan_mbr_id
,quan.ds AS quan_ds
,fg.mbr_id AS fg_mbr_id
,fg.ds AS fg_ds
,DATEDIFF(TO_DATE(fg.ds,"yyyymmdd"),TO_DATE(quan.ds,"yyyymmdd"),"dd") AS diff
FROM 
sec2023
LEFT JOIN 
quan
ON sec2023.mbr_id = quan.mbr_id
LEFT JOIN 
fg
ON sec2023.mbr_id = fg.mbr_id
) a
GROUP BY type

























