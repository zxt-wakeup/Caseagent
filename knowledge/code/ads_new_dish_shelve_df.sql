--odps sql 
--********************************************************************--
--创建时间:2023-03-10 17:49:28
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--DROP TABLE IF EXISTS alg_prd_dev.ads_new_dish_shelve_df;
--CREATE TABLE alg_prd_dev.ads_new_dish_shelve_df(
--    data_id STRING    COMMENT 'data_id' ,
--    new_dish_id bigint    COMMENT '新菜品主键' ,
--    dish_code string    COMMENT '菜品编码' ,
--    dish_name string    COMMENT '菜品名称' ,
--    class1_code string    COMMENT '大类code' ,
--    class1_name string    COMMENT '大类' ,
--    class2_code string    COMMENT '品类code' ,
--    class2_name string    COMMENT '品类' ,
--    class3_code string    COMMENT '细分类code' ,
--    class3_name string    COMMENT '细分类' ,
--    report_submit_time datetime    COMMENT '新菜申请时间' ,
--    report_create_time datetime    COMMENT '新菜创建时间' ,
--    report_update_time datetime    COMMENT '新菜更新时间' ,
--    report_status bigint    COMMENT '申请状态 {0:未提交 1:待审核 2:审核中 3:审核不通过 6:审核通过 7:归档}' ,
--    shelve_approve_time datetime    COMMENT '上架审批时间' ,
--    shelve_status bigint    COMMENT '上架状态：0：待上架,1：上架中，2，已上架，3已关闭' ,
--    shelve_create_time datetime    COMMENT '上架任务创建时间' ,
--    shelve_update_time datetime    COMMENT '上架任务修改时间' ,
--    shop_code string    COMMENT '门店编码' ,
--    shop_name string    COMMENT '门店名称' ,
--    market_foreign STRING    COMMENT '是否是国外' ,
--    shop_id string    COMMENT 'POS门店ID' ,
--    shop_status bigint    COMMENT 'IPMS门店上架操作状态，0:未上架操作，1：已上架' ,
--    shelve_shop_create_time datetime    COMMENT '上架门店创建时间' ,
--    shelve_shop_update_time datetime    COMMENT '上架门店更新时间' ,
--    sx_status bigint    COMMENT '上新状态' ,
--    sx_create_time datetime    COMMENT '上新创建时间' ,
--    sx_effect_time datetime    COMMENT '上新生效时间' ,
--    etl_time STRING    COMMENT 'etl_time' ,
--    adb_date STRING    COMMENT 'adb_date' ,
--    adb_time STRING    COMMENT 'adb_time' 
--)  COMMENT '新品上市流程表'
--PARTITIONED BY (ds STRING) 
--LIFECYCLE 36500;

INSERT OVERWRITE TABLE alg_prd.ads_new_dish_shelve_df PARTITION(ds='${bizdate}')
SELECT  
        UUID() AS data_id
        ,new_dish_id
        ,dish_code
        ,dish_name
        ,class1_code
        ,class1_name
        ,class2_code
        ,class2_name
        ,class3_code
        ,class3_name
        ,report_submit_time
        ,report_create_time
        ,report_update_time
        ,report_status
        ,shelve_approve_time
        ,shelve_status
        ,shelve_create_time
        ,shelve_update_time
        ,shop_code
        ,shop_name
        ,market_foreign
        ,shop_id
        ,shop_status
        ,shelve_shop_create_time
        ,shelve_shop_update_time
        ,sx_status
        ,sx_create_time
        ,sx_effect_time
        ,GETDATE() AS etl_time
        ,IF (report_update_time>shelve_update_time,report_update_time,shelve_update_time) AS adb_date--业务日期-日期
        ,TO_CHAR(IF (report_update_time>shelve_update_time,report_update_time,shelve_update_time),'yyyymmdd') AS adb_time--业务日期-字符
FROM    
alg_prd.dws_new_dish_shelve_df
WHERE   ds = '${bizdate}';