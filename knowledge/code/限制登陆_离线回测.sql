--odps sql 
--********************************************************************--
--创建时间:2023-12-07 09:41:10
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
        ,COUNT(distinct store_id)  AS login_store_cnt
        ,COUNT(distinct concat(store_id,"-",table_id))  AS login_table_cnt
    FROM
    (
        SELECT customer_key AS mbr_id,store_id,table_id,login_time,login_terminal
        FROM udi.src_cust_info_collection_hi 
        WHERE ds = '20231203'
        AND login_terminal = '1'
    ) 
GROUP BY mbr_id
HAVING COUNT(distinct store_id) >= 8