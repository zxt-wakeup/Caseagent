--odps sql 
--********************************************************************--
--创建时间:2023-03-24 09:35:55
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--笛卡尔积插入未来七天的日期
WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') 
    )
--INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION (ds='${bizdate}',source='pocket')
SELECT * FROM (
--1.合并 新品上架 和 门店上架 的数据 2.并入数据模型 并去重 union
SELECT  /*+ MAPJOIN(t6) */
        store_code
        --,dish_code
        ,dish_unicode
        ,forecast_date
        ,0.01 AS forecast_qty
        ,'' AS calc_log
        ,'type_model_' || '${bizdate}' || '.pkl' AS version
FROM    (
            ---1.0新品上架模型
            SELECT  store_code
                    --,t0.dish_code --
                    ,short_code AS dish_unicode
                    ,sx_effect_time --预计要卖的时间
                    ,'新品上架' AS LABEL
            FROM    (
                        SELECT  dish_code
                                ,shop_id
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
                        WHERE   ds = '${bizdate}'
                        AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
                        AND     market_foreign = 0 --国内
                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
                        ORDER BY sx_create_time DESC
                    ) t0 --关联菜品维表用shop_id=pos_store_id转换得到store_code
            LEFT JOIN   (
                            SELECT  pos_store_id
                                    ,store_code
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds = ${bizdate}
                            GROUP BY pos_store_id
                                     ,store_code
                        ) t1
            ON      t0.shop_id = t1.pos_store_id
            LEFT JOIN   (
                            SELECT  dish_code
                                    ,product_id
                            FROM    udi.src_ipms_wf_dish_report_di --新品表找product_id
                            WHERE   ds = '${bizdate}'
                        ) a
            ON      a.dish_code = t0.dish_code
            LEFT JOIN   (
                            --找dish_unicode
                            SELECT  unique_code --为dish_code
                                    ,short_code --为dish_unicode
                                    ,dish_id --关联product_id产品基本信息ID
                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                            WHERE   ds = '${bizdate}'
                            AND     dr = 0
                        ) b
            ON      b.unique_code = t0.dish_code
            AND     b.dish_id = a.product_id

            UNION 
            
            ---2.0门店上架模型，需要找到菜品表里没有的store_code和dish_unicode
            SELECT  t4.store_code
                    --,t2.dish_code --
                    ,dish_unicode
                    ,effect_time
                    ,'门店上架' AS LABEL
            FROM    (
                        SELECT  id
                                ,dish_code
                        FROM    udi.src_ipms_wf_dish_shelf_shop_df --门店上架数据信息表
                        WHERE   ds = ${bizdate}
                        AND     dr = 0 --不删除
                        AND     approval_status = 6 --上架成功
                    ) t2
            LEFT JOIN   (
                            SELECT  relation_id
                                    ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
                                    ,shop
                            FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联门店上架数据信息表id
                            LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                            WHERE   ds = '${bizdate}'
                            AND     dr = 'N'
                        ) t3
            ON      t2.id = t3.relation_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,store_type
                            FROM    cmdm.dim_pub_store_basic --店铺表
                            WHERE   ds = '${bizdate}'
                        ) t4
            ON      t3.shop = t4.store_name
            LEFT JOIN   (
                            SELECT  dish_code
                                    ,dish_unicode
                            FROM    cmdm.dim_itm_dish --菜品维表找dish_unicode
                            WHERE   ds = ${bizdate}
                            AND     store_code IS NOT NULL 
                            GROUP BY dish_code
                                     ,dish_unicode

                        ) c
            ON      c.dish_code = t2.dish_code
            WHERE   store_type = '大陆'
            AND     TO_CHAR(effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的 
            AND     dish_unicode != ''                     
        ) t5
,       t_date t6
) d
WHERE NOT EXISTS 
(SELECT 1 FROM cmdm.dim_itm_dish f WHERE ds = ${bizdate} AND is_delete = 'N' AND is_sale = 'Y' AND f.store_code = d.store_code AND f.dish_unicode = d.dish_unicode ) ;