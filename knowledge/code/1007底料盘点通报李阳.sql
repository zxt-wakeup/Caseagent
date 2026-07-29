--odps sql 
--********************************************************************--
--创建时间:2023-10-07 10:42:46
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--一、盘点频次
--当前北京西安两个区域，固定频次为一三五。有两家门店特殊，北京八十二店周三盘点，西安二十九店周一盘点。
--二、通报目标
--①未盘点预警：通过预警通报提醒门店及时盘点
--主要是看通报时有无完成盘点任务
--问题：当前未要求门店什么时候完成，盘点时间是22点截止。可22点30通报。

udi.ods_chain_scm_inventory_count_details_df

    INNER JOIN(
        -- 只关注酒水差异
        SELECT material_code
                ,parent_category_id
                ,parent_category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
            AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
            AND material_code NOT IN('4028846','4018490','4733334','4026907','4030353','4025630','4027826','4769583','4021261','4025632','4039133')
    )temp1
    ON temp.material_code = temp1.material_code

--盘点
--src_chain_scm_inventory_count_details_time11_df
--收货
--src_chain_scm_receive_bill_detail_time11_df




WITH tb AS (SELECT receive_bill_id,material_id --未收货
            ,MAX(NVL(receive_time,'9999-01-01 00:00:00')) AS receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df 
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
,tb2 AS (   SELECT   info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,MAX(receive_time) AS receive_time
            FROM tb AS detail
            JOIN(
                select * 
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate_1}'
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
,pd AS (SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
              ,main.store_name -- 门店名称
              ,main.store_code -- 门店编码
              ,main.manager_fmy_name -- 家族长
              ,main.manager_region_name -- 大区经理
              ,inventory.material_code --盘点物料
              ,inventory.inventory_date_last --最晚盘点时间
              ,num.total_less_amonut -- 盘亏差异
              ,num.total_more_amonut -- 盘盈差异
              ,ABS(num.total_less_amonut) + ABS(num.total_more_amonut) AS total_diff -- 盘盈差异
              ,GETDATE() AS etl_time
              ,main.store_status_code -- 门店营业状态
              ,main.city_name -- 城市名称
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
            LEFT OUTER JOIN(
                -- 计算门店提交的盘点物料全集
                SELECT shop_id -- pos门店id
                        ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
                        ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
                        ,material_code -- 当日盘点物料
                FROM udi.src_chain_scm_inventory_count_details_time11_df
                WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
                    --AND shop_name = '北京四十五店'
                    --AND shop_id = 'C133541920000000A60000000016E000'
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
                GROUP BY shop_id,material_code
            )inventory
            ON main.pos_store_id = inventory.shop_id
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
                --INNER JOIN( --只关注店物料白名单差异
                --)temp1
                --ON temp.material_code = temp1.material_code
                GROUP BY temp.shop_id,temp.material_code
            )num 
            ON main.pos_store_id = num.shop_id
            AND inventory.material_code = num.material_code
            WHERE WEEKDAY(TO_DATE('${today}' , 'yyyymmdd')) IN ('0','2','4')
)
SELECT pd.adb_time -- 业务日期
      ,pd.store_code -- 门店编码
      ,pd.store_name -- 门店名称
      ,pd.manager_fmy_name -- 家族长
      ,pd.manager_region_name -- 大区经理
      ,pd.material_code --盘点物料
      ,pd.inventory_date_last --最晚盘点时间
      ,pd.total_less_amonut -- 盘亏差异
      ,pd.total_more_amonut -- 盘盈差异
      ,pd.total_diff -- 盘盈差异
      ,pd.store_status_code -- 门店营业状态
      ,pd.city_name -- 城市名称
      ,IF(tb2.material_id IS NOT NULL,1,0) AS if_case
FROM pd
LEFT JOIN tb2
       ON pd.store_code = tb2.store_code
      AND pd.material_code = tb2.material_id
      AND tb2.receive_time > pd.inventory_date_last
WHERE EXISTS(SELECT 1 
             FROM alg_prd.ods_jxc_inventory_whitelist_df AS b 
            WHERE pd.store_name = b.store_name
              AND b.ds = MAX_PT('alg_prd.ods_jxc_inventory_whitelist_df')
              AND pd.material_code = b.material_code
            )
--AND pd.store_name = '北京新四店'
;




WITH tb AS (SELECT receive_bill_id,material_id --未收货
            ,MAX(NVL(receive_time,'9999-01-01 00:00:00')) AS receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df 
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
SELECT   info.store_code --门店编码
        ,info.store_name  --门店名称
        ,detail.material_id --物料编码 
        ,MAX(NVL(receive_time,0)) AS receive_time
FROM tb AS detail
JOIN(
	select * 
	from udi.src_chain_scm_receive_bill_time11_df 
    WHERE ds = '${bizdate}'
      AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate_1}'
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
;

SELECT receive_bill_id,material_id
            ,SUM(NVL(order_num,0)) AS material_num -- 物料数量
            ,MAX(NVL(receive_time,0)) AS receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df 
    WHERE ds = '${bizdate}'
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id