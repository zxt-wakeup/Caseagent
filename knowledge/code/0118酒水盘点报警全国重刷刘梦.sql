--@exclude_input=alg_prd.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=alg_prd.ads_jxc_scm_open_new_cycle_configuration_df
--@exclude_input=alg_prd.inventory
--@exclude_input=alg_prd.tb
--@exclude_input=alg_prd.tb2
--@exclude_input=alg_prd.pd
--@exclude_input=alg_prd.ads_jxc_material_grading_df
--@exclude_input=udi.src_chain_scm_inventory_count_details_time11_df
--@exclude_input=alg_prd.ods_jxc_inventory_whitelist_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-10-08 15:03:12
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（盘点报警提醒）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH st_mat AS ( --开货频率配置表
        SELECT st.store_code
              ,a.material_code
              ,a.pos_store_id
        FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df AS a
        JOIN (SELECT a.store_code
                                ,a.pos_store_id 
                            FROM cmdm.dim_pub_store_basic AS a
                            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
                    ON a.pos_store_id = st.pos_store_id
        WHERE ds = MAX_PT('alg_prd.ads_jxc_scm_open_new_cycle_configuration_df')
        AND NOT EXISTS ( --排除黑名单
                        SELECT
                            1 
                        FROM
                            alg_prd.src_jxc_scm_open_goods_shop_material_df y
                        WHERE
                            st.pos_store_id = y.shop_id 
                            AND a.material_code = y.material_code 
                            AND y.black_list_status = 1 
                            AND y.deleted = 0 
                            AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                            ) 
)
,tb AS (SELECT receive_bill_id,material_id --未收货
            ,MAX(NVL(receive_time,'9999-01-01 00:00:00')) AS receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df --收货单明细
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        --AND receive_bill_id = '1726642210845945856'
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
,tb2 AS (   
        SELECT   info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,MAX(NVL(receiving_time,'9999-01-01 00:00:00')) AS receive_time
            FROM tb AS detail --获取最大收货时间
            JOIN(
                select * 
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate}'
            )main 
            ON main.receive_bill_id = detail.receive_bill_id 
            LEFT OUTER JOIN(
                SELECT pos_store_id -- pos门店
                    ,store_code --门店编码
                    ,store_name  --门店名称
                FROM cmdm.dim_pub_store_basic
                WHERE ds = '${bizdate}'
            )info
            ON main.shop_id = info.pos_store_id
            GROUP BY info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
)
,inventory AS (-- 计算门店提交的盘点物料全集
                SELECT shop_id -- pos门店id
                        ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
                        ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
                        ,material_code -- 当日盘点物料
                FROM udi.src_chain_scm_inventory_count_details_time11_df AS a--获取当日盘点物料
                WHERE ds = '${bizdate}'
                    --AND shop_name = '北京七十五店'
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
                GROUP BY shop_id,material_code)
,pd AS (
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
              ,main.store_name -- 门店名称
              ,main.store_code -- 门店编码
              ,main.manager_fmy_name -- 家族长
              ,main.manager_region_name -- 大区经理
              ,bmd.own_category_name --盘点物料分类
              ,bmd.material_code --盘点物料
              ,bmd.material_name --盘点物料
              ,inventory.inventory_date_last --最晚盘点时间
              ,CAST(inventory2.sorting_inventory AS DOUBLE) AS sorting_inventory --最晚盘点剩余库存
              ,num.total_less_amonut -- 盘亏差异
              ,num.total_more_amonut -- 盘盈差异
              ,ABS(num.total_less_amonut) + ABS(num.total_more_amonut) AS total_diff -- 盘盈差异
              ,GETDATE() AS etl_time
              ,main.store_status_code -- 门店营业状态
              ,bmd.is_ct AS city_name -- 城市名称
            FROM(
                -- 存储全量门店信息
                SELECT pos_store_id -- pos门店id
                        ,store_code -- 门店名称
                        ,store_name -- 门店编码
                        ,manager_fmy_name -- 管理家族长姓名
                        ,manager_region_name -- 管理大区姓名
                        ,manager_name -- 店经理姓名
                        ,store_status_code -- 营业状态
                        ,city_name -- 城市名称
                FROM cmdm.dim_pub_store_basic 
                WHERE ds = '${bizdate}'
                    AND store_type = '大陆' 
            )main
            JOIN (SELECT b.shop_name AS store_name
                        ,b.city_name AS is_ct
                        ,c.material_code
                        ,b.own_category_name
                        ,MAX(c.material_name) AS material_name
                    FROM alg_prd.src_jxc_scm_stock_task_new_df AS a
                    JOIN alg_prd.src_jxc_scm_stock_task_shop_new_df AS b
                    ON b.ds = '${bizdate}'
                    AND a.task_code = b.task_code
                    JOIN alg_prd.ads_jxc_material_grading_df AS c
                    ON b.own_category_id = c.parent_category_id
                    AND c.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
                    WHERE a.task_type = '日常盘点'
                    AND a.ds = '${bizdate}'
                    AND REPLACE(SUBSTR(a.task_begin_time,1,10),'-','') = '${today}'
                    AND EXISTS(SELECT 1
                                FROM st_mat
                                WHERE b.shop_id = st_mat.pos_store_id
                                AND c.material_code = st_mat.material_code
                                )
                    GROUP BY b.shop_name
                        ,b.city_name
                        ,c.material_code
                        ,b.own_category_name
                ) AS bmd
              ON main.store_name = bmd.store_name
            LEFT OUTER JOIN inventory
             ON main.pos_store_id = inventory.shop_id
            AND bmd.material_code = inventory.material_code
            LEFT OUTER JOIN(
                -- 计算门店提交的盘点物料剩余
                SELECT shop_id -- pos门店id
                        ,material_code -- 当日盘点物料
                        ,sorting_inventory
                FROM udi.src_chain_scm_inventory_count_details_time11_df AS aa
                WHERE ds = '${bizdate}'
                    --AND shop_name = '北京四十五店'
                    AND EXISTS(SELECT 1
                                FROM inventory AS bb
                                WHERE aa.shop_id = bb.shop_id
                                  AND aa.material_code = bb.material_code
                                  AND aa.inventory_date = bb.inventory_date_last
                                )
                    --AND shop_id = 'C133541920000000A60000000016E000'
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
            )inventory2
             ON main.pos_store_id = inventory2.shop_id
            AND bmd.material_code = inventory2.material_code
            LEFT OUTER JOIN(
                -- 计算门店盘盈盘亏数量总和
                SELECT temp.shop_id,temp.material_code
                        ,ROUND(SUM(CASE 
                                WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                                ELSE 0
                            END),2) AS total_less_amonut -- 盘亏差异
                        ,ROUND(SUM(CASE 
                                WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                                ELSE 0
                            END),2) AS total_more_amonut -- 盘盈差异
                FROM(
                    SELECT shop_id
                            ,material_code
                            ,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
                    FROM udi.src_chain_scm_inventory_count_details_time11_df
                    WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
                    --AND shop_name = '北京四十五店'
                        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
                    GROUP BY shop_id
                            ,material_code
                )temp
                GROUP BY temp.shop_id,temp.material_code
            )num 
            ON main.pos_store_id = num.shop_id
            AND bmd.material_code = num.material_code
        WHERE (own_category_name IN ('火锅底料','保鲜','常温','冷冻','果蔬')
            OR (own_category_name = '酒水'
                --AND main.store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安五十八店',
                --                        '西安三十三店','西安四十二店','西安十五店','西安二十九店','西安六店','西安十九店',
                --                        '西安二十店','西安二十二店','西安三十四店','西安三十六店','西安五十三店','西安九店',
                --                        '西安十店','西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店',
                --                        '西安四十六店','西安四十八店','西安五十五店','西安六十店','西安六十四店','宝鸡一店',
                --                        '西安二十八店','西安四十九店','北京八十二店','北京一百零八店','北京三店','北京十一店',
                --                        '北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店','北京五十一店',
                --                        '北京五十五店','北京九十三店','北京七十五店','天津六店','天津八店','天津二十四店',
                --                        '天津二十八店','天津三十店','秦皇岛二店','唐山二店','天津三店','天津九店','天津十店',
                --                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','沧州一店',
                --                        '黄骅一店','唐山一店','唐山三店','天津四店','天津五店','天津七店','天津十五店',
                --                        '天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店','天津三十二店',
                --                        '天津三十五店',
                --                        ----------1205第二批-----------
                --                        '秦皇岛一店','天津三十六店','天津十九店','迁安一店',
                --                        '任丘一店','唐山六店','天津一店','天津十三店',
                --                        '天津二十七店','天津三十一店','武汉三十七店','漳州二店'
                --                        )
                )
            )
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_jxc_inventory_alarm_df_v2 PARTITION (ds = '${bizdate}')
SELECT pd.adb_time -- 业务日期
      ,pd.store_code -- 门店编码
      ,pd.store_name -- 门店名称
      ,pd.manager_fmy_name -- 家族长
      ,pd.manager_region_name -- 大区经理
      ,pd.own_category_name --盘点物料分类
      ,pd.material_code --盘点物料编码
      ,pd.material_name --盘点物料名称
      ,pd.inventory_date_last --最晚盘点时间
      ,pd.sorting_inventory   --最晚盘点剩余库存
      ,pd.total_less_amonut -- 盘亏差异
      ,pd.total_more_amonut -- 盘盈差异
      ,pd.total_diff -- 盘盈差异
      ,pd.store_status_code -- 门店营业状态
      ,pd.city_name -- 城市名称
      ,IF(tb2.material_id IS NOT NULL,1,0) AS if_case --是否盘点早于收货
FROM pd
LEFT JOIN tb2
       ON pd.store_code = tb2.store_code
      AND pd.material_code = tb2.material_id
      AND tb2.receive_time > pd.inventory_date_last
;


SELECT store_name
      ,material_name
      ,'盘点早于收货' AS yy
      ,city_name
  FROM alg_prd_dev.ads_jxc_inventory_alarm_df_v2
  WHERE ds = '${bizdate}'
  AND if_case = 1
  AND material_type = '酒水'
  ORDER BY store_name
;