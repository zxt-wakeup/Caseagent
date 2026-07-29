--odps sql 
--********************************************************************--
--创建时间:2023-03-22 09:41:56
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

-------IPAD端
--1.shop_startEnjoy（去点餐按钮点击事件）

--2.shop_dishListCart （菜品列表页购物车操作）
--3.shop_ChafingCart （锅底列表页购物车操作）
--4.shop_dishDtlCart （菜品详情页购物车操作）
--6.shop_recommendCart （购物车左侧推荐加购）
--6.shop_boardCart （榜单加购）
--7.shop_cart （购物车页面操作）

--5.shop_historyCart （历史菜品加购）
--8.shop_chafingExpo （锅底列表曝光）
--9.shop_dishListExpo （菜品列表曝光事件）
--10.shop_dishDtlExpo （菜品详情曝光）
--11.shop_boardExpo （榜单曝光）
--12.shop_cartRecommendExpo （购物车推荐曝光）
--13.shop_historyOrderExpo （历史菜单详情曝光）
--14.shop_cardExpo （购物车曝光）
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
    AND GET_JSON_OBJECT(value,'$.event') IN ('shop_historyCart','shop_boardExpo','shop_dishDtlExpo','shop_dishListExpo','shop_chafingExpo','shop_cartRecommendExpo','shop_historyOrderExpo','shop_cardExpo')
    --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_buried_point_di PARTITION (ds,event_name)
SELECT  anonymous_id    --事件id
       ,all_platform    --公共_端名称
       ,all_current_member_cate     --公共_当前会员等级
       ,all_current_growth_value    --公共_当前成长值
       ,all_current_score_value     --公共_当前捞币
       ,storeid                     --门店ID
       ,storename                   --门店名字
       ,storeinternalname           --门店对内名字
       ,mbr_id                      --会员id
       ,billno                      --开台单号
       ,iswaiter                    --是否服务员
       ,event                       --事件名称
       ,event_type                  --事件类型
       ,event_relevancy             --关联事件
       ,time                        --触发时间
       ,dishname                    --菜品名称
       ,label                       --标签集合
       ,exposure_xp                 --曝光的长宽高
       ,SPLIT_PART(dishid, "||", 1)  as rank_dish --菜品排名
       ,SPLIT_PART(dishid, "||", 2)  as dishid    --菜品id
       ,SPLIT_PART(dishid, "||", 3)  as spulist   --spu列表json串
       ,operatortype                --操作类型
       ,is_end                      --成功失败结果
       ,ds
       ,event_name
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
                    )
    --WHERE REPLACE(REPLACE(SUBSTR(time,1,13),'-',''),' ','') >= '2023030915'
;


--2.shop_dishListCart （菜品列表页购物车操作）
--3.shop_ChafingCart （锅底列表页购物车操作）
--4.shop_dishDtlCart （菜品详情页购物车操作） sourcePage
--6.shop_recommendCart （购物车左侧推荐加购） sourceCard
--6.shop_boardCart （榜单加购）
--7.shop_cart （购物车页面操作）
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_buried_point_di PARTITION (ds,event_name)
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
      --,GET_JSON_OBJECT(value,'$.event')                 AS event --事件名称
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
      --,GET_JSON_OBJECT(value,'$.properties.sourceCard') || GET_JSON_OBJECT(value,'$.properties.source') AS event_relevancy --关联事件
      ,from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.time') as bigint )/1000 as bigint)) AS time --触发时间
      ,GET_JSON_OBJECT(value,'$.properties.dishId')  AS dishid --菜品id
      ,GET_JSON_OBJECT(value,'$.properties.dishName')  AS dishName --菜品名称
      ,'{"dishSpuId":'   || GET_JSON_OBJECT(value,'$.properties.dishSpuId') ||
       ',"dishSpuName":' || GET_JSON_OBJECT(value,'$.properties.dishSpuName') ||
       ',"price":' || GET_JSON_OBJECT(value,'$.properties.price') ||
       ',"discountPrice":' || GET_JSON_OBJECT(value,'$.properties.discountPrice') ||
       ',"operatorNum":' || GET_JSON_OBJECT(value,'$.properties.operatorNum') ||
       ',"shopCarNum":' || GET_JSON_OBJECT(value,'$.properties.shopCarNum') ||
       ',"attachActivityId":' || GET_JSON_OBJECT(value,'$.properties.attachActivityId') ||
       ',"discount_id":' || GET_JSON_OBJECT(value,'$.properties.discount_id') ||
       ',"attachActivityName":' || GET_JSON_OBJECT(value,'$.properties.attachActivityName') ||
        '}' AS spuList --spu列表
      ,'{"ltTag":"' || GET_JSON_OBJECT(value,'$.properties.ltTag') ||
        '","ltTag":"' || GET_JSON_OBJECT(value,'$.properties.tag') ||
        '","board":"' || GET_JSON_OBJECT(value,'$.properties.board') ||
        '"}'  AS label --标签集合
      ,GET_JSON_OBJECT(value,'$.properties.listPos')     AS exposure_xp --列表位置
      ,''                 AS dish_rank --list菜品的rank排名
      ,GET_JSON_OBJECT(value,'$.properties.operatorType') AS  operatortype --操作类型
      ,CASE WHEN GET_JSON_OBJECT(value,'$.properties.isEnable') IS NOT NULL THEN GET_JSON_OBJECT(value,'$.properties.isEnable') 
            ELSE GET_JSON_OBJECT(value,'$.properties.errorMsg')
        END AS  is_end --成功失败标志
      ,concat(ys,ms,ds,hs)
      ,GET_JSON_OBJECT(value,'$.event') AS event_name
from udi.src_shence_events_di
where concat(ys,ms,ds) >= '${bizdate}'
  AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  --AND value LIKE '%dishList%' 
  AND GET_JSON_OBJECT(value,'$.event') IN ('shop_dishListCart','shop_ChafingCart','shop_dishDtlCart','shop_recommendCart','shop_boardCart','shop_cart','shop_dishDtlExpo')
  --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
;


---------微信扫码点餐
--1.order_scanResult (点餐_扫码结果)
--2.shopwx_startEnjoy （去点餐按钮点击事件）
--3.shopwx_dishListCart (在菜品列表页购物车操作)
--4.shopwx_dishDtlCart （菜品详情页购物车操作）
--5.shopwx_cart （购物车页面操作）
--6.shopwx_search （搜索）
--9.shopwx_cardExpo （购物车曝光）
--10.shopwx_dishDtlExpo （菜品详情曝光） 
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_buried_point_di PARTITION (ds,event_name)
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
      --,GET_JSON_OBJECT(value,'$.event')                 AS event --事件名称
      ,DECODE(GET_JSON_OBJECT(value,'$.event')
		,'order_scanResult','点餐_扫码结果'
		,'shopwx_startEnjoy','去点餐按钮点击事件'
		,'shopwx_dishListCart','在菜品列表页购物车操作'
		,'shopwx_dishDtlCart','菜品详情页购物车操作'
		,'shopwx_cart','购物车页面操作'
		,'shopwx_search','搜索'
		,'shopwx_cardExpo','购物车曝光'
		,'shopwx_dishDtlExpo','菜品详情曝光'
		,NULL) AS event --事件名称
      ,'' AS event_type --事件类型
      ,'' event_relevancy --关联事件 
      ,from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.time') as bigint )/1000 as bigint)) AS time --触发时间
      ,GET_JSON_OBJECT(value,'$.properties.dishId')  AS dishid --菜品id
      ,GET_JSON_OBJECT(value,'$.properties.dishName')  AS dishName --菜品名称
      ,'{"dishSpuId":'   || GET_JSON_OBJECT(value,'$.properties.dishSpuId') ||
       ',"dishSpuName":' || GET_JSON_OBJECT(value,'$.properties.dishSpuName') ||
       ',"price":' || GET_JSON_OBJECT(value,'$.properties.price') ||
       ',"discountPrice":' || GET_JSON_OBJECT(value,'$.properties.discountPrice') ||
       ',"operatorNum":' || GET_JSON_OBJECT(value,'$.properties.operatorNum') ||
       ',"shopCarNum":' || GET_JSON_OBJECT(value,'$.properties.shopCarNum') ||
       ',"dishSpuIdList":' || GET_JSON_OBJECT(value,'$.properties.dishSpuIdList') ||
       ',"priceList":' || GET_JSON_OBJECT(value,'$.properties.priceList') ||
       ',"discountPriceList":' || GET_JSON_OBJECT(value,'$.properties.discountPriceList') ||
       ',"shopCarNumList":' || GET_JSON_OBJECT(value,'$.properties.shopCarNumList') ||
       ',"shopCarNumList":' || GET_JSON_OBJECT(value,'$.properties.shopCarNumList') ||
        '}' AS spuList --spu列表
      ,'{"tagList":"' || GET_JSON_OBJECT(value,'$.properties.tagList') ||
        '","ltTagList":"' || GET_JSON_OBJECT(value,'$.properties.ltTagList') ||
        '","board":"' || GET_JSON_OBJECT(value,'$.properties.board') ||
        '"}'  AS label --标签集合
      ,GET_JSON_OBJECT(value,'$.properties.listPos')     AS exposure_xp --列表位置
      ,''                 AS dish_rank --list菜品的rank排名
      ,GET_JSON_OBJECT(value,'$.properties.operatorType') AS  operatortype --操作类型
      ,CASE WHEN GET_JSON_OBJECT(value,'$.properties.isEnable') IS NOT NULL THEN GET_JSON_OBJECT(value,'$.properties.isEnable') 
            ELSE GET_JSON_OBJECT(value,'$.properties.errorMsg')
        END AS  is_end --成功失败标志
      ,concat(ys,ms,ds,hs)
      ,GET_JSON_OBJECT(value,'$.event')
from udi.src_shence_events_di
where concat(ys,ms,ds) >= '${bizdate}'
  --AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  AND GET_JSON_OBJECT(value,'$.event') IN ('order_scanResult','shopwx_startEnjoy','shopwx_dishListCart','shopwx_dishDtlCart','shopwx_cart','shopwx_search','shopwx_cardExpo','shopwx_dishDtlExpo')
  --AND GET_JSON_OBJECT(value,'$.login_id') = 'n-71384777374048'
;
