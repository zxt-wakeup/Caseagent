--odps sql 
--********************************************************************--
--创建时间:2023-03-10 10:56:19
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--DROP TABLE IF EXISTS alg_prd_dev.dws_new_dish_shelve_df;
--CREATE TABLE IF NOT EXISTS alg_prd_dev.dws_new_dish_shelve_df(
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
--    shelve_status BIGINT   COMMENT '上架状态：0：待上架,1：上架中，2，已上架，3已关闭' ,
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
--    sx_effect_time datetime    COMMENT '上新生效时间' 
--) COMMENT  '新品上市流程表'
--PARTITIONED BY (ds STRING) 
--LIFECYCLE 36500;

INSERT OVERWRITE TABLE alg_prd.dws_new_dish_shelve_df PARTITION(ds='${bizdate}')
SELECT
                     t0.id  AS  new_dish_id
                    ,t0.dish_code  
                    ,t0.dish_name
                    ,t1.class1_code
                    ,t1.class1_name
                    ,t1.class2_code
                    ,t1.class2_name
                    ,t1.class3_code
                    ,t1.class3_name
                    ,t0.submit_time AS report_submit_time
                    ,t0.create_time AS report_create_time
                    ,t0.update_time AS report_update_time
                    ,t0.status AS report_status --状态 {0:未提交 1:待审核 2:审核中 3:审核不通过 6:审核通过 7:归档}
                    ,t1.approve_time AS shelve_approve_time
                    ,t1.online_task_status AS shelve_status
                    ,t1.create_time AS shelve_create_time
                    ,t1.update_time AS shelve_update_time
                    ,t2.shop_code 
                    ,t2.shop_name
                    ,t2.market_foreign --是否国外（供应地区）0:否 1:是
                    ,t2.shop_id
                    ,t2.online_task_status AS shop_status --IPMS门店上架操作状态，0:未上架操作，1：已上架
                    ,t2.create_time AS shelve_shop_create_time
                    ,t2.update_time AS shelve_shop_update_time
                    ,cast(t3.status AS BIGINT ) AS sx_status
                    ,t3.create_time AS sx_create_time
                    ,t3.effect_time AS sx_effect_time
FROM    (
            SELECT  id
                    ,dish_code
                    ,dish_name
                    ,submit_time
                    ,create_time
                    ,update_time
                    ,status --状态 {0:未提交 1:待审核 2:审核中 3:审核不通过 6:审核通过 7:归档}
                    --shelve_id关联
            FROM    udi.src_ipms_wf_dish_report_di --新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
            WHERE   ds = '${bizdate}'
            AND     source != 4 --提报来源 2:选品上架 3:招标上架 4:新品储备 5:新品上架 6:储备上架
            AND     purpose = 2 --提报目的 1:储备 2:上架
            AND     dr = 0 --逻辑删除标记，0:正常，1:已删除
        ) t0
LEFT JOIN   (
                SELECT
                        class1_name
                        ,class1_code
                        ,class2_name
                        ,class2_code
                        ,class3_name
                        ,class3_code 
                        ,approve_time
                        ,online_task_status
                        ,business_id
                        ,shelve_id
                        ,create_time
                        ,update_time
                FROM    udi.src_ipms_wf_online_task_mange_df --上架任务管理表
                WHERE   ds = '${bizdate}'
                AND     online_task_type = 'NEW_DISH_SHELF' --上架任务类型
                AND     dr = 0 --是否删除；0：否1：是
            ) t1
ON      t0.id = t1.business_id
LEFT JOIN   (
                SELECT  shelve_id
                        ,market_foreign --是否国外（供应地区）0:否 1:是
                        ,shop_code
                        ,shop_name
                        ,shop_id
                        ,online_task_status --IPMS门店上架操作状态，0:未上架操作，1：已上架
                        ,create_time
                        ,update_time
                FROM    udi.src_ipms_wf_shelve_shop_common_di --上架门店表shelve_id=上架任务管理表shelve_id
                WHERE   ds = '${bizdate}'
                AND     dr = 0 --删除标识 0：正常 1：已删除 
            ) t2
ON      t2.shelve_id = t1.shelve_id
LEFT JOIN   (
                SELECT  relation_id
                        ,shop
                        ,status
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
                FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联新品提报表主键id
                LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                WHERE   ds = '${bizdate}'
                AND     dr = 'N' --删除标识N有效Y无效
                AND     task_type = '01' --任务类型：01上新
            ) t3
ON      t3.relation_id = t0.id
AND     t3.shop = t2.shop_name;

