-- 上面的ID，缺失数据
-- 精品腹肉肥牛
-- ID：884073644
-- 熊猫形卡曼橘冰慕斯
-- ID：881456767
-- 四宫格清油麻辣锅底
-- ID：881514796
-- 社区店[873925299]
-- 上海券包方案[873910770]
WITH
    tmp1 AS ( SELECT table_bill_id ,SIZE( SPLIT( GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList") ,'},{') ) AS sum_quan ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealPrice") AS dealPrice ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealValue") AS dealValue ,"美团" AS channel FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) )    --核销券数量    --券名称    --券模版id    --售价    --原价
    ,tmp2 AS ( SELECT DISTINCT dealId ,dish_name FROM udi.ods_feishu_meituan_coupon_info_df WHERE ds = '${bizdate}' )
SELECT  *
FROM    ads INNER
JOIN    tmp2
ON      tmp1.dealId = tmp2.dealId
WHERE   dealId IN ('884073644','881456767','881514796','873925299','873910770')
;

SELECT  *
FROM    uds.ads_mbr_tripartite_coupon_di
WHERE   ds >= 20230801
AND     channel = '美团'
AND     template_id IN ('884073644','881456767','881514796','873925299','873910770')
LIMIT   100
;

WITH
    tmp1 AS ( SELECT table_bill_id ,SIZE( SPLIT( GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList") ,'},{') ) AS sum_quan ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealPrice") AS dealPrice ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealValue") AS dealValue ,"美团" AS channel FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) AND GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IN ('884073644','881456767','881514796','873925299','873910770') )    --核销券数量    --券名称    --券模版id    --售价    --原价
    ,bill AS ( SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE SUBSTRING(ds,1,6) = '${cur_month}' AND pay_status = '2' )
SELECT  DISTINCT bill.ds
FROM    tmp1 INNER
JOIN    bill
ON      tmp1.table_bill_id = bill.pos_id
;

SELECT  *
FROM    uds.ads_mbr_tripartite_coupon_di
WHERE   ds >= 20230801
AND     channel = '美团'    -- and template_id IN ('884073644','881456767','881514796','873925299','873910770')
LIMIT   100
;

SELECT  MAX_PT( 'udi.ods_feishu_meituan_coupon_info_df' )
;

WITH
    tmp AS ( SELECT DISTINCT table_bill_id ,SIZE( SPLIT( GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList") ,'},{') ) AS sum_quan ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") AS typee ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") AS dealId ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealPrice") AS dealPrice ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealValue") AS dealValue ,"美团" AS channel FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) AND GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL )    --核销券数量    --券名称    --券模版id    --售价    --原价
SELECT  table_bill_id
        ,COUNT(1) AS cnt
FROM    tmp
GROUP BY table_bill_id
;

SELECT  DISTINCT table_bill_id
        ,SIZE(
            SPLIT(
                GET_JSON_OBJECT(
                    resp_msg
                    ,"$.content.dealCouponAmountDetailList"
                )
                ,'},{'
            )
        ) AS sum_quan    --核销券数量
        ,GET_JSON_OBJECT(
            resp_msg
            ,"$.content.dealCouponAmountDetailList"
        ) AS dealCouponAmountDetailList    --券名称
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds = '${bizdate}'
AND     dr = 'N'
and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[0].type") != GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList.[1].type")
;
-- "{"code":200,"msg":"成功","content":{"vendorShopId":"020126","tableNo":"3","vendorOrderId":"020126_2023052600066_201247394","payAmount":19.00,"payActualAmount":19.00,"payAllowanceAmount":0.00,"merchantAmount":969.00,"merchantAllowanceAmount":50.00,"actualAmount":1019.00,"useDealCoupon":true,"dealCouponAmount":1000,"dealCouponAmountDetailList":[{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5}],"dealCouponList":[{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"230145992686","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"181857792706","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"292953892474","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"167712592603","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"197281292557","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"097574792503","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"142531192458","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"083548792089","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"115746492104","couponAmount":100,"couponConsumeResult":10,"dealType":1},{"dealId":841016192,"dealPrice":95,"dealValue":100,"couponBuyPrice":95,"couponCode":"189305592764","couponAmount":100,"couponConsumeResult":10,"dealType":1}],"promotionAmount":0.00,"promotionList":[{"promotionValue":0.00,"promotionType":1}],"dpOrderId":"0526216915904","dpOrderPayTime":"2023-05-26 20:13:48","dpHuiSerialNumber":"80006949312","dpHuiTradeNo":"23052611100400390003674068000396"}}"

SELECT  table_bill_id
        ,a_json
FROM    (
            SELECT  table_bill_id
                    ,SPLIT(
                        GET_JSON_OBJECT( resp_msg ,"$.content.dealCouponAmountDetailList" )
                        ,'},{'
                    ) AS a_list
            FROM    udi.ods_pos_pro_pay_detail_df
            WHERE   ds = '${bizdate}'
            AND     dr = 'N'
            and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
            AND     table_bill_id = '5C42EBB99EA25F2605480284BF8FC000'
        ) a
LATERAL VIEW EXPLODE(a_list) a_list_tab AS a_json
;
-- "[{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5},{"type":20,"dealCouponAmount":100,"dealActualAmount":95,"dealAllowanceAmount":5}]"

WITH
    tmp AS ( SELECT table_bill_id ,GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList") AS a_list FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) AND table_bill_id = '5C42EFB86718502E020040FE5C228000' )
SELECT  EXPLODE(SPLIT(regexp2,';'))
FROM    (
            SELECT  regexp1
                    ,REGEXP_REPLACE(regexp1,'\\}\\,','};') AS regexp2
            FROM    (
                        SELECT  a_list
                                ,REGEXP_REPLACE(a_list,'\\[|\\]','') AS regexp1
                        FROM    tmp
                    ) t
        ) t
;

SELECT  DISTINCT table_bill_id
        ,SIZE(
            SPLIT(
                GET_JSON_OBJECT( resp_msg ,"$.content.dealCouponAmountDetailList" )
                ,'},{'
            )
        ) AS sum_quan
        ,GET_JSON_OBJECT(    --核销券数量
            resp_msg
            ,"$.content.dealCouponAmountDetailList.[0].type"
        ) AS typee
        ,GET_JSON_OBJECT(
            resp_msg
            ,"$.content.dealCouponList.[0].dealId"
        ) AS dealId    --券名称
        ,GET_JSON_OBJECT(    --券模版id
            resp_msg
            ,"$.content.dealCouponList.[0].dealPrice"
        ) AS dealPrice
        ,GET_JSON_OBJECT(    --售价
            resp_msg
            ,"$.content.dealCouponList.[0].dealValue"
        ) AS dealValue
        ,"美团" AS channel    --原价
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds = '${bizdate}'
AND     dr = 'N'
and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
;

SELECT  table_bill_id
        ,sum_quan    --核销券数量
        ,typee    --券名称
        ,dealID    --券模板id
        ,dealPrice    --售价
        ,dealValue    --原价
FROM    (
            SELECT  table_bill_id
                    ,SIZE(dealCouponAmountDetailList) AS sum_quan
                    ,dealCouponAmountDetailList_new
                    ,dealCouponList_new
            FROM    (
                        SELECT  table_bill_id
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT(
                                                resp_msg
                                                ,"$.content.dealCouponAmountDetailList"
                                            )
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponAmountDetailList
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList")
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponList
                        FROM    udi.ods_pos_pro_pay_detail_df
                        WHERE   ds = '${bizdate}'
                        AND     dr = 'N'
                        and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
                        AND     table_bill_id = '5C42EFB86718502E020040FE5C228000'
                    ) t1
            LATERAL VIEW EXPLODE(dealCouponAmountDetailList) t2 AS dealCouponAmountDetailList_new
            LATERAL VIEW EXPLODE(dealCouponList) t3 AS dealCouponList_new
        ) t
LATERAL VIEW JSON_TUPLE(dealCouponAmountDetailList_new,'type') t1 AS typee
LATERAL VIEW JSON_TUPLE(dealCouponList_new,'dealID','dealPrice','dealValue') t2 AS dealID,dealPrice,dealValue
;

SELECT  DISTINCT table_bill_id
        ,SIZE(
            SPLIT(
                GET_JSON_OBJECT( resp_msg ,"$.content.dealCouponAmountDetailList" )
                ,'},{'
            )
        ) AS sum_quan
        ,GET_JSON_OBJECT(    --核销券数量
            resp_msg
            ,"$.content.dealCouponAmountDetailList.[0].type"
        ) AS typee
        ,GET_JSON_OBJECT(
            resp_msg
            ,"$.content.dealCouponList.[0].dealId"
        ) AS dealId    --券名称
        ,GET_JSON_OBJECT(    --券模版id
            resp_msg
            ,"$.content.dealCouponList.[0].dealPrice"
        ) AS dealPrice
        ,GET_JSON_OBJECT(    --售价
            resp_msg
            ,"$.content.dealCouponList.[0].dealValue"
        ) AS dealValue
        ,"美团" AS channel    --原价
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds = '${bizdate}'
AND     dr = 'N'
and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
AND     GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList.[0].dealId") IS NOT NULL
;

WITH
    tmp AS ( SELECT table_bill_id ,TYPEE FROM ( SELECT table_bill_id ,dealCouponAmountDetailList_new FROM ( SELECT table_bill_id ,SPLIT( REGEXP_REPLACE( REGEXP_REPLACE( GET_JSON_OBJECT(resp_msg,"$.content.dealCouponAmountDetailList") ,'\\[|\\]','') ,'\\}\\,','};') ,';') dealCouponAmountDetailList FROM udi.ods_pos_pro_pay_detail_df WHERE ds = '${bizdate}' AND dr = 'N' AND ( table_bill_id IS NOT NULL AND table_bill_id <> '' ) AND table_bill_id IN ('5E4061BA0419667A0F4E9751EDCC3000') ) t1 LATERAL VIEW EXPLODE(dealCouponAmountDetailList) t2 AS dealCouponAmountDetailList_new ) t LATERAL VIEW JSON_TUPLE(dealCouponAmountDetailList_new,'type') t1 AS typee )    --AND     table_bill_id = '5C42EFB86718502E020040FE5C228000'
SELECT  table_bill_id
        ,COUNT(DISTINCT typee) AS cnt
FROM    tmp
GROUP BY table_bill_id
HAVING  cnt > 1
;

SELECT  table_bill_id
        ,GET_JSON_OBJECT(
            resp_msg
            ,"$.content.dealCouponAmountDetailList"
        )
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds = '${bizdate}'
AND     dr = 'N'
and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
AND     table_bill_id IN ('5E4061BA0419667A0F4E9751EDCC3000')
;

SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= 20230101 pos_id = '5E4061BA0419667A0F4E9751EDCC3000'
;

SELECT  table_bill_id
        ,typee    --券名称
        ,dealID    --券模板id
        ,dealPrice    --售价
        ,dealValue    --原价
FROM    (
            SELECT  table_bill_id
                    ,dealCouponAmountDetailList_new
                    ,dealCouponList_new
            FROM    (
                        SELECT  table_bill_id
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT( resp_msg ,"$.content.dealCouponAmountDetailList" )
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponAmountDetailList
                                ,SPLIT(
                                    REGEXP_REPLACE(
                                        REGEXP_REPLACE(
                                            GET_JSON_OBJECT(resp_msg,"$.content.dealCouponList")
                                            ,'\\[|\\]'
                                            ,''
                                        )
                                        ,'\\}\\,'
                                        ,'};'
                                    )
                                    ,';'
                                ) dealCouponList
                        FROM    udi.ods_pos_pro_pay_detail_df
                        WHERE   ds = '${bizdate}'
                        AND     dr = 'N'
                        and     ( table_bill_id IS NOT NULL AND table_bill_id <> '' )
                        AND     table_bill_id = '5E4061BA0419667A0F4E9751EDCC3000'
                    ) t1
            LATERAL VIEW EXPLODE(dealCouponAmountDetailList) t2 AS dealCouponAmountDetailList_new
            LATERAL VIEW EXPLODE(dealCouponList) t3 AS dealCouponList_new
        ) t
LATERAL VIEW JSON_TUPLE(dealCouponAmountDetailList_new,'type') t1 AS typee
LATERAL VIEW JSON_TUPLE(dealCouponList_new,'dealId','dealPrice','dealValue') t2 AS dealID,dealPrice,dealValue
GROUP BY table_bill_id
         ,typee    --券名称
         ,dealID    --券模板id
         ,dealPrice    --售价
         ,dealValue    --原价
;

