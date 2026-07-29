
--4季度之前
WITH tb AS (
    SELECT ds,parent_category_name,store_name,
            (
                sum(IF(((order_date_recommend=order_date_real_order) or ((order_date_recommend>order_date_real_order) and (order_date_recommend-order_date_real_order < avg_sale) or ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0))
        )/(
                sum(if(inventory>0,1,0))
            ) AS yc
        FROM alg_prd.ads_seal_stock_all_index_di
        WHERE ds >= 20240901
        AND store_name IN ('北京八十二店','天津六店','天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店',
                        '天津三店','天津九店','天津十店','天津十二店','天津二十店','天津二十五店','天津三十三店',
                        '天津三十四店','秦皇岛一店','天津三十一店','天津十九店','天津十三店','唐山一店','唐山三店',
                        '天津四店','天津五店','天津七店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆三店','重庆十店','重庆二十三店',
                        '杭州八店','杭州二店','杭州二十八店','杭州二十店','杭州二十二店','杭州二十九店','杭州二十六店',
                        '杭州二十七店','杭州二十三店','杭州二十四店','杭州二十五店','杭州二十一店','杭州九店',
                        '杭州六店','杭州三店','杭州三十八店','杭州三十二店','杭州三十九店','杭州三十七店','杭州三十三店',
                        '杭州三十四店','杭州三十五店','杭州三十一店','杭州十八店','杭州十店','杭州十二店','杭州十九店',
                        '杭州十六店','杭州十七店','杭州十三店','杭州十四店','杭州十五店','杭州十一店','杭州四店',
                        '杭州四十店','杭州四十二店','杭州四十三店','杭州五店','湖州二店','湖州七店','湖州一店','诸暨二店',
                        '嘉兴二店','嘉兴四店','嘉兴五店','嘉善一店','平湖二店','平湖一店','安吉一店','诸暨一店',
                        '新昌一店','嵊州二店','绍兴一店','长兴一店','海宁一店','绍兴二店','绍兴三店','绍兴四店',
                        '绍兴五店','杭州四十四店','杭州一店','慈溪二店','慈溪一店','奉化一店','乐清一店','临海一店',
                        '宁波八店','宁波二十一店','宁波九店','宁波六店','宁波三店','宁波十八店','宁波十二店',
                        '宁波十六店','宁波十一店','宁波四店','宁波一店','台州二店','台州六店','台州一店','温岭一店',
                        '仙居一店','象山一店','舟山一店','南宁一店','南宁二店','南宁五店','南宁六店','南宁七店',
                        '南宁十三店','抚州一店','赣州二店','赣州一店','吉安二店','吉安一店','景德镇一店','九江二店',
                        '南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店','南昌十店','南昌十一店',
                        '南昌四店','南昌五店','南昌一店','上饶二店','新余一店','鹰潭一店','宜春新一店')
        GROUP BY ds,parent_category_name,store_name
)
SELECT ds,parent_category_name,store_name,yc
FROM tb
order by yc ASC

;

--1021
SELECT ds,parent_category_name,
    (sum(IF(((order_date_recommend=order_date_real_order) or ((order_date_recommend>order_date_real_order) and (order_date_recommend-order_date_real_order < avg_sale) or ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0))
)/(sum(if(inventory>0,1,0)))
FROM alg_prd.ads_seal_stock_all_index_di
WHERE ds >= 20240901
  AND store_name IN ('南平一店','宁德一店','福州七店','福州三店','福州九店','福州二店','福州五店','福州八店',
'福州六店','福州十一店','福州十七店','福州十二店','福州十六店','福州十四店','福州十店',
'福州四店','福州新一店','福清一店','罗源一店','莆田一店','莆田三店','莆田二店','莆田四店',
'霞浦一店','三亚一店','三亚三店','三亚二店','三亚四店','儋州一店','海口一店','海口三店',
'海口二店','海口八店','海口六店','海口四店','海口九店','北海一店','北海二店','南宁三店',
'南宁九店','南宁十二店','柳州一店','柳州二店','柳州四店','桂林一店','桂林三店','桂林二店',
'玉林一店','百色一店','贵港二店','钦州一店','钦州二店','防城港一店','仙游一店','南安一店',
'厦门一店','厦门七店','厦门三店','厦门九店','厦门二十一店','厦门五店','厦门六店',
'厦门十一店','厦门十三店','厦门十二店','厦门十八店','厦门十六店','厦门十四店','厦门四店',
'安溪一店','德化一店','惠安一店','晋江一店','晋江二店','晋江四店','泉州一店','泉州三店',
'泉州二店','泉州六店','泉州四店','漳州三店','漳州二店','漳浦一店','石狮一店','石狮二店',
'龙岩一店','龙海一店')
GROUP BY ds,parent_category_name
;


--1104
SELECT ds,parent_category_name,
    (sum(IF(((order_date_recommend=order_date_real_order) or ((order_date_recommend>order_date_real_order) and (order_date_recommend-order_date_real_order < avg_sale) or ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0))
)/(sum(if(inventory>0,1,0)))
FROM alg_prd.ads_seal_stock_all_index_di
WHERE ds >= 20240901
  AND store_name IN ('上海一店','上海一百零一店','上海一百零三店','上海一百零五店','上海一百零六店','上海七十一店',
'上海七十七店','上海七十四店','上海七十店','上海七店','上海三十六店','上海三十四店',
'上海九十三店','上海九十店','上海二十七店','上海二十二店','上海二十八店','上海五十九店',
'上海五十二店','上海五十五店','上海五店','上海八十一店','上海八十七店','上海六十五店',
'上海六十六店','上海六店','上海十七店','上海十三店','上海十二店','上海十八店','上海四十一店',
'上海四十三店','海新晟上海品牌一店','上海四十二店','上海四店','义乌一店','义乌三店','义乌二店',
'兰溪一店','平阳一店','永嘉一店','永康一店','温州一店','温州七店','温州三店','温州二店',
'温州五店','温州八店','瑞安一店','苍南一店','衢州一店','衢州二店','金华一店','金华三店',
'丽江一店','丽江二店','保山一店','大理一店','大理二店','娄底一店','岳阳一店','岳阳二店',
'常德一店','常德二店','张家界一店','文山一店','昆明一店','昆明七店','昆明三店','昆明九店',
'昆明二店','昆明五店','昆明八店','昆明六店','昆明十一店','昆明十五店','昆明四店','普洱一店',
'曲靖一店','株洲一店','株洲二店','永州一店','汨罗一店','湘潭一店','湘潭三店','湘潭二店',
'玉溪一店','益阳一店','红河一店','衡阳一店','衡阳二店','邵阳一店','郴州一店','长沙一店',
'长沙七店','长沙三十一店','长沙三十三店','长沙三十二店','长沙三十五店','长沙三十店',
'长沙三店','长沙二十一店','长沙二十七店','长沙二十三店','长沙二十九店','长沙二十二店',
'长沙二十八店','长沙二店','长沙五店','长沙八店','长沙六店','长沙十一店','长沙十三店',
'长沙十二店','长沙十五店','长沙十八店','长沙十六店','长沙十店','昆明十七店')
GROUP BY ds,parent_category_name
;



--全部
SELECT ds,parent_category_name,
    (sum(IF(((order_date_recommend=order_date_real_order) or ((order_date_recommend>order_date_real_order) and (order_date_recommend-order_date_real_order < avg_sale) or ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0))
)/(sum(if(inventory>0,1,0)))
FROM alg_prd.ads_seal_stock_all_index_di
WHERE ds >= 20240901
GROUP BY ds,parent_category_name
;




------3季度之前
SELECT ds,parent_category_name,
    (sum(IF(((order_date_recommend=order_date_real_order) or ((order_date_recommend>order_date_real_order) and (order_date_recommend-order_date_real_order < avg_sale) or ((order_date_recommend<order_date_real_order) and (simulation_inventory>reduce_sale_out)))) and inventory>0,1,0))
)/(sum(if(inventory>0,1,0)))
--,SUM([海豹系统门店库存_12点_])/SUM([销售出库]) 
,SUM(inventory)/SUM(reduce_sale_out) AS "周转天数"
--SUM([理论期初库存_12点_])/SUM([销售出库])
,SUM(simulation_inventory)/SUM(reduce_sale_out) AS "算法周转天数"
--SUM([理论期初库存12点_运营])/SUM([销售出库])  --[海豹系统门店库存_12点_]+[订货日运营推荐量]-[订货日实际下单数]
,SUM(inventory + order_date_recommend_byyy - order_date_real_order)/SUM(reduce_sale_out) AS "运营周转天数"
--([订货日推荐订货数]=[订货日实际下单数])
,SUM(IF(order_date_recommend = order_date_real_order AND inventory>0,1,0)) "推荐采纳率"
--([订货日推荐订货数]>[订货日实际下单数]) and ([订货日推荐订货数]-[订货日实际下单数] < [近7日均销])
,SUM(IF(order_date_recommend > order_date_real_order AND order_date_recommend - order_date_real_order <avg_sale AND inventory>0,1,0)) "推荐>实际<均销"
--(([订货日推荐订货数]<[订货日实际下单数]) and ([理论期初库存_12点_]>[销售出库]))
,SUM(IF(order_date_recommend < order_date_real_order AND simulation_inventory > reduce_sale_out AND inventory>0,1,0)) "推荐<实际但未售罄"
--排查问题
--([订货日推荐订货数]>[订货日实际下单数]) and ([订货日推荐订货数]-[订货日实际下单数] > [近7日均销])
,SUM(IF(order_date_recommend > order_date_real_order AND order_date_recommend - order_date_real_order > avg_sale AND inventory>0,1,0)) "推荐>实际<均销"
--(([订货日推荐订货数]<[订货日实际下单数]) and ([理论期初库存_12点_]<[销售出库]))
,SUM(IF(order_date_recommend < order_date_real_order AND simulation_inventory < reduce_sale_out AND inventory>0,1,0)) "推荐<实际售罄"
--,if([海豹系统门店库存_12点_]<[销售出库] and [海豹系统门店库存_12点_]>0,1,0)
,SUM(if(inventory<reduce_sale_out and inventory>0,1,0)) AS "售罄数量"
--样本量 sum(if([海豹系统门店库存_12点_]>0,1,0))
,sum(if(inventory>0,1,0)) AS "样本量"

FROM alg_prd.ads_seal_stock_all_index_di
WHERE ds >= 20240901
  AND store_name IN ('北京八十二店','天津六店','天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店',
                        '天津三店','天津九店','天津十店','天津十二店','天津二十店','天津二十五店','天津三十三店',
                        '天津三十四店','秦皇岛一店','天津三十一店','天津十九店','天津十三店','唐山一店','唐山三店',
                        '天津四店','天津五店','天津七店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆三店','重庆十店','重庆二十三店',
                        '杭州八店','杭州二店','杭州二十八店','杭州二十店','杭州二十二店','杭州二十九店','杭州二十六店',
                        '杭州二十七店','杭州二十三店','杭州二十四店','杭州二十五店','杭州二十一店','杭州九店',
                        '杭州六店','杭州三店','杭州三十八店','杭州三十二店','杭州三十九店','杭州三十七店','杭州三十三店',
                        '杭州三十四店','杭州三十五店','杭州三十一店','杭州十八店','杭州十店','杭州十二店','杭州十九店',
                        '杭州十六店','杭州十七店','杭州十三店','杭州十四店','杭州十五店','杭州十一店','杭州四店',
                        '杭州四十店','杭州四十二店','杭州四十三店','杭州五店','湖州二店','湖州七店','湖州一店','诸暨二店',
                        '嘉兴二店','嘉兴四店','嘉兴五店','嘉善一店','平湖二店','平湖一店','安吉一店','诸暨一店',
                        '新昌一店','嵊州二店','绍兴一店','长兴一店','海宁一店','绍兴二店','绍兴三店','绍兴四店',
                        '绍兴五店','杭州四十四店','杭州一店','慈溪二店','慈溪一店','奉化一店','乐清一店','临海一店',
                        '宁波八店','宁波二十一店','宁波九店','宁波六店','宁波三店','宁波十八店','宁波十二店',
                        '宁波十六店','宁波十一店','宁波四店','宁波一店','台州二店','台州六店','台州一店','温岭一店',
                        '仙居一店','象山一店','舟山一店','南宁一店','南宁二店','南宁五店','南宁六店','南宁七店',
                        '南宁十三店','抚州一店','赣州二店','赣州一店','吉安二店','吉安一店','景德镇一店','九江二店',
                        '南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店','南昌十店','南昌十一店',
                        '南昌四店','南昌五店','南昌一店','上饶二店','新余一店','鹰潭一店','宜春新一店')
GROUP BY ds,parent_category_name
;