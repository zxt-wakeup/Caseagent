
DROP table if EXISTS hzy_linshi_kaihuo_1223a;
CREATE table hzy_linshi_kaihuo_1223a as 
select * from(
SELECT store_code,material_code,ds
FROM (
        SELECT store_code,ds,material_code
                FROM (
                    SELECT  b.store_code
                ,b.store_name AS  shop_name
                ,b.material_code
                ,b.material_name
                ,a.source_code
                ,a.recommend
                ,a.recommend_unit
                ,a.bussiness_type
                ,a.version
                ,a.deliver_date
                ,b.recommendnum AS recommend_base
                ,SUBSTR(b.ds,1,8) as ds
        FROM    
            (SELECT data_id,
                    bussiness_type,
                    source_code,
                    status,
                    version,
                    check_status,
                    recommend,
                    recommend_unit,
                    deliver_date,
                    primary_cause,
                    secondary_cause,
                    is_sell_out,
                    notes,
                    check_result,
                    sheet_token,
                    sheet_id,
                    hs,
                    type
                        FROM alg_prd.src_feishu_extract_material_recommend_check_df 
                    WHERE SUBSTR(hs,1,8) >= '${bizdate_2}' 
                    AND check_status = '已核查'
                    --AND type IN ('primers','beverage','full_category','experiment01')
                    AND type <> 'cutorder'
                UNION
                SELECT data_id,
                    bussiness_type,
                    source_code,
                    status,
                    version,
                    IF(check_status = 2,'已核查','未核查') AS check_status,
                    recommend,
                    recommend_unit,
                    deliver_date,
                    primary_cause,
                    secondary_cause,
                    is_sell_out,
                    notes,
                    check_result,
                    sheet_token,
                    sheet_id,
                    hs,
                    type
                    FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS a
                    WHERE SUBSTR(hs,1,8) >= '${bizdate_2}' 
                    AND check_status = 2
                    AND NOT EXISTS(SELECT 1
                                    FROM alg_prd.src_feishu_extract_material_recommend_check_df as b
                                    WHERE SUBSTR(b.hs,1,8) >= '${bizdate_2}' 
                                    AND b.check_status = '已核查'
                                    AND a.data_id = b.data_id
                                    --AND type IN ('primers','beverage','full_category','experiment01')
                                    AND b.type <> 'cutorder'
                                    and SUBSTR(a.hs,1,8) = SUBSTR(b.hs,1,8)
                                    )
                    AND type = 'experiment01'
                UNION
                SELECT data_id,
                    bussiness_type,
                    source_code,
                    status,
                    version,
                    check_status,
                    recommend,
                    recommend_unit,
                    deliver_date,
                    primary_cause,
                    secondary_cause,
                    is_sell_out,
                    notes,
                    check_result,
                    sheet_token,
                    sheet_id,
                    hs,
                    type
                        FROM alg_prd.src_feishu_extract_material_recommend_check_df 
                    WHERE SUBSTR(hs,1,8) >= '${bizdate_1}' 
                    AND check_status = '已核查'
                    AND type = 'cutorder'
                UNION                 
                SELECT data_id,
                    bussiness_type,
                    source_code,
                    status,
                    version,
                    IF(check_status = 2,'已核查','未核查') AS check_status,
                    recommend,
                    recommend_unit,
                    deliver_date,
                    primary_cause,
                    secondary_cause,
                    is_sell_out,
                    notes,
                    check_result,
                    sheet_token,
                    sheet_id,
                    hs,
                    type FROM alg_prd.dwd_seal_stock_extract_check_df_transfer AS a
                    WHERE SUBSTR(hs,1,8) >= '${bizdate_1}' 
                    AND check_status = '2'
                    AND NOT EXISTS(SELECT 1
                                    FROM alg_prd.src_feishu_extract_material_recommend_check_df as b
                                    WHERE SUBSTR(b.hs,1,8) >= '${bizdate_2}' 
                                    AND b.check_status = '已核查'
                                    AND a.data_id = b.data_id
                                    --AND type IN ('primers','beverage','full_category','experiment01')
                                    AND b.type = 'cutorder'
                                    and SUBSTR(a.hs,1,8) = SUBSTR(b.hs,1,8)
                                    )
                    AND type = 'cutorder'
            ) a 
        LEFT JOIN 
            (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) > '${bizdate_2}') b  
        ON  a.data_id = b.data_id
        )
    ) GROUP BY store_code,material_code,ds
) 
;
SELECT ds,count(1) from hzy_linshi_kaihuo_1223a GROUP BY ds;

--- 
DROP TABLE if EXISTS hzy_lisnhi1_fenxi1223;
create table hzy_lisnhi1_fenxi1223 as
SELECT a.*,b.batch_num,b.start_time,b.end_time,b.status,
    REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-','') as midtime
    ,if(a.order_data<=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-',''),'上下后前一周','上下后后续周') as 上线时间分类
    ,if(a.order_data>=b.start_time and a.order_data<=b.end_time,1,0) as 是否目标时间内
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
        WHERE substr(ds,1,8) >= '20240612' 
        and substr(ds,9,2)='13'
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
WHERE   ds >= '20240611' AND substr(version ,9,2)=13
AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') in  ('True','true')
AND cast(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') as FLOAT) <> cast(GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')  as FLOAT)  
        ) c
    on a.store_code=c.store_code
    and a.material_code=c.material_code
    and a.order_data=c.orderdate
WHERE 
    ds >= '20240901' AND ds <= '20241223' and is_recommend=1 and 
    EXISTS (select 1 from alg_prd_dev.hzy_linshi_kaihuo_1223a where store_code=a.store_code and material_code=a.material_code and ds = a.order_data)) a 
    left JOIN (SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223) b
on a.store_code=b.store_code
;





--
SELECT COUNT(1) from hzy_lisnhi1_fenxi1223;
--- 
select ds,COUNT(1) from hzy_lisnhi1_fenxi1223 GROUP BY ds;
--
select batch_num,status,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and batch_num='第一批' and store_name not in ( 
    '海口四店', '安溪一店', '晋江一店', '石狮一店', '厦门二十一店',
    '宁德一店', '南宁九店', '泉州一店', '福州十一店', '厦门五店',
    '厦门十六店', '南宁三店', '海口六店', '厦门一店', '漳州二店',
    '厦门九店', '泉州二店', '厦门十一店', '泉州六店'
) and status in ('目标门店','对标门店') GROUP BY batch_num,status;
--- 第一批售罄高分析
select batch_num,status,ds,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and batch_num='第一批' and status in ('目标门店','对标门店') GROUP BY batch_num,status,ds;
---
select store_name,batch_num,status,ds,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and batch_num='第一批' and status in ('目标门店','对标门店') GROUP BY batch_num,status,ds,store_name;

--- 
select * from  hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') and 实际是否售罄=1 and batch_num='第一批';

---
SELECT store_name,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY store_name,status;

---
select batch_num,status,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY batch_num,status;


--
select status,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY status;


---
select batch_num,status,上线时间分类,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY batch_num,status,上线时间分类;

---
select batch_num,status,上线时间分类,parent_category_name,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY batch_num,status,上线时间分类,parent_category_name;

-- 分上线后时间
select batch_num,status,上线时间分类,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率,
sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY batch_num,status,上线时间分类;
-- dwd_scm_sales_order_task_forecast_hf


-- 分品类
select batch_num,status,上线时间分类,parent_category_name,COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率,
sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY batch_num,status,上线时间分类,parent_category_name;
 --

 -- 分品类
select parent_category_name,COUNT(DISTINCT store_code) as 门店数,COUNT(3) as 样本量,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率,
sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率,sum(是否允差采纳1)/COUNT(1) as 允差采纳率1
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') and inventory>=0 and store_name='长沙一店' and ds = 20241110
 GROUP BY parent_category_name ;
-- 不分品类 看加量减量的 及其他的占比
select * from  hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') and inventory>=0 and store_name='长沙一店' and ds= 20241110;
--




-- 分品类
select a.*,b.总数量,round(a.数量/b.总数量,4) as 占比 from(
select 门店加减量,售罄情况,count(1) as 数量, round(avg(周转天数差),3) as 周转天数差
from(
select 门店加减量,parent_category_name,batch_num,
    case 
        when 实际是否售罄=1 and 是否推荐售罄=1 then '实际售罄且算法售罄'
        when 实际是否售罄=0 and 是否推荐售罄=1 then '实际不售罄且算法售罄'
        when 实际是否售罄=1 and 是否推荐售罄=0 then '实际售罄且算法不售罄'
        when 实际是否售罄=0 and 是否推荐售罄=0 then '实际不售罄且算法不售罄'
        end as 售罄情况
    ,实际周转天数 - 推荐周转天数 as 周转天数差
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店')) GROUP BY 门店加减量,售罄情况) a
 left JOIN (select 门店加减量,count(1) as 总数量
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY 门店加减量) b
 on a.门店加减量=b.门店加减量 where a.门店加减量!='一样';
--

select a.*,b.总数量,round(a.数量/b.总数量,4) as 占比 from(
select parent_category_name,门店加减量,售罄情况,count(1) as 数量, round(avg(周转天数差),3) as 周转天数差
from(
select 门店加减量,parent_category_name,batch_num,
    case 
        when 实际是否售罄=1 and 是否推荐售罄=1 then '实际售罄且算法售罄'
        when 实际是否售罄=0 and 是否推荐售罄=1 then '实际不售罄且算法售罄'
        when 实际是否售罄=1 and 是否推荐售罄=0 then '实际售罄且算法不售罄'
        when 实际是否售罄=0 and 是否推荐售罄=0 then '实际不售罄且算法不售罄'
        end as 售罄情况
    ,实际周转天数 - 推荐周转天数 as 周转天数差
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店')) GROUP BY parent_category_name,门店加减量,售罄情况) a
 left JOIN (select parent_category_name,门店加减量,count(1) as 总数量
 from hzy_lisnhi1_fenxi1223 where 是否目标时间内=1 and status in ('目标门店','对标门店') GROUP BY parent_category_name,门店加减量) b
 on a.门店加减量=b.门店加减量 and a.parent_category_name=b.parent_category_name where a.门店加减量!='一样';

-- 门店增量，算法售罄，实际不售罄
drop TABLE  if EXISTS hzy_anan_fenxi_1224;
CREATE table hzy_anan_fenxi_1224 as 
select parent_category_name,ds,reduce_sale_out,forecast from(
select a.*,b.pred_sale,if(a.reduce_sale_out>=b.pred_sale,1,0) as 预测偏低 from  hzy_lisnhi1_fenxi1223 a
LEFT JOIN (select store_code as c1,material_code as e1,nvl(material_qty,0) as pred_sale,adb_time from  alg_prd.ads_jxc_inventory_sales_warning_v2_df where ds>20240901) b
on a.store_code=b.c1 and a.material_code=b.e1 and a.ds=b.adb_time
where 是否目标时间内=1 and status in ('目标门店','对标门店') 
and 实际是否售罄=0 and 是否推荐售罄=1 and 门店加减量='增量');

--
SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223;


--
select a.*,b.pred_sale,if(a.reduce_sale_out>=b.pred_sale,1,0) as 预测偏低 from  hzy_lisnhi1_fenxi1223 a
LEFT JOIN (select store_code as c1,material_code as e1,nvl(material_qty,0) as pred_sale,adb_time from  alg_prd.ads_jxc_inventory_sales_warning_v2_df where ds>20240901) b
on a.store_code=b.c1 and a.material_code=b.e1 and a.ds=b.adb_time
where 是否目标时间内=1 and status in ('目标门店','对标门店') 
and 实际是否售罄=0 and 是否推荐售罄=1 and 门店加减量='增量' and order_data=20241109 
and parent_category_name='果蔬'and 推荐量<reduce_sale_out  and 下单量<inventory
and   if(a.reduce_sale_out>=b.pred_sale,1,0)=0;

--
select * from alg_prd.ads_algo_material_recommend_check_df 
where ds ='2024110913' and material_code = '1013209' and store_name = '长沙三十二店';
--

select * from alg_prd.ads_material_recommend_num_di 
WHERE ds = 20241109 and version = '20241109132740' and shopname = '长沙三十二店' and material_code = '1013209';












--

DROP TABLE if EXISTS hzy_lisnhi1_fenxi1223_qt;
create table hzy_lisnhi1_fenxi1223_qt as
SELECT a.*,b.batch_num,b.start_time,b.end_time,b.status,
    REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-','') as midtime
    ,if(a.order_data<=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-',''),'上下后前一周','上下后后续周') as 上线时间分类
    ,if(a.order_data>=b.start_time and a.order_data<=b.end_time,1,0) as 是否目标时间内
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
        WHERE substr(ds,1,8) >= '20240612' 
        and substr(ds,9,2)='13'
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
WHERE   ds >= '20240611' AND substr(version ,9,2)=13
AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') in  ('True','true')
AND cast(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') as FLOAT) <> cast(GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')  as FLOAT)  
        ) c
    on a.store_code=c.store_code
    and a.material_code=c.material_code
    and a.order_data=c.orderdate
WHERE 
    ds >= '20241022' AND ds <= '20241222' and is_recommend=1 and 
    EXISTS (select 1 from alg_prd_dev.hzy_linshi_kaihuo_1223a where store_code=a.store_code and material_code=a.material_code and ds = a.order_data)) a 
    left JOIN (SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223) b
on a.store_code=b.store_code
where a.store_code in (select store_code from  alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df') and 
store_code not in (SELECT store_code from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223)
GROUP BY store_code)
;
--
select * from hzy_lisnhi1_fenxi1223_qt;
--
--
select COUNT(DISTINCT store_code) as 门店数,avg(实际周转天数) as 实际周转天数,avg(推荐周转天数) as 推荐周转天数,
sum(实际是否售罄)/COUNT(1) as 实际售罄率,SUM(是否推荐售罄)/COUNT(1) as 推荐售罄率
,sum(if(门店加减量='减量',1,0))/COUNT(1) as 减量率,
sum(if(门店加减量='减量' and 实际是否售罄 = 1,1,0))/COUNT(1) as 减量且门店售罄率
,sum(if(门店加减量='增量',1,0))/COUNT(1) as 加量率
,sum(if(门店加减量='增量' and 是否推荐售罄 = 1,1,0))/COUNT(1) as 增量且算法售罄率
,sum(门店是否采纳算法)/COUNT(1) as 门店采纳算法率,sum(门店是否采纳运营)/COUNT(1) as 门店采纳运营率,sum(运营是否采纳算法)/COUNT(1) as 运营采纳算法率,
sum(if(是否允差采纳='是',1,0))/COUNT(1) as 允差采纳率
 from hzy_lisnhi1_fenxi1223_qt;


 ---

 SELECT
  sap_code,
  short_name,
  customer_code,
  store_code,
  shopname,
  shopid,
  material_code,
  material_name,
  onthewaydate,
  onthewaynum,
  onthewayunitcode,
  onthewayunit,
  currentdate,
  version,
  etl_time,
  ds,
  hh
 FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
 WHERE ds = '20241227' 
 AND hh = '8';