--odps sql 
--********************************************************************--
--创建时间:2022-09-09 16:33:09
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




--WITH pg AS (
--    SELECT 
--        a.dish_connect_stan_id,                           	--菜品主键
--        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
--        replace(a.busi_date,'-','') 	AS ds
--    from
--    (
--        SELECT dish_connect_stan_id
--            , SUM(quantity) 											AS saleQuantity
--            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
--            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
--            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
--            , busi_date
--            ,ds
--            ,store_code
--            , COALESCE(actual_price,dish_price) 						AS dish_price
--            , dish_full_name
--        FROM edw_prd.dwd_trd_order_di 
--        where ds = '${bizdate}' 
--            and is_combo_detail = 'Y' --只取套餐明细数据
--            AND dish_type IN ('1', '3', '4') 
--            AND pos_id IN(
--                SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
--            )
--        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name
--    ) a
--)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_ratio_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
FROM (
    SELECT 
        a.store_code,
        a.mdm_dish_id,
        a.dish_type_children_code,
        a.dish_type_children_name,
        b.dish_unicode,
        a.ds
    FROM (
        SELECT
            store_code,
            dish_code,
            standard_code,
            standard_name,
            mdm_dish_id,
            case 
                when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
                when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                when dish_type_children_name = '饮料' then '1301' 
                else dish_type_children_code 
            end as dish_type_children_code,
            case 
                when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                when dish_type_children_name = '饮料' then '饮料' 
                else dish_type_children_name 
            end as dish_type_children_name,
            ds
        FROM cmdm.dim_itm_dish
        WHERE ds = '${bizdate}'
        AND is_delete = 'N' 
        AND is_sale = 'Y'
        --AND (dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
        --OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料')
        --OR dish_type_children_name IN ('捞派十佳','酒类','其他荤菜','蔬菜类','牛/羊肉','瓶装饮料','线上菜品','特色周边','河/海鲜类','手调饮品','菌菇类','甜品类','底料及礼盒','即食火锅','卤味凉菜类','根茎类','方便菜肴','菌类')
        --)
        AND dish_type_children_code IS NOT NULL
        ) a 
    LEFT JOIN (
        SELECT mdm_dish_id,dish_unicode
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT('cmdm.dim_itm_dish')
        ) b 
    ON a.mdm_dish_id = b.mdm_dish_id
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id,
        CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity,
        ds
    FROM (SELECT dish_connect_stan_id,NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0) AS pay_quantity,ds 
            FROM edw_prd.dws_trd_dish_sale_shop_di
           WHERE ds = '${bizdate}' 
          -- UNION ALL
          --SELECT dish_connect_stan_id,pay_quantity,ds 
          --  FROM pg
          -- WHERE ds = '${bizdate}' 
        )
    GROUP BY 
        dish_connect_stan_id,
        ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN (
    SELECT 
        store_code,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id,
        store_type,
        city_name,
        ds
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' 
    ) c
ON a.store_code = c.store_code
AND a.ds = c.ds
LEFT JOIN (
    select
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
    ) d 
ON a.ds = d.ds
WHERE (c.store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
GROUP BY 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
;

NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0)

a.saleQuantity-a.retreatQuantity-a.freeBenefitQuantity

	SELECT dish_connect_stan_id,ds,store_code
        , busi_date
		, SUM(quantity) 											AS saleQuantity
		, SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
		, SUM(if(dish_abnormal_status = 'freeBenefit', quantity, 0)) 	AS freeBenefitQuantity
		, SUM(if(dish_abnormal_status NOT IN ('retreat','freeBenefit'), quantity, 0)) 	AS freeBenefitQuantity
		, dish_full_name

SELECT * --order_dish_time
	FROM edw_prd.dwd_trd_order_di T1
    WHERE SUBSTR(ds,1,6)=SUBSTR('${bizdate}',1,6)
	    --AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
		AND store_name = '北京八十三店'
        AND dish_abnormal_status NOT IN ('retreat','freeBenefit')

	GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name


SELECT dish_connect_stan_id,NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0) AS pay_quantity,ds 
            FROM edw_prd.dws_trd_dish_sale_shop_di
           WHERE SUBSTR(ds,1,6)=SUBSTR('${bizdate}',1,6) 
          -- UNION ALL
          --SELECT dish_connect_stan_id,pay_quantity,ds 
          --  FROM pg
          -- WHERE ds = '${bizdate}' 
AND store_name = '北京八十三店'
AND dish_code = '03010027'


SELECT
    c.dish_code,
    c.dish_unicode,
    dish_name,
    busi_date,
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END AS work_shift,
    open_time_ex,
    quantity
    --SUM(quantity) AS dish_sales
FROM edw_prd.dwd_trd_order_di AS a
left join (
	select mdm_dish_id,dish_code,standard_id,standard_name,dish_unicode,store_name
        ,CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate
		,ds
    from cmdm.dim_itm_dish
    -- where ds='${bizdate}'
	where substr(ds,1,6)=substr('${bizdate}',1,6)
) c
on a.dish_connect_stan_id=c.mdm_dish_id
and a.ds = c.ds
    WHERE SUBSTR(a.ds,1,6)=SUBSTR('${bizdate}',1,6)
	    AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
AND c.store_name = '北京八十三店'
        AND c.dish_code = '03010027'
        AND NVL(dish_abnormal_status,'') NOT IN ('retreat','freeBenefit')
GROUP BY
    c.dish_code,
    c.dish_unicode,
    dish_name,
    busi_date,
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END
;


-----------------验证  
select
	UUID() 							AS id,				--ID
    a.dish_connect_stan_id,                           	--菜品主键
    d.store_code,									  	--门店编码
    d.store_name,									  	--门店名称
    c.dish_code,									 	--菜品统一编码
    c.dish_unicode,
    a.dish_name,								  	  	--菜品显示名称
	a.saleQuantity-a.retreatQuantity-a.freeBenefitQuantity 					AS pay_quantity,   --实收数量
    a.busi_date
    ,a.work_shift
from
(
	SELECT dish_connect_stan_id,ds,store_code
        , 
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END AS work_shift
    ,busi_date
		, dish_full_name
        , COALESCE(actual_price,dish_price) 						AS dish_price
		, max(dish_name) 											AS dish_name
		, max(dish_type) 											AS dish_type
		, SUM(quantity) 											AS saleQuantity
		, SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
		, SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
		, SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity
		, SUM(if(dish_abnormal_status = 'couponing', quantity, 0)) 	AS couponQuantity
		, SUM(COALESCE(service_charge_money, 0)) 					AS serviceChargeMoney
		, SUM(COALESCE(ignore_money, 0)) 							AS ignoreMoney
		, SUM(COALESCE(dish_discount_money, 0)) 					AS dishDiscountMoney
		, SUM(COALESCE(gift_card_money, 0)) 						AS giftCardMoney
		, SUM(COALESCE(avg_bill_discount_money, 0)) 				AS avgMoney
		, COUNT(DISTINCT pos_id)									AS order_quantity  -- 订单量
		, SUM(if(dish_abnormal_status = 'freeBenefit', quantity, 0)) 	AS freeBenefitQuantity
        , SUM(IF(T2.change_pot_detail_id IS NOT NULL,quantity,0))      AS ChangePotQuantity
	FROM edw_prd.dwd_trd_order_di T1
    LEFT JOIN (
        SELECT DISTINCT change_pot_detail_id
        FROM edw_prd.dwd_trd_order_di
        WHERE SUBSTR(ds,1,6)=SUBSTR('${bizdate}',1,6)
    )T2
    ON T1.order_dish_id = T2.change_pot_detail_id
    WHERE SUBSTR(ds,1,6)=SUBSTR('${bizdate}',1,6)
	    AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
		AND pos_id IN(
			SELECT pos_id 
            FROM edw_prd.dwd_trd_pos_bill_di 
            WHERE SUBSTR(ds,1,6)=SUBSTR('${bizdate}',1,6) 
            AND pay_status='2'
		)
	GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name, 
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END
) a
left join (
	select mdm_dish_id,dish_code,standard_id,standard_name,dish_unicode
        ,CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate
		,ds
    from cmdm.dim_itm_dish
    -- where ds='${bizdate}'
	where substr(ds,1,6)=substr('${bizdate}',1,6)
) c
on a.dish_connect_stan_id=c.mdm_dish_id
and a.ds = c.ds
INNER JOIN cmdm.dim_pub_store_basic_simple d
on d.ds='${bizdate}'
and a.store_code=d.store_code
WHERE d.store_name = '北京八十三店'
--AND c.dish_code = '03010027'
;