--odps sql 
--********************************************************************--
--创建时间:2025-08-25 18:38:58
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with table1 as (
    select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = '${today-1}'--MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')

)
,
table11 as (
    select store_code,shop_name,dish_unicode,dish_name,standard_name
    from table1 
    GROUP BY store_code,shop_name,dish_unicode,dish_name,standard_name
)
,table2 as (
SELECT
  store_code,
  dish_unicode,
  dish_type_children_code,
  qty_hj,
  practice_all,
  qty_dx,
  dl_ro,
  id,
  taste_type_id,
  ds
 FROM alg_prd.ads_pot_dish_month_ratio_di
 WHERE ds < '20250824' 
  and ds > '20250724'
)
select   a.store_code,
  a.dish_unicode,
  a.practice_all,
  qty_dx,
  b.shop_name,
  dish_name,
  standard_name,
  ds
   from table2 a 
   left join table11 b 
   on a.store_code = b.store_code
   and a.dish_unicode =b.dish_unicode;





WITH gd AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') 	AS ds,
        practice
        ,dish_id
        ,pos_store_id
    from
    (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
            ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','') AS practice
            ,dish_id
            ,pos_store_id
            , COALESCE(actual_price,dish_price) 						AS dish_price
            , dish_full_name
        FROM edw_prd.dwd_trd_order_di 
        where ds >= '${bizdate_7}' 
                      AND ds <= '${bizdate}' 
            and is_combo_detail = 'N' --不取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
            --AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,dish_id,pos_store_id,COALESCE(actual_price,dish_price),dish_full_name,REPLACE(REPLACE(practice,'放同一边',''),'放对角','')
    ) a
)

,table1 as (
SELECT
    store_code,
    dish_code,
    store_name,
    standard_code,
    standard_name,
    mdm_dish_id,
    dish_unicode,
    dish_name,
    dish_type_children_name,
    ds
FROM cmdm.dim_itm_dish
WHERE ds >= '${bizdate_30}'
    AND ds <= '${bizdate}' 
--AND is_delete = 'N' 
--AND is_sale = 'Y'
AND dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类')
)
,
final as (
select dish_connect_stan_id,a.ds,
pay_quantity as sale_qty,
practice,
pos_store_id,
b.dish_unicode,b.dish_name,dish_type_children_name,standard_name,store_name

from gd  a 
left join table1 b 
on a.dish_connect_stan_id = b.mdm_dish_id
)
,all as (
select ds,store_name,dish_name,dish_type_children_name,standard_name,practice,sale_qty from final
where store_name is not null
and sale_qty <> 0
group by ds,store_name,dish_name,dish_type_children_name,standard_name,practice,sale_qty
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_pot_dish_sale_dev PARTITION (ds = '${today}')
select store_name,dish_name,dish_type_children_name,standard_name,practice,sum(sale_qty) as sum_qty from all
GROUP BY store_name,dish_name,dish_type_children_name,standard_name,practice


;

CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_pot_dish_sale_dev1106(
	store_name STRING COMMENT '门店名称',
	 dish_name STRING COMMENT '菜品名称',
	 order_dish_time_ex STRING COMMENT '下单时间',
	 pos_id STRING COMMENT '账单id',
	 practice STRING COMMENT '口味类型',
	 quantity STRING COMMENT '口味销量'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='锅底口味销量表_0724-0824');




select *  FROM edw_prd.dwd_trd_order_di 
WHERE ds = MAX_PT('edw_prd.dwd_trd_order_di');


with table1 as (
select store_name,dish_name,order_dish_time_ex,pos_id,practice,quantity,pos_store_id FROM edw_prd.dwd_trd_order_di 
WHERE ds >= 20251030
AND (practice LIKE '%加浓%' OR practice LIKE '%加麻%' OR practice LIKE '%加辣%' 
OR practice LIKE '%减麻%' OR practice LIKE '%减辣%' OR practice LIKE '%无渣%' OR practice LIKE '%加 浓%')
)
,table2 as 
(
select * from cmdm.dim_pub_store_basic
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
and store_type = '大陆'
     AND store_name not IN (
    '石家庄一店', '杭州四十二店', '秦皇岛二店', '北京二店', '广州六十七店', 
    '珠海一店', '太原二店', '蚌埠一店', '义乌二店', '宁波一店', 
    '深圳新一店', '郑州四十一店', '昆明七店', '杭州十九店', '南阳一店', 
    '开封三店', '南宁三店', '石家庄四店', '合肥三店', '广州二店', 
    '菏泽二店', '北京四十七店', '沧州一店', '长春二店', '三亚三店', 
    '厦门三店', '新乡二店', '杭州八店', '银川一店', '湛江一店', 
    '佛山一店', '晋中一店', '杭州二十六店', '芜湖一店', '包头一店', 
    '兰州三店', '南宁二店', '唐山一店', '长治一店', '西安十店', '福州二店',
    '榆林二店', '哈尔滨二店', '淮安一店', '兰州二店', '长沙三十二店', '北京四十二店','北京五十二店','北京六店','北京二十店',
    '广州三十二店', '上海一百店', '东莞一店', '北京六店', '北京十六店','沈阳一店','北京九店','北京十店','无锡二店','上海一店',
    '上海四店','上海八店','天津三店','天津五店','石家庄二店','常熟一店','石家庄三店','杭州一店','杭州三店','苏州二店','无锡一店',
    '珠海一店','镇江一店','苏州三店','南京一店','南京二店','南京四店','合肥一店','常州一店','上海十四店','西安九店',
    '西安六店','西安七店','广州二店','广州三店','广州四店','郑州六店','三亚一店','南宁七店','深圳二十三店','武汉十三店','青岛十一店','上海六十一店',
    '哈尔滨七店','深圳三十六店','西宁一店','济宁五店','苏州二十四店','杭州三十二店','北京六十三店','兴化一店','淄博一店','长沙二十三店'
    ,'杭州十三店','潮州一店','福州十一店','杭州四店','兰州十店','上海一百零六店','钦州一店','凯里一店',
    '福州十四店','西安十五店','上海四十一店','杭州四店','太原十一店','义乌二店','郑州二十九店','宁波九店','北京二店','上海四十五店','仙居一店','珠海六店',
    '渭南三店','苏州十四店','福州十七店','衡阳一店','厦门十一店','上海八十七店','厦门一店','晋江四店','西安一店','北京五十三店','昆明五店','昆明四店','昆明三店',
'昆明二店','昆明一店','深圳十八店','合肥五店','上海二十一店','南京二十八店','广州四十四店','杭州四十二店','深圳新一店','石家庄一店','沈阳二店',
'合肥三店','厦门三店','义乌二店','广州六十七店','北京二店','唐山一店','常州二店','沧州一店','北京四十七店','乌鲁木齐一店','芜湖一店','长春新四店','广州三店','合肥二十一店',
'淮安一店','上海一百店','安庆一店','福州十一店','珠海一店','广州二店','哈尔滨二店','北京六店','三亚三店','广州三十店','台州二店','临沂四店','合肥五店','哈尔滨七店','肥西一店',
'宁德一店','合肥二店','清远二店',
'深圳三十三店')
)
--INSERT OVERWRITE TABLE alg_prd_dev.ads_pot_dish_sale_dev1106 PARTITION (ds = '${today}')
,table3 as (
select a.store_name,dish_name,order_dish_time_ex,pos_id,practice,quantity
from table1 a 
inner join table2 b 
on a.pos_store_id = b.pos_store_id
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_pot_dish_sale_dev1106 PARTITION (ds = '${today}part1')
select * from table3


;
drop table if EXISTS alg_prd_dev.ads_pot_dish_sale_dev1106
;
select store_name,count(1) FROM edw_prd.dwd_trd_order_di 
WHERE ds >= 20251030
AND (practice LIKE '%加浓%' OR practice LIKE '%加麻%' OR practice LIKE '%加辣%' 
OR practice LIKE '%减麻%' OR practice LIKE '%减辣%' OR practice LIKE '%无渣%' OR practice LIKE '%加 浓%')
GROUP BY store_name;








with table1 as (
select store_name,dish_name,practice,quantity,pos_store_id FROM edw_prd.dwd_trd_order_di 
WHERE ds >= 20251001
and ds <= 20251031
AND (practice LIKE '%加浓%' OR practice LIKE '%加麻%' OR practice LIKE '%加辣%' 
OR practice LIKE '%减麻%' OR practice LIKE '%减辣%' OR practice LIKE '%无渣%' OR practice LIKE '%加 浓%')
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_pot_dish_sale_dev1110 PARTITION (ds = '1001-1031')
select store_name,pos_store_id,dish_name,practice,sum(quantity)
from table1
group by store_name,pos_store_id,dish_name,practice
;


CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_pot_dish_sale_dev1110(
	store_name STRING COMMENT '门店名称',
	 dish_name STRING COMMENT '菜品名称',
	 practice STRING COMMENT '口味类型',
	 quantity STRING COMMENT '口味销量',
     pos_store_id STRING COMMENT '门店id'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='门店10月口味销量');