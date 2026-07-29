--odps sql 
--********************************************************************--
--创建时间:2023-05-18 18:00:03
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM uds.ads_itm_total_pos_abnormal_reason_di


SELECT id,table_bill_id,shop_id,dish_id,quantity
        FROM udi.src_pos_pro_dish_list_detail_hi
        WHERE ds = '${bizdate}'
        		AND dr = 'N'
                AND dish_abnormal_status != 'retreat'
                AND dish_type != '2'
                AND dish_type != '4'
                AND dish_name NOT LIKE '%服务员看台%'
                AND dish_name NOT LIKE '%未使用饮料%'
                AND dish_name NOT LIKE '%自选饮料%'
                AND dish_name NOT LIKE '%自选小料%'    
                AND dish_name NOT LIKE '%清水锅%'  
                AND dish_name NOT LIKE '%未使用小料%'    
;

SELECT *
        FROM udi.src_pos_pro_dish_list_detail_hi
        WHERE ds = '${bizdate}'
        		AND dr = 'N'
                AND dish_abnormal_status != 'retreat'
                AND dish_type != '2'
                AND dish_type != '4'
                AND dish_name NOT LIKE '%服务员看台%'
                AND dish_name NOT LIKE '%未使用饮料%'
                AND dish_name NOT LIKE '%自选饮料%'
                AND dish_name NOT LIKE '%自选小料%'    
                AND dish_name NOT LIKE '%清水锅%'  
                AND dish_name NOT LIKE '%未使用小料%'   
        AND table_bill_id IN ('5C13184C19FD7838020040FF41570000')
        ;

SELECT *
FROM uds.ads_itm_total_pos_abnormal_order_di
WHERE ds > 0 
  AND pos_id IN ('5C13184C19FD7838020040FF41570000'
                ,'5C1456C76ABF156B020040FEC1810000'
                ,'5C14D6B69081BBF203448EDF63CB8000')
;



    -- 获取当天0点到22点之间所有的菜品销售数据
    SELECT t_dish.id AS order_dish_id -- 菜品维表主键
            ,t_dish.table_bill_id AS pos_id
            ,t_dish.shop_id -- 门店id
            ,t_dish.dish_id
            ,t_table.bill_time -- 结账时间
            ,t_dish.quantity
    FROM(
        SELECT id,table_bill_id,shop_id,dish_id,quantity
        FROM udi.src_pos_pro_dish_list_detail_hi
        WHERE ds = '${bizdate}'
        		AND dr = 'N'
                AND dish_abnormal_status != 'retreat'
                AND dish_type != '2'
                AND dish_type != '4'
                AND dish_name NOT LIKE '%服务员看台%'
                AND dish_name NOT LIKE '%未使用饮料%'
                AND dish_name NOT LIKE '%自选饮料%'
                AND dish_name NOT LIKE '%自选小料%'    
                AND dish_name NOT LIKE '%清水锅%'  
                AND dish_name NOT LIKE '%未使用小料%'          
    )t_dish
    INNER JOIN(
        SELECT id,busi_date,FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)) AS bill_time
        FROM udi.src_pos_pro_table_bill_hi
        WHERE ds = '${bizdate}'
            AND dr = 'N'
    		AND pay_status = '2' -- 只要已支付的账单
            AND TO_CHAR(FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)),'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
            AND TO_CHAR(FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)),'HH') <= '22'
    )t_table
    ON t_dish.table_bill_id = t_table.id
    WHERE t_dish.table_bill_id = '5C13184C19FD7838020040FF41570000'


SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务时间
        ,t_pos.shop_id -- 门店id
        ,t_shop.store_name -- 门店名称
        ,t_pos.order_dish_id -- 菜品表主键
        ,t_pos.dish_id -- 菜品id
        ,t_pos.quantity -- 销售数量
        ,t_pos.pos_id -- 账单id
        ,t_pos.bill_time -- 结账时间
        ,GETDATE() AS etl_time -- 数据写入时间
        ,dish_info.dish_code
FROM(
    -- 获取当天0点到22点之间所有的菜品销售数据
    SELECT t_dish.id AS order_dish_id -- 菜品维表主键
            ,t_dish.table_bill_id AS pos_id
            ,t_dish.shop_id -- 门店id
            ,t_dish.dish_id
            ,t_table.bill_time -- 结账时间
            ,t_dish.quantity
    FROM(
        SELECT id,table_bill_id,shop_id,dish_id,quantity
        FROM udi.src_pos_pro_dish_list_detail_hi
        WHERE ds = '${bizdate}'
        		AND dr = 'N'
                AND dish_abnormal_status != 'retreat'
                AND dish_type != '2'
                AND dish_type != '4'
                AND dish_name NOT LIKE '%服务员看台%'
                AND dish_name NOT LIKE '%未使用饮料%'
                AND dish_name NOT LIKE '%自选饮料%'
                AND dish_name NOT LIKE '%自选小料%'    
                AND dish_name NOT LIKE '%清水锅%'  
                AND dish_name NOT LIKE '%未使用小料%'          
    )t_dish
    INNER JOIN(
        SELECT id,busi_date,FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)) AS bill_time
        FROM udi.src_pos_pro_table_bill_hi
        WHERE ds = '${bizdate}'
            AND dr = 'N'
    		AND pay_status = '2' -- 只要已支付的账单
            AND TO_CHAR(FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)),'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
            AND TO_CHAR(FROM_UNIXTIME(CAST(bill_time/1000 AS BIGINT)),'HH') <= '22'
    )t_table
    ON t_dish.table_bill_id = t_table.id
)t_pos
LEFT OUTER JOIN(
    -- 海豹的出库流水
    SELECT extend_item_id AS pos_id -- pos订单id
            ,dish_id
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = '${bizdate}'
        AND change_type = 'REDUCE_SALE'
)t_change
ON t_pos.pos_id = t_change.pos_id
    AND t_pos.dish_id = t_change.dish_id
LEFT OUTER JOIN(
    SELECT pos_store_id,store_name
    FROM cmdm.dim_pub_store_basic_lite 
    WHERE ds = '${bizdate}'
)t_shop
ON t_pos.shop_id = t_shop.pos_store_id
LEFT OUTER JOIN(
    -- 获取菜品编码和菜品id的关系
    SELECT dish_code,dish_id
    FROM cmdm.dim_itm_dish
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
    GROUP BY dish_code,dish_id
)dish_info  
ON t_pos.dish_id = dish_info.dish_id
WHERE (t_change.pos_id IS NULL OR t_change.dish_id IS NULL)
AND t_pos.pos_id = '5C13184C19FD7838020040FF41570000'
AND NOT EXISTS(SELECT 1
        FROM cmdm.dim_itm_dish AS pc
        WHERE pc.ds = MAX_PT('cmdm.dim_itm_dish')
          AND pc.dish_id = t_pos.dish_id
          AND pc.dish_type = '4' 
        )
;

SELECT *
FROM uds.ads_itm_total_pos_abnormal_order_di
WHERE ds = 20230516
  AND pos_id = '5C13184C19FD7838020040FF41570000'
;


SELECT *
FROM udi.src_pos_pro_dish_list_detail_hi
        WHERE ds = '${bizdate}'
        		AND dr = 'N'
  AND dish_id = '550F480162686F59000163E163B6C001'

 -- 获取菜品编码和菜品id的关系
SELECT *
FROM cmdm.dim_itm_dish
WHERE ds = MAX_PT('cmdm.dim_itm_dish')
  --AND dish_code = '1000000192'
  --AND store_name = '三亚二店'
  AND dish_id = '550F480162686F59000163E163B6C001'
;