--odps sql 
--********************************************************************--
--创建时间:2022-08-23 15:58:44
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ods_black_list_day
PARTITION (ds='${bizdate}',source='low_sale')
SELECT 
a.store_code
,"*"
,"*"
,"0"
FROM
(
    SELECT 
        store_code
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = ${bizdate}
    AND 
        store_status_code = 0
    
) a LEFT OUTER JOIN
(
SELECT 
    store_code
    ,SUM(busi_table_cou) as table_cnt
FROM 
    edw_prd.dwd_trd_pos_bill_di 
WHERE 
    ds = ${bizdate}
AND 
    pay_status = 2
GROUP BY 
    store_code
) b on a.store_code = b.store_code
WHERE b.table_cnt IS NULL or b.table_cnt <= 10