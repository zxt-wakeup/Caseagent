--@exclude_input=alg_prd.dws_forecast_hh_dish_sale_di
--odps sql 
--********************************************************************--
--创建时间:2023-03-14 17:44:45
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：小份菜汇总
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_jxc_smaller_booth_dish_di PARTITION(ds = ${daytime})
SELECT a.id 
      ,a.shop_id            AS shopId  --门店id
      ,a.booth_id           AS boothId --摊位Id
      ,a.booth_name         AS boothName --摊位名称
      ,a.dish_code          AS dishCode  --菜品编码
      ,a.dish_name          AS dishName  --菜品名称
      ,a.show_name          AS showName  --菜品显示名称
      ,a.dish_unicode       AS dishUnicode --菜品唯一编码
      ,a.start_time         AS startTime   --时间段_开始时间
      ,a.end_time           AS endTime  --时间段_结束时间
      ,SUM(forecast_qty)    AS recommendStandby --时间段_推荐自备数量
      ,a.show_flag          AS showFlag --展示标识 Y 展示 N 不展示
      ,a.dr                     --删除标识 Y 删除 N 未删除
      ,a.type                   --1 摊位 ,2 菜品
      ,a.created_by         AS createdBy    --创建人
      ,a.created_time       AS createdTime  --创建时间
      ,a.updated_by         AS updatedBy    --更新人
      ,a.updated_time       AS updatedTime  --更新时间
      ,a.dishimagepath      AS dishimagepath  --更新时间
FROM alg_prd.ods_jxc_scm_smaller_booth_dish_di AS a
LEFT JOIN (SELECT pos_store_id,dish_unicode,forecast_qty,time_slot
           FROM alg_prd.dws_forecast_hh_dish_sale_di
           WHERE ds = ${daytime}) AS b 
    ON a.shop_id = b.pos_store_id
   AND a.dish_unicode = b.dish_unicode
   --AND CAST(b.time_slot AS INT) >= CAST (substr(a.start_time,1,2) AS INT)
   --AND CAST(b.time_slot AS INT) < CAST (substr(a.end_time,1,2) AS INT)
   AND IF(CAST(b.time_slot AS INT)<=7,CAST(b.time_slot AS INT)+24,CAST(b.time_slot AS INT)) >= IF(CAST (substr(a.start_time,1,2) AS INT)<=7,CAST (substr(a.start_time,1,2) AS INT)+24,CAST(a.start_time AS INT))
   AND IF(CAST(b.time_slot AS INT)<=8,CAST(b.time_slot AS INT)+24,CAST(b.time_slot AS INT)) < IF(CAST (substr(a.end_time,1,2) AS INT)<=8,CAST (substr(a.end_time,1,2) AS INT)+24,CAST(a.end_time AS INT))
WHERE ds = ${bizdate}
GROUP BY a.id 
        ,a.shop_id        
        ,a.booth_id       
        ,a.booth_name     
        ,a.dish_code      
        ,a.dish_name      
        ,a.show_name      
        ,a.dish_unicode   
        ,a.start_time     
        ,a.end_time       
        ,a.show_flag      
        ,a.dr             
        ,a.type           
        ,a.created_by     
        ,a.created_time   
        ,a.updated_by     
        ,a.updated_time   
        ,a.dishimagepath
;
