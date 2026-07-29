--odps sql 
--********************************************************************--
--创建时间:2023-08-07 18:06:37
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

-- 月份	片区	门店	登录人数	账单数	登录率
SELECT  SUBSTR(ds,1,6) 月份
        ,store_type 片区
        ,store_name 门店
        ,COUNT(DISTINCT mbr_id) AS 登录人数
        ,COUNT(DISTINCT pos_id) AS 账单数
        ,COUNT(DISTINCT mbr_id) / COUNT(DISTINCT pos_id) AS 登录率
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   SUBSTR(ds,1,6) = 202307
AND     pay_status = 2
AND     busi_table_cou > 0
AND     store_type = '非大陆'
GROUP BY SUBSTR(ds,1,6)
         ,store_type
         ,store_name
;

SELECT  SUBSTR(ds,1,6) 月份
        ,store_type 片区
        ,store_name 门店
        ,COUNT(DISTINCT mbr_id) AS 登录人数
        ,COUNT(DISTINCT pos_id) AS 账单数
        ,COUNT(DISTINCT mbr_id) / COUNT(DISTINCT pos_id) AS 登录率
FROM    edw_prd.dwd_trd_overseas_pos_bill_di
WHERE   SUBSTR(ds,1,6) = 202307
AND     pay_status = 2
GROUP BY SUBSTR(ds,1,6)
         ,store_type
         ,store_name
;

-- 月份	片区	门店	剔除员工餐账单数	剔除员工餐桌数	会员消费账单数	会员消费桌数	会员消费人数				
SELECT  SUBSTR(ds,1,6) 月份
        ,store_type 片区
        ,store_name 门店
        ,COUNT(DISTINCT CASE WHEN is_empl_dining = 0 THEN pos_id ELSE NULL END) AS 剔除员工餐账单数
        ,COUNT(DISTINCT CASE WHEN is_empl_dining = 0 THEN pos_id ELSE NULL END) AS 剔除员工餐账单数
        ,COUNT(DISTINCT mbr_id) AS 登录人数
        ,COUNT(DISTINCT pos_id) AS 账单数
        ,COUNT(DISTINCT mbr_id) / COUNT(DISTINCT pos_id) AS 登录率
FROM    edw_prd.dwd_trd_overseas_pos_bill_di
WHERE   SUBSTR(ds,1,6) = 202307
AND     pay_status = 2
AND     busi_table_cou > 0
GROUP BY SUBSTR(ds,1,6)
         ,store_type
         ,store_name
;
