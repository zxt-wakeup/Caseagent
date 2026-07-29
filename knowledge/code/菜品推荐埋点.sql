--odps sql 
--********************************************************************--
--创建时间:2023-04-06 10:20:39
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--校验埋点数据是否正常
--IPAD 事件触发数
SELECT concat(ys,ms,ds),GET_JSON_OBJECT(value,'$.event')
    ,count(1)
    ,COUNT(DISTINCT GET_JSON_OBJECT(value,'$.properties.storeInternalName'))
    ,GET_JSON_OBJECT(value,'$.properties.storeInternalName')
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${bizdate}'
  AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  --AND value LIKE '%dishList%' 
    AND GET_JSON_OBJECT(value,'$.event') IN ('shop_historyCart','shop_boardExpo','shop_dishDtlExpo','shop_dishListExpo','shop_chafingExpo','shop_cartRecommendExpo','shop_historyOrderExpo','shop_cardExpo'
                                            ,'shop_startEnjoy','shop_dishListCart','shop_ChafingCart','shop_dishDtlCart','shop_recommendCart','shop_boardCart','shop_cart'
                                            )
GROUP BY concat(ys,ms,ds)
        ,GET_JSON_OBJECT(value,'$.event')
        ,GET_JSON_OBJECT(value,'$.properties.storeInternalName')

-------------------------------
---------微信扫码点餐
--1.order_scanResult (点餐_扫码结果)
--2.shopwx_startEnjoy （去点餐按钮点击事件）
--3.shopwx_dishListCart (在菜品列表页购物车操作)
--4.shopwx_dishDtlCart （菜品详情页购物车操作）
--5.shopwx_cart （购物车页面操作）
--6.shopwx_search （搜索）
--9.shopwx_cardExpo （购物车曝光）
--10.shopwx_dishDtlExpo （菜品详情曝光）
-----
SELECT concat(ys,ms,ds),GET_JSON_OBJECT(value,'$.event')
    ,count(1)
    ,GET_JSON_OBJECT(value,'$.properties.storeInternalName')
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${bizdate}'
  --AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  --AND value LIKE '%dishList%' 
    AND GET_JSON_OBJECT(value,'$.event') IN ('order_scanResult','shopwx_startEnjoy','shopwx_dishListCart','shopwx_dishDtlCart','shopwx_cart','shopwx_search','shopwx_cardExpo','shopwx_dishDtlExpo')
GROUP BY concat(ys,ms,ds),GET_JSON_OBJECT(value,'$.event')
,GET_JSON_OBJECT(value,'$.properties.storeInternalName')
;