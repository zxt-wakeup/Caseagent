--odps sql 
--********************************************************************--
--创建时间:2025-10-30 10:41:28
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


set odps.sql.type.system.odps2 = true;
WITH ma_type AS (
    SELECT material_code
      ,MAX(material_name) AS material_name
      ,MAX(parent_category_name) AS parent_category_name
      ,MAX(category_name) AS category_name
      ,1 flog
 FROM alg_prd.ads_jxc_material_grading_df
WHERE ds = max_pt('alg_prd.ads_jxc_material_grading_df')
  AND category_name IN ('鲜切肉','鲜活水产','鲜活海鲜')
group by material_code
)
,ps_n AS (    
    SELECT store_name,MAX(ps_store_name) AS ps_store_name
    FROM uds.ads_pub_golbal_store_basic_hf
    WHERE hs = max_pt('uds.ads_pub_golbal_store_basic_hf')
    GROUP BY store_name
)
,st AS  (
    SELECT a.pos_store_id 
          ,a.store_code   --门店code
          ,a.city_name    --城市名称
          ,ps_n.ps_store_name AS store_name   --门店名称
          ,a.manager_name   --门店经理
          ,a.manager_region_name  --大区经理
          ,ar.area  --大仓
          ,sap_store_id
          ,1 AS flog
    FROM cmdm.dim_pub_store_basic AS a
    LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS ar
           ON a.pos_store_id = ar.shop_id
          AND ar.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
    LEFT JOIN ps_n
           ON a.store_name = ps_n.store_name
    WHERE a.ds = max_pt('cmdm.dim_pub_store_basic')
      AND a.store_type = '大陆'
)
,pd_30 AS (    
        SELECT REPLACE(SUBSTR(create_time,1,10),'-','') AS adb_time
        ,a.shop_id      --门店id
        ,a.inventory_date
        ,a.material_code
        ,a.sorting_inventory
        ,a.change_amount
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
      AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '${bizdate_30}'
      AND REPLACE(SUBSTR(create_time,1,10),'-','') <= '${today}'
      AND material_code IN (SELECT material_code FROM ma_type )
)
,cnt_pd_30 AS (
    SELECT 
        a.shop_id      --门店id
        ,a.material_code
        ,count(DISTINCT adb_time) AS cnt_pd_30
    FROM pd_30 AS a 
    GROUP BY a.shop_id      --门店id
        ,a.material_code
)
,cnt_pd_true_30 AS (
    SELECT 
        a.shop_id      --门店id
        ,a.material_code
        ,count(DISTINCT adb_time) AS cnt_pd_true_30
    FROM pd_30 AS a 
    WHERE sorting_inventory IS NOT NULL
      AND inventory_date IS NOT NULL
    GROUP BY a.shop_id      --门店id
        ,a.material_code
)
,pd AS (
    SELECT adb_time
        ,a.inventory_date --盘点时间
        ,a.shop_id      --门店id
        ,a.material_code
        ,a.material_name
        ,a.sorting_inventory
        ,a.change_amount
    FROM (
        SELECT REPLACE(SUBSTR(inventory_date,1,10),'-','') AS adb_time
        ,a.inventory_date --盘点时间
        ,a.shop_id      --门店id
        ,a.material_code
        ,a.material_name
        ,a.sorting_inventory
        ,a.change_amount
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY inventory_date DESC) AS rn
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
      AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${today}'
      AND material_code IN (SELECT material_code FROM ma_type )
    ) AS a 
    WHERE rn = 1
)
,pd_biz AS (
    SELECT adb_time
        ,a.inventory_date --盘点时间
        ,a.shop_id      --门店id
        ,a.material_code
        ,a.material_name
        ,a.sorting_inventory
        ,a.change_amount
    FROM (
        SELECT REPLACE(SUBSTR(inventory_date,1,10),'-','') AS adb_time
        ,a.inventory_date --盘点时间
        ,a.shop_id      --门店id
        ,a.material_code
        ,a.material_name
        ,a.sorting_inventory
        ,a.change_amount
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY inventory_date DESC) AS rn
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
      AND REPLACE(SUBSTR(inventory_date,1,10),'-','') <= '${bizdate}'
      AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_7}'
      AND material_code IN (SELECT material_code FROM ma_type )
    ) AS a 
    WHERE rn = 1
)
,ls AS (
    SELECT a.shop_id,
         a.material_code,
         ROUND(SUM(IF(a.change_type = 'ADD_ORDER_GOODS',a.change_amount,0)), 4) AS open_amount,
         ROUND(SUM(IF(a.change_type = 'REDUCE_SALE',a.change_amount,0)), 4) AS sale_amount,
         ROUND(SUM(IF(a.change_type IN ('SCM_COLLECT_TYPE_02','RETURN_OCCUPIED'
         ,'SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07','SCM_COLLECT_TYPE_NEW_01'
         ,'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03','SCM_COLLECT_TYPE_NEW_04'
         ,'SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07'
         ,'SCM_COLLECT_TYPE_NEW_08','REDUCE_INNER_RECEIVE'
         ,'POS_ADD_INVENTORY_REVERSE'),a.change_amount,0)), 4) AS not_sell_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    LEFT JOIN pd
        ON a.shop_id = pd.shop_id
        AND pd.adb_time = '${today}'
        AND a.material_code = pd.material_code
    LEFT JOIN pd_biz
        ON a.shop_id = pd_biz.shop_id
        --AND pd_biz.adb_time = '${bizdate}'
        AND a.material_code = pd_biz.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= pd_biz.inventory_date
        AND a.change_time <= pd.inventory_date
        AND a.change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE','REDUCE_GOODS_REFUND'
                'SCM_COLLECT_TYPE_02','POS_ADD_INVENTORY_REVERSE','RETURN_OCCUPIED','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07','SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03','SCM_COLLECT_TYPE_NEW_04','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_NEW_08','REDUCE_INNER_RECEIVE') 
    GROUP BY a.shop_id,
         a.material_code
)
,pr AS (
        -- 获取物料移动成本价
        SELECT SUBSTR(matnr,12,7) AS material_code -- 物料编码
                ,bwkey AS sap_store_id -- sap编码
                ,verpr AS material_price -- 价格
        FROM udi.ods_caiwu_mbew_di
        WHERE ds = max_pt('udi.ods_caiwu_mbew_di')
)
------损耗率
,loss AS (SELECT material_code,MAX(loss_rate) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code)
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_di PARTITION (ds = '${today}')
SELECT '${today}' AS date_time
      ,st.pos_store_id AS shop_id
      ,st.store_code   --门店code
      ,st.city_name    --城市名称
      ,st.store_name   --门店名称
      ,st.manager_name   --门店经理
      ,st.manager_region_name  --大区经理
      ,st.area  --大仓
      ,ma_type.material_code    --物料编码
      ,ma_type.material_name    --物料名称
      ,ma_type.parent_category_name --物料分类
      ,ma_type.category_name    --物料二级分类
      ,IF(pd.inventory_date IS NOT NULL,'是','否') AS if_inventory --是否盘点
      ,pd_biz.inventory_date AS biz_inventory_date --前日盘点时间
      ,pd.inventory_date AS tod_inventory_date --当日盘点时间
      ,pd_biz.sorting_inventory AS biz_sorting_inventory --前日盘点结果
      ,pd.sorting_inventory AS tod_sorting_inventory --当日盘点结果
      ,ls.open_amount  --开货收货入库
      ,pd.change_amount AS diff_amount --盘点差异
      ,pr.material_price --物料单价
      ,(NVL(pd_biz.sorting_inventory,0) 
        + NVL(ls.open_amount,0) 
        - NVL(pd.sorting_inventory,0)) AS actual_use  --实际耗用量 前日盘点结果+开货收货入库-当日盘点结果
      ,ls.sale_amount  --订单销售出库
      ,ABS(IF(pd.change_amount<0,pd.change_amount,0)) AS inventory_lose      --盘亏数量
      ,IF(pd.change_amount>0,pd.change_amount,0) AS inventory_profit    --盘盈数量
      ,ABS(IF(pd.change_amount<0,pd.change_amount,0))
        /(NVL(pd_biz.sorting_inventory,0) + NVL(ls.open_amount,0) - NVL(pd.sorting_inventory,0)) 
        AS extra_loss --额外损耗率 盘亏数量绝对值/实际耗用量*100%
      ,loss.loss_rate  --理论损耗率
      ,ls.not_sell_amount  --非售卖场景耗用量 订单退货入库/开货退货出库/退货预占/领用/门店上报废弃出库
      ,IF(ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0)>0
            ,0
            ,ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0))
        AS sell_inventory_lose  --剔除非售卖后盘亏数量 盘亏数量-非售卖场景耗用量，大于0为0，小于0则为该结果
      ,ABS(IF(ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0)>0
            ,0
            ,ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0)))
            /(NVL(pd_biz.sorting_inventory,0) + NVL(ls.open_amount,0) - NVL(pd.sorting_inventory,0))
            AS sell_loss_rate  --剔除非售卖额外损耗率
      ,pr.material_price*(NVL(pd_biz.sorting_inventory,0) 
        + NVL(ls.open_amount,0) 
        - NVL(pd.sorting_inventory,0)) AS sale_sell_amount --销售金额 物料单价*实际耗用量
      ,pr.material_price*
        IF(pd.change_amount<0,pd.change_amount,0) AS lose_amount --盘亏金额 物料单价*盘亏数量
      ,pr.material_price*
        IF(pd.change_amount>0,pd.change_amount,0) AS profit_amount --盘盈金额 物料单价*盘盈数量
      ,NVL(pr.material_price*
        IF(pd.change_amount<0,pd.change_amount,0),0)
        +
       NVL(pr.material_price*
        IF(pd.change_amount>0,pd.change_amount,0),0) AS comp_amount  --盘盈亏金额
      ,pr.material_price*
       IF(ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0)>0
            ,0
            ,ABS(IF(pd.change_amount<0,pd.change_amount,0)) - NVL(ls.not_sell_amount,0))
        AS sell_loss_rate_amount --剔除非售卖盘亏金额 物料单价*剔除非售卖后盘亏数量
      ,cnt_pd_30.cnt_pd_30  --应盘点天数 下发盘点任务的天数
      ,cnt_pd_true_30.cnt_pd_true_30 --已盘点天数 实际盘点的天数
      ,unit.material_base_unit_code --单位
FROM st  
LEFT JOIN ma_type
       ON st.flog = ma_type.flog
    JOIN pd
       ON st.pos_store_id = pd.shop_id
      AND ma_type.material_code = pd.material_code
      AND pd.adb_time = '${today}'
LEFT JOIN pd_biz
       ON st.pos_store_id = pd_biz.shop_id
      AND ma_type.material_code = pd_biz.material_code
      AND pd_biz.adb_time = '${bizdate}'
LEFT JOIN ls
       ON pd.shop_id = ls.shop_id
      AND pd.material_code = ls.material_code
LEFT JOIN pr  
      ON st.sap_store_id = pr.sap_store_id
     AND ma_type.material_code = pr.material_code
LEFT JOIN loss
      ON ma_type.material_code = loss.material_code
LEFT JOIN cnt_pd_30
      ON st.pos_store_id = cnt_pd_30.shop_id
     AND ma_type.material_code = cnt_pd_30.material_code
LEFT JOIN cnt_pd_true_30
      ON st.pos_store_id = cnt_pd_true_30.shop_id
     AND ma_type.material_code = cnt_pd_true_30.material_code
LEFT JOIN (
    SELECT material_code,MAX(material_base_unit_code) AS material_base_unit_code
    FROM uds.ads_supply_scm_material_unit_conversion_view_df
    WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
    GROUP BY material_code
    ) AS unit
      ON ma_type.material_code = unit.material_code
;
