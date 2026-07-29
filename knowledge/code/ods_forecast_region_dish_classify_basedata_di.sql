--odps sql 
--********************************************************************--
--创建时间:2022-08-29 16:24:01
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ods_forecast_region_dish_classify_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,d.area_city_id
    ,d.area_level
    ,d.pro_id
    ,if(d.mj_store_id is not null,1,0) as is_mj
    ,e.day_of_week
    ,a.time_region
    ,replace(b.busi_date,'-','') as busi_date
    ,c.dish_type_children_code
    ,sum(nvl(b.saleQuantity,0)) AS saleQuantity
    ,GETDATE()
FROM(
    SELECT 
        pos_id
        ,store_code
        ,time_region
        ,ds
    FROM edw_prd.dwd_trd_pos_bill_di 
    WHERE ds = '${bizdate}'
    and pay_status = '2'
    ) a 
LEFT JOIN (
    SELECT  
        dish_connect_stan_id
        ,pos_id
        ,ds
        ,store_code
        , busi_date
        , SUM(quantity) AS saleQuantity
    FROM edw_prd.dwd_trd_order_di 
    WHERE ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id
        ,pos_id
        ,ds
        ,store_code
        ,busi_date
    ) b 
ON a.pos_id = b.pos_id
AND a.ds = b.ds 
LEFT JOIN (
    SELECT  
        mdm_dish_id
        ,dish_code
        ,ds
        ,dish_type_children_code
        ,dish_type_children_name
    FROM cmdm.dim_itm_dish 
    WHERE ds = '${bizdate}' 
    ) c 
on b.dish_connect_stan_id = c.mdm_dish_id
AND b.ds = c.ds
LEFT JOIN cmdm.dim_pub_store_basic d 
ON a.store_code = d.store_code
AND a.ds = d.ds
LEFT JOIN cmdm.dim_date_ya e 
ON a.ds = to_char(e.date_time,'yyyymmdd')
WHERE d.store_type = '大陆'
and b.saleQuantity is not null 
and b.saleQuantity != 0
and c.dish_type_children_name IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')
GROUP BY 
    a.store_code
    ,d.area_city_id
    ,d.area_level
    ,d.pro_id
    ,if(d.mj_store_id is not null,1,0)
    ,e.day_of_week
    ,a.time_region
    ,b.busi_date
    ,c.dish_type_children_code
order by 
    a.store_code
    ,a.time_region
    ,c.dish_type_children_code
    ,replace(b.busi_date,'-','');