--odps sql 
--********************************************************************--
--创建时间:2023-03-13 09:48:12
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--用的是申请时间
--SELECT  new_dish_id
--                ,dish_code
--                ,dish_name
--                ,TO_CHAR(report_submit_time,'yyyy-mm-dd hh:mm:ss')
--                ,report_status
--                ,ds
--        FROM    alg_prd.dws_new_dish_shelve_df
--        WHERE   ds = {bizdate}
--        AND     TO_CHAR(report_submit_time,'yyyymmdd') = {bizdate}
--        ORDER BY report_submit_time DESC
--;

--用的创建时间，昨日上新的数据
SELECT  t0.new_dish_id
        ,t0.dish_code
        ,t0.dish_name
        ,t0.shop_name
        ,t0.shop_name_amount
        ,TO_CHAR(t0.sx_create_time,'yyyy-mm-dd hh:mm:ss') as sx_create_time
        ,t1.creator_name AS creator_name--"创建人"
        ,t0.sx_status
        ,t0.ds
FROM    (
            SELECT  new_dish_id
                    ,dish_code
                    ,dish_name
                    ,CONCAT_WS(',',COLLECT_SET(shop_name)) AS shop_name
                    ,COUNT(shop_name) AS shop_name_amount--"上新门店数量"
                    ,sx_create_time
                    ,CASE   WHEN sx_status = 6 THEN 'POS处理成功'
                            WHEN sx_status = 0 THEN '待执行'
                            WHEN sx_status = 1 THEN '失败'
                            WHEN sx_status = 2 THEN '成功'
                            WHEN sx_status = 3 THEN '启动'
                            WHEN sx_status = 4 THEN '暂停'
                            WHEN sx_status = 5 THEN '停止'
                            ELSE '异常'
                    END AS sx_status
                    ,ds
            FROM    alg_prd.dws_new_dish_shelve_df
            WHERE   ds = ${bizdate}
            AND     TO_CHAR(sx_create_time,'yyyymmdd') = ds
            AND     market_foreign = 0 --是否国外（供应地区）0:否 1:是
            GROUP BY new_dish_id
                     ,dish_code
                     ,dish_name
                     ,sx_create_time
                     ,sx_status
                     ,ds
            ORDER BY sx_create_time DESC
        ) t0
LEFT JOIN   (
                SELECT  relation_id
                        ,creator_name
                FROM    udi.ods_ipms_wf_task_record_df
                WHERE   ds = ${bizdate}
                AND     dr = 'N' 
                AND     task_type = '01' 
                GROUP BY relation_id
                        ,creator_name
            ) t1
ON      t0.new_dish_id = t1.relation_id
ORDER BY sx_create_time DESC
;