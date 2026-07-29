--odps sql 
--********************************************************************--
--创建时间:2022-08-25 16:13:49
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_cust_info_collection_di
PARTITION (ds=${bizdate})

    SELECT 
    uuid() AS data_id,
    a.customer_key AS mbr_id,
    a.nick_name                ,
    a.name                     ,
    a.gender                   ,
    a.mobile_no                ,
    a.login_terminal           ,
    a.order_property           ,
    a.table_id                 ,
    a.customer_level           ,
    a.login_time               ,
    a.pay_time                 ,
    a.pay_status               ,
    a.bill_no                  ,
    a.logout_time              ,
    a.sum_money                ,
    a.total_score              ,
    a.store_count              ,
    a.table_bind_waiter_name   ,
    b.store_name               
    ,'${bizdate}'   AS  adb_time
    ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
    FROM 
    udi.src_cust_info_collection_di a
    join cmdm.dim_pub_store_basic b
    on a.store_id = b.store_no
    WHERE a.ds = ${bizdate} and b.ds = ${bizdate}


