--odps sql 
--********************************************************************--
--创建时间:2023-08-04 17:23:27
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

SELECT  DISTINCT ds
        ,store_name
        ,bill_no
        ,table_no
        ,account_emp_name
        ,discount_emp_name
        ,stand_emp_name
FROM    uds_dev.ads_trd_pos_bill_di -- GROUP BY 
WHERE   ds = '${bizdate}'
AND     mbr_id IS NULL
AND     store_name LIKE '%呼和浩特%'
;

SELECT  DISTINCT ds
        ,store_name
        ,bill_no
        ,table_no
        ,account_emp_name
        ,stand_emp_name
FROM    uds.ads_trd_pos_bill_alldiscount_di
WHERE   ds = '${bizdate}'
AND     store_type = '大陆'
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;