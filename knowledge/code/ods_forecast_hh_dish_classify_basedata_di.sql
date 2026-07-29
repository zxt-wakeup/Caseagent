--odps sql 
--********************************************************************--
--创建时间:2022-09-15 15:55:50
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with time_slot_tmp AS (
    SELECT 
        time_slot
    FROM (SELECT "0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23" as aaa)
    LATERAL VIEW EXPLODE (split(aaa,",")) time_slot as time_slot
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_hh_dish_classify_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,d.area_city_id
    ,d.area_level
    ,d.pro_id
    ,if(d.mj_store_id is not null,1,0) as is_mj
    ,e.day_of_week
    ,a.time_slot
    ,a.ds as busi_date
    ,a.dish_type_children_code
    ,sum(nvl(b.saleQuantity,0)) AS saleQuantity
    ,GETDATE()
FROM(
    SELECT  
        /* + mapjoin(b) */
        store_code
        ,mdm_dish_id
        ,dish_code
        ,standard_code
        ,time_slot
        ,ds
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_name
    FROM cmdm.dim_itm_dish a 
    LEFT JOIN time_slot_tmp b 
    WHERE ds = '${bizdate}' 
    AND is_sale = 'Y'
    AND is_delete = 'N'
    -- AND store_code = '116848'
    AND dish_type_children_name IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类','套餐类')
    ) a
LEFT JOIN (
    SELECT 
        pos.pos_id
        ,dish_full_name
        ,pos.store_code
        ,pos.busi_date
        ,pos.time_slot
        ,ord.dish_connect_stan_id
        ,ord.saleQuantity-ord.retreatQuantity-ord.freeQuantity-ord.giftQuantity  AS saleQuantity
        ,pos.ds
    FROM edw_prd.dwd_trd_pos_bill_di pos 
    left join(
        SELECT 
            dish_connect_stan_id
            , pos_id
            ,dish_full_name
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}'
        and (is_combo_detail IS NULL OR is_combo_detail = 'N')
	    AND dish_type IN ('1', '3', '4')
        group by 
            dish_connect_stan_id
            ,pos_id
            ,dish_full_name
        ) ord
    ON pos.pos_id = ord.pos_id
    WHERE pos.ds = '${bizdate}'
    and pos.pay_status = '2'
    and saleQuantity != 0
    ) b 
on b.dish_connect_stan_id = a.mdm_dish_id
AND b.ds = a.ds
AND b.store_code = a.store_code
AND b.time_slot = a.time_slot
LEFT JOIN cmdm.dim_pub_store_basic d 
ON a.store_code = d.store_code
AND a.ds = d.ds
LEFT JOIN cmdm.dim_date_ya e 
ON a.ds = to_char(e.date_time,'yyyymmdd')
WHERE d.store_type = '大陆'
GROUP BY 
    a.store_code
    ,d.area_city_id
    ,d.area_level
    ,d.pro_id
    ,if(d.mj_store_id is not null,1,0)
    ,e.day_of_week
    ,a.time_slot
    ,a.ds
    ,a.dish_type_children_code
order by 
    a.store_code
    ,a.time_slot
    ,a.dish_type_children_code
    ,a.ds;
