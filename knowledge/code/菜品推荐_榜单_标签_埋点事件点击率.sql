--odps sql 
--********************************************************************--
--创建时间:2023-04-19 11:12:02
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;


----菜品标签

----菜品列表 曝光
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "曝光数"
      ,COUNT(DISTINCT dishid) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name = 'shop_dishListExpo'
AND ds >= 2023040600
--AND ds <  2023041300
AND dishid in (SELECT dish_id
                FROM cmdm.dim_itm_dish 
                where dish_code in ('09060100','03010019','10030298','10020560','90001093')
                AND ds >= 20230401)
AND storeinternalname IN ('北京新八店','北京三十店','北京五十八店','北京三十三店'
                  ,'北京三十五店','北京十三店','北京五十六店','北京九十一店'
                  ,'北京二十七店','北京八十六店')
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;


----购物车 加购
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "加购数"
      ,COUNT(DISTINCT dishname) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name IN ('shop_dishListCart','shop_dishDtlCart','shop_boardCart','shop_recommendCart' )
AND ds >= 2023040600
--AND ds <  2023041300
AND dishname in (SELECT dish_id
                FROM cmdm.dim_itm_dish 
                where dish_code in ('09060100','03010019','10030298','10020560','90001093')
                AND ds >= 20230401)
AND storeinternalname IN ('北京新八店','北京三十店','北京五十八店','北京三十三店'
                  ,'北京三十五店','北京十三店','北京五十六店','北京九十一店'
                  ,'北京二十七店','北京八十六店')
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;

shop_boardExpo 武汉
 




------热卖榜单
--菜品列表曝光
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "曝光数"
      ,COUNT(DISTINCT dishid) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di AS a
--WHERE event_name = 'shop_boardExpo'  --榜单点击率
WHERE event_name = 'shop_dishListExpo' --菜品标签点击率
  AND EXISTS(SELECT 1 FROM alg_prd.ads_dish_recommend_buried_point_di AS b
                    WHERE a.storeinternalname = b.storeinternalname
                      AND a.dishid = b.dishid
                      AND b.event_name = 'shop_boardExpo'
                      AND b.ds >= 2023040600
                      --AND ds <  2023041300
                      AND b.storeinternalname LIKE '武汉%')
AND ds >= 2023040600
--AND ds <  2023041300
AND storeinternalname LIKE '武汉%'
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;
---榜单曝光
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "曝光数"
      ,COUNT(DISTINCT dishid) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di AS a
WHERE event_name = 'shop_boardExpo'  --榜单点击率
AND ds >= 2023040600
--AND ds <  2023041300
AND storeinternalname LIKE '武汉%'
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;

---菜品列表加购
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "加购数"
      ,COUNT(DISTINCT dishname) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di AS a
WHERE event_name IN ('shop_dishListCart','shop_dishDtlCart','shop_boardCart','shop_recommendCart' )
AND ds >= 2023040600
AND storeinternalname LIKE '武汉%' 
--AND ds <  2023041300
  AND EXISTS(SELECT 1 FROM alg_prd.ads_dish_recommend_buried_point_di AS b
                    WHERE a.storeinternalname = b.storeinternalname
                      AND a.dishname = b.dishid
                      AND b.event_name = 'shop_boardExpo'
                      AND b.ds >= 2023040600
                      --AND ds <  2023041300
                      AND b.storeinternalname LIKE '武汉%')
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;

---榜单加购
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "加购数"
      ,COUNT(DISTINCT dishid) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name = 'shop_boardCart'
AND ds >= 2023040600
--AND ds <  2023041300
AND storeinternalname LIKE '武汉%'
GROUP BY storeinternalname,SUBSTR(ds,1,8)

SELECT *
FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name = 'shop_dishListExpo'
AND ds = 2023041810
;

select count(1) from tb2;


----常点标签 曝光
WITH 
 -----找出当日会员常点榜单内菜品
tb2 AS (SELECT a.mbr_id,t.dish_id,adb_time
            FROM alg_prd.ads_dish_recommend_constant_label_log_di AS a
            JOIN (SELECT distinct mbr_id 
                    FROM edw_prd.dwd_trd_pos_bill_di 
                    WHERE ds > 20230406
                      AND store_name  IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')
                      ) AS mbr
                    ON a.mbr_id = mbr.mbr_id
            JOIN (SELECT distinct dish_id,dish_code
                        FROM cmdm.dim_itm_dish 
                        where ds >= 20230401
                      AND store_name  IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')) AS t
                    ON a.dish_code = t.dish_code
            WHERE ds >= 20230406
            --AND mbr_id = '0100000051167313'
            )
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "曝光数"
      ,COUNT(DISTINCT dishid) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di a
WHERE event_name = 'shop_dishListExpo'
AND ds >= 2023040600
AND EXISTS(SELECT 1 FROM tb2 AS tt
                WHERE a.mbr_id = tt.mbr_id AND a.dishid = tt.dish_id AND SUBSTR(a.ds,1,8) = tt.adb_time)
--AND ds <  2023041300
AND storeinternalname IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;


----购物车 加购
WITH 
 -----找出当日会员常点榜单内菜品
tb2 AS (SELECT a.mbr_id,t.dish_id,adb_time
            FROM alg_prd.ads_dish_recommend_constant_label_log_di AS a
            JOIN (SELECT distinct mbr_id 
                    FROM edw_prd.dwd_trd_pos_bill_di 
                    WHERE ds > 20230406
                      AND store_name  IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')
                      ) AS mbr
                    ON a.mbr_id = mbr.mbr_id
            JOIN (SELECT distinct dish_id,dish_code
                        FROM cmdm.dim_itm_dish 
                        where ds >= 20230401
                      AND store_name  IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')) AS t
                    ON a.dish_code = t.dish_code
            WHERE ds >= 20230406
            --AND mbr_id = '0100000051167313'
            )
SELECT storeinternalname AS "门店名称"
      ,SUBSTR(ds,1,8) AS "日期"
      ,COUNT(1) AS "加购数"
      ,COUNT(DISTINCT dishname) AS "菜品数量"
FROM alg_prd.ads_dish_recommend_buried_point_di AS a
WHERE event_name IN ('shop_dishListCart','shop_dishDtlCart','shop_boardCart','shop_recommendCart' )
AND ds >= 2023040600
--AND ds <  2023041300
AND EXISTS(SELECT 1 FROM tb2 AS tt
                WHERE a.mbr_id = tt.mbr_id AND a.dishname = tt.dish_id AND SUBSTR(a.ds,1,8) = tt.adb_time)
AND storeinternalname IN ('西安十八店','西安五十八店','西安二十四店','西安十五店',
                          '西安四十二店','西安二十七店','西安三十一店','西安三十八店',
                          '西安二十六店','西安三十二店')
GROUP BY storeinternalname,SUBSTR(ds,1,8)
;



-----限时抢购
WITH tb AS (SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name,concat(ys,ms,ds) AS ds
                            ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id,count(1) AS cs
                            --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
                        from udi.src_shence_events_di
                        where concat(ys,ms,ds) >= '${bizdate}'
                        AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
                        --AND value LIKE '%dishList%' 
                        --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
                        AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_dishListCart' --菜品列表页购物车操作 shop_dishDtlCart
                                                                    --,'shop_ChafingCart'  shop_historyCart 
                                                                    ,'shop_dishDtlCart'  --菜品详情页购物车操作 shop_dishDtlCart
                                                                    --,'shop_recommendCart' 
                                                                    --,'shop_boardCart'
                                                                    --,'shop_cart'
                                                                )
                        --AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
                        AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
                        --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                        --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                        --        ,'上海三十五店','上海二十八店')
                        --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') LIKE '上海%'
                        group by GET_JSON_OBJECT(value,'$.properties.storeInternalName'),concat(ys,ms,ds)
                                ,GET_JSON_OBJECT(value,'$.properties.dishId')
                        UNION
                        SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name,concat(ys,ms,ds) AS ds
                            ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id,count(1) AS cs
                            --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
                        from udi.src_shence_events_di
                        where concat(ys,ms,ds) >= '${bizdate}'
                        AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
                        --AND value LIKE '%dishList%' 
                        --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
                        AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_recommendCart'
                                                                )
                        --AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
                        --AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
                        --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
                        AND GET_JSON_OBJECT(value,'$.properties.source') IN ('限时抢购','超值换购')
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
                        --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                        --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                        --        ,'上海三十五店','上海二十八店')
                        group by GET_JSON_OBJECT(value,'$.properties.storeInternalName'),concat(ys,ms,ds)
                                ,GET_JSON_OBJECT(value,'$.properties.dishId'))
SELECT store_name AS "门店名称",ds AS "业务日期",COUNT(DISTINCT dish_id) AS "涉及菜数",SUM(cs) AS "次数"
FROM tb
WHERE store_name LIKE '%北京%' OR store_name LIKE '%西安%' OR store_name LIKE '%武汉%' OR store_name LIKE '%上海%'
GROUP BY store_name,ds
;

-----曝光
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;


WITH tb AS (
SELECT UUID() AS anonymous_id --事件id
      ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform --公共_端名称
      ,GET_JSON_OBJECT(value,'$.properties.all_current_member_cate') AS all_current_member_cate --公共_当前会员等级
      ,GET_JSON_OBJECT(value,'$.properties.all_current_growth_value') AS all_current_growth_value --公共_当前成长值
      ,GET_JSON_OBJECT(value,'$.properties.all_current_score_value')  AS all_current_score_value --公共_当前捞币  
      ,GET_JSON_OBJECT(value,'$.properties.storeId')    AS storeId --门店ID
      ,GET_JSON_OBJECT(value,'$.properties.storeName')  AS storeName --门店名字
      ,GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS storeInternalName --门店对内名字
      ,GET_JSON_OBJECT(value,'$.login_id')              AS mbr_id --会员id
      ,GET_JSON_OBJECT(value,'$.properties.billNo')     AS billNo --开台单号
      ,GET_JSON_OBJECT(value,'$.properties.isWaiter')   AS isWaiter --是否服务员
      ,GET_JSON_OBJECT(value,'$.event')                 AS event_name --事件名称      
      ,DECODE(GET_JSON_OBJECT(value,'$.event')
		,'shop_startEnjoy','去点餐按钮点击事件'
		,'shop_dishListCart','菜品列表页购物车操作'
		,'shop_ChafingCart','锅底列表页购物车操作'
		,'shop_dishDtlCart','菜品详情页购物车操作'
		,'shop_recommendCart','购物车左侧推荐加购'
		,'shop_boardCart','榜单加购'
		,'shop_cart','购物车页面操作'
		,'shop_historyCart','历史菜品加购'
		,'shop_chafingExpo','锅底列表曝光'
		,'shop_dishListExpo','菜品列表曝光事件'
		,'shop_dishDtlExpo','菜品详情曝光'
		,'shop_boardExpo','榜单曝光'
		,'shop_cartRecommendExpo','购物车推荐曝光'
		,'shop_historyOrderExpo','历史菜单详情曝光'
		,'shop_cardExpo','购物车曝光'
		,NULL) AS event --事件名称
      ,CASE WHEN GET_JSON_OBJECT(value,'$.event') IN ('shop_chafingExpo','shop_dishListExpo','shop_dishDtlExpo','shop_boardExpo','shop_cartRecommendExpo','shop_historyOrderExpo','shop_cardExpo') THEN 'exposure'
            WHEN GET_JSON_OBJECT(value,'$.event') IN ('shop_recommendCart','shop_boardCart','shop_historyCart') THEN 'addons'
            WHEN GET_JSON_OBJECT(value,'$.event') IN ('shop_cart','shop_dishDtlCart','shop_ChafingCart','shop_dishListCart','shop_startEnjoy') THEN 'operate'
        ELSE NULL END AS event_type --事件类型
      ,GET_JSON_OBJECT(value,'$.properties.sourcePage') AS event_relevancy --关联事件
      ,from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.time') as bigint )/1000 as bigint)) AS time --触发时间
      ,evaluate(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
          GET_JSON_OBJECT(value,'$.properties.dishList')
        ,'","',''),'["[','['),']"]',']'),'","',''),'\\',''),'shop_boardExpo','dishid')  AS dishid --菜品id
      ,''  AS dishName --菜品名称
      ,''  AS spuList --spu列表
      ,'{' || CASE WHEN GET_JSON_OBJECT(value,'$.properties.ltTagList') IS NOT NULL THEN '"ltTagList":"' || GET_JSON_OBJECT(value,'$.properties.ltTagList') || '"' ELSE '' END ||
              CASE WHEN GET_JSON_OBJECT(value,'$.properties.tagList') IS NOT NULL   THEN ',"tagList":"' || GET_JSON_OBJECT(value,'$.properties.tagList') || '"'    ELSE '' END ||
        '}'  AS label --标签集合
      ,GET_JSON_OBJECT(value,'$.properties.operate')   AS exposure_xp --曝光的长宽高
      ,''                 AS dish_rank --list菜品的rank排名
      ,GET_JSON_OBJECT(value,'$.properties.operatorType') AS  operatortype --操作类型
      ,CASE WHEN GET_JSON_OBJECT(value,'$.properties.isEnable') IS NOT NULL THEN GET_JSON_OBJECT(value,'$.properties.isEnable') 
            ELSE GET_JSON_OBJECT(value,'$.properties.errorMsg') 
        END AS  is_end --成功失败标志
      ,concat(ys,ms,ds,hs) AS ds
from udi.src_shence_events_di
where concat(ys,ms,ds) >= '${bizdate}'
  AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  --AND value LIKE '%dishList%' 
    AND GET_JSON_OBJECT(value,'$.event') IN ('shop_cartRecommendExpo')
    AND value LIKE '%限时抢购%'
    --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
),
tb2 AS (SELECT  storeinternalname,ds
       ,SPLIT_PART(dishid, "||", 2)  as dishid    --菜品id
            FROM (
                    SELECT  TRANS_ARRAY(
                                22
                                ,"connect"
                                ,anonymous_id,all_platform,all_current_member_cate,
                                all_current_growth_value,all_current_score_value,
                                storeid,storename,storeinternalname,mbr_id,billno,
                                iswaiter,event,event_type,event_relevancy,time,
                                dishname,label,exposure_xp,operatortype,is_end,ds,event_name,
                                dishid
                            ) AS (anonymous_id,all_platform,all_current_member_cate,
                                all_current_growth_value,all_current_score_value,
                                storeid,storename,storeinternalname,mbr_id,billno,
                                iswaiter,event,event_type,event_relevancy,time,
                                dishname,label,exposure_xp,operatortype,is_end,ds,event_name,
                                dishid)
                        FROM tb
                    ))
SELECT storeinternalname AS "门店名称",SUBSTR(ds,1,8) AS "业务日期",COUNT(DISTINCT dishid) AS "涉及菜品",COUNT(1) AS "次数"
    --WHERE REPLACE(REPLACE(SUBSTR(time,1,13),'-',''),' ','') >= '2023030915'
FROM tb2
WHERE storeinternalname LIKE '%北京%' OR storeinternalname LIKE '%西安%' OR storeinternalname LIKE '%武汉%' OR storeinternalname LIKE '%上海%'
group by storeinternalname,SUBSTR(ds,1,8)
;