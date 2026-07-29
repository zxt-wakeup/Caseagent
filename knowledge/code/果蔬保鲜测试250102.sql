DROP TABLE if EXISTS hzy_lisnhi1_fenxi0102;
create table hzy_lisnhi1_fenxi0102 as
SELECT *
    from(
SELECT 
    DISTINCT 
    a.store_code,store_name,a.material_code,a.material_name,parent_category_name,ds,a.order_data,
    inventory,
    reduce_sale_out
    ,forecast
    ,order_date_recommend 推荐量
    ,order_date_real_order 下单量
    ,(order_date_recommend-order_date_real_order)/order_date_recommend 门店采纳率
    ,if(order_date_recommend=order_date_real_order,1,0) 门店是否采纳算法
    ,if(order_date_recommend_byyy=order_date_real_order,1,0) 门店是否采纳运营
    ,if(order_date_recommend_byyy=order_date_recommend,1,0) 运营是否采纳算法
    ,IF((inventory + (order_date_recommend - order_date_real_order) - reduce_sale_out)>0,0,1) AS 是否推荐售罄
    ,ROUND((inventory + (order_date_recommend - order_date_real_order)) / reduce_sale_out,2) AS 推荐周转天数
    ,ABS(ROUND(IF((inventory - reduce_sale_out)>0,0,inventory - reduce_sale_out),2)) AS 实际售罄量
    ,IF((inventory - reduce_sale_out)>0,0,1) AS 实际是否售罄
    ,ROUND(inventory / reduce_sale_out,2) AS 实际周转天数
    ,是否日配
    ,if(order_date_recommend-order_date_real_order=0,'一样',if(order_date_recommend-order_date_real_order>0,'减量','增量')) as 门店加减量
    ,if(
    (order_date_recommend = order_date_real_order)
    OR (order_date_recommend > order_date_real_order AND order_date_recommend - order_date_real_order < avg_sale)
    OR (order_date_recommend < order_date_real_order AND simulation_inventory > reduce_sale_out),'是','否') AS 是否允差采纳
    ,IF(((order_date_recommend=order_date_real_order) or 
    ((order_date_recommend>order_date_real_order) and 
    (order_date_recommend-order_date_real_order < avg_sale) or 
    ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0) as 是否允差采纳1
FROM 
    alg_prd.ads_seal_stock_all_index_di a 
    left join  
    (-----开货对应的各种维度    从核查表取
       SELECT distinct
        store_code,
        material_code,
        material_name,
        sorting_inventory,
        change_amount,
        business_type,
        divides abc品,
        case when recent_order_forbid_date_cnt=1 then '日配' else '非日配'  end AS 是否日配,
        inventory_level,
        store_delivery_type 成品菜新品划分,
        order_type 策略路由,
        is_weekend 是否高低峰1,
        case when b.gaofeng is null then '低峰' else  '高峰'  end  是否高低峰,
        substr(ds,1,8)  orderdate
        FROM alg_prd.ads_algo_material_recommend_check_df a 
        left join   
        (
        select to_date(date_time) gaofeng
        from cmdm.dim_date_ya
        where is_weekend=1
        or  is_holiday=1
        UNION 
        select date_sub(to_date(date_time), 1)  gaofeng
        from cmdm.dim_date_ya
        where is_weekend=1
        or  is_holiday=1   
        ) b
        on  substr(a.ds,1,8)=replace(b.gaofeng,'-','')
        WHERE substr(ds,1,8) >= '20241120' 
        and substr(ds,9,2)='11'
        ) b 
    on a.store_code=b.store_code
    and a.material_code=b.material_code
    and a.order_data=b.orderdate
    left join  
    (-----开货对应的各种维度    从核查表取
    SELECT  
  store_code,material_code,orderdate
  ,cast(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') as FLOAT )*unitmolecule/unitdenominator  兜底值
  ,cast(GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')  as FLOAT)*unitmolecule/unitdenominator  原值
  ,case when cast(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') as FLOAT )>cast(GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')  as FLOAT) 
  then '加量' else '减量'  end 加量减量
FROM    alg_prd.ads_material_recommend_num_di 
WHERE   ds >= '20241120' AND substr(version ,9,2)=11
AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') in  ('True','true')
AND cast(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') as FLOAT) <> cast(GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')  as FLOAT)  
        ) c
    on a.store_code=c.store_code
    and a.material_code=c.material_code
    and a.order_data=c.orderdate
WHERE 
    ds >= '20241120'  and is_recommend=1);
    -- EXISTS (SELECT 1
    --                 FROM (SELECT aa.*,b.material_code,b.store_code FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS aa
    --                     LEFT JOIN (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) >= 20241120) b  
    --                             ON  aa.data_id = b.data_id
    --                         WHERE SUBSTR(hs,1,8) >= 20241120  
    --                         AND check_status = 2
    --                         AND type = 'experiment01') AS aa
    --                 WHERE  a.material_code = aa.material_code and a.store_code = aa.store_code and a.order_data =SUBSTR(aa.hs,1,8)));
---
select * from hzy_lisnhi1_fenxi0102;

---
select order_data,parent_category_name,COUNT(DISTINCT store_code) as 门店数,COUNT(1) as 下单数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi0102 GROUP BY order_data,parent_category_name;
---
select ds,order_data,COUNT(1) FROM alg_prd.ads_seal_stock_all_index_di a  where a.ds>20241120 GROUP BY ds,order_data;
---

--- LEFT JOIN 
        --     (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) > '${bizdate_2}') b  
        -- ON  a.data_id = b.data_id

-- SELECT aa.*,b.material_code,b.store_code FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS aa
-- LEFT JOIN (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) >= 20241120) b  
--         ON  aa.data_id = b.data_id
--     WHERE SUBSTR(hs,1,8) >= 20241120  
--     AND check_status = 2
--     AND type = 'experiment01';

SELECT SUBSTR(hs,1,8),COUNT(1) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS aa
                        LEFT JOIN (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) >= 20241120) b  
                                ON  aa.data_id = b.data_id
                            WHERE SUBSTR(hs,1,8) >= 20241120  
                            AND check_status = 2
                            AND type = 'experiment01' GROUP BY SUBSTR(hs,1,8);