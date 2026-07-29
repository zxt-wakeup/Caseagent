--odps sql 
--********************************************************************--
--创建时间:2022-11-23 14:23:54
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


销量计算规则：t-2菜品总销量计算。
如：A门店使用区域榜单，榜单地区包括北京市、上海市，销量计算周期为7天，每天8:00更新，榜单有效期为10月25日-11月30日
则：A门店25日早上8:00之后刷新ipad，区域榜单基数为17日-23日参与榜单计算的菜品在北京、上海地区按照销量排名，
    A门店榜单菜品为：A门店的菜品按照区域排名位于前10的菜品（如区域榜单销量排名top1、top2分别为菜品1、菜品2，
    A门店无菜品1，有菜品2，则A门店榜单top1为菜品2）。

店 地区 分类 菜 1天销量 7天销量 30天销量

门店编码 门店名称 地区编码 地区(市/县/区) 菜品分类编码 菜品分类名称 菜品编码 菜品名称 1天销量 近7天销量 近30天销量



WITH 
--近一天销量
  store_dish_data AS (
    SELECT
    a.store_code
    ,a.dish_type_children_code
    ,a.dish_unicode
    ,a.ds
    ,SUM(b.sale_quantity) as sale_quantity
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds = '${yestdate}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.ds = b.ds 
    AND a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds = '${yestdate}'
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_type_children_code,a.dish_unicode,a.ds
  ),
--近7天销量
  store_dish_data7 AS (
    SELECT
    a.store_code
    ,a.dish_unicode
    ,SUM(b.sale_quantity) as sale_quantity
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${yestdate}' 
          AND ds > '${yestdate_7}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.ds = b.ds 
    AND a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds <= '${yestdate}' 
      AND a.ds > '${yestdate_7}' 
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_unicode
  ),
--近30天销量
  store_dish_data30 AS (
    SELECT
    a.store_code
    ,a.dish_unicode
    ,SUM(b.sale_quantity) as sale_quantity
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${yestdate}' 
          AND ds > '${yestdate_30}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.ds = b.ds 
    AND a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds <= '${yestdate}' 
      AND a.ds > '${yestdate_30}' 
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_unicode
  ),
  store_data AS (
    SELECT
    store_code
    ,area_city_id
    ,area_level
    ,pro_id
    FROM
    cmdm.dim_pub_store_basic
    WHERE
    ds = '${yestdate}'
    AND store_type='大陆'
  ),
  order_data AS (
    select
    base_data.store_code
    ,store_data.area_city_id
    ,q1.dish_type_children_code
    ,base_data.dish_unicode
    ,q1.ds
    ,q1.sale_quantity AS qty
    ,q7.sale_quantity AS qty7
    ,base_data.sale_quantity AS qty30
    FROM
    store_dish_data30 AS base_data
    LEFT JOIN store_dish_data AS q1 
        ON base_data.store_code = q1.store_code 
       AND base_data.dish_unicode = q1.dish_unicode
    LEFT JOIN store_dish_data7 AS q7 
        ON base_data.store_code = q7.store_code 
       AND base_data.dish_unicode = q7.dish_unicode
    JOIN store_data 
        ON base_data.store_code = store_data.store_code
    WHERE base_data.sale_quantity > 0

  )
--INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_classify_reg_di PARTITION (ds)
select store_code               --门店编码
      ,area_city_id             --城市编码
      ,dish_type_children_code  --菜品小类编码
      ,dish_unicode  --菜品编码
      ,ds                       AS adb_time   --业务时间
      ,qty                      --菜品数量
      ,qty7                      --近7天菜品数量
      ,qty30                      --近30天菜品数量
      ,ds
  from order_data 
  --order by store_code,dish_type_children_code,ds
  WHERE store_code = '120113'
  ;



SELECT a.dish_code,COUNT(DISTINCT a.dish_name)
    FROM
    cmdm.dim_itm_dish a
    WHERE a.ds = '${bizdate}'
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
     group by a.dish_code HAVING COUNT(DISTINCT a.dish_name) > 1;

SELECT a.dish_unicode,dish_type_children_code,dish_type_children_name,a.dish_name
    FROM
    cmdm.dim_itm_dish a
    WHERE a.ds >= '${bizdate}'
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
     AND a.dish_unicode = '20301'
     --AND a.dish_unicode = '04164'
     group by a.dish_unicode,dish_type_children_code,dish_type_children_name,a.dish_name;



SELECT dish_type_children_code AS dish_type_children_code
     ,dish_unicode AS dish_unicode
	,row_number() OVER (PARTITION BY dish_type_children_code ORDER BY SUM(qty) DESC) AS q1
     , SUM(qty) AS qty
     , SUM(qty7) AS qty7
     , SUM(qty30) AS qty30
     , ds AS ds
 FROM alg_prd.ads_dishes_recommend_di  
 WHERE  area_city_id IN (330200)
 AND ds = '20221123'
 AND dish_type_children_code IS NOT NULL
 group by dish_type_children_code,dish_unicode,ds
 ;




 -----------------------------20221229--------------------------------
 CREATE TABLE IF NOT EXISTS alg_prd.ods_dish_recommend_hot_list_di(
	list_code STRING COMMENT '榜单id',
    list_name STRING COMMENT '榜单名称',
    foreign_name STRING COMMENT '对外名称',
    list_eff_start STRING COMMENT '榜单有效期开始时间',
    list_eff_end STRING COMMENT '榜单有效期结束时间',
    list_level STRING COMMENT '榜单级别*',
    list_region STRING COMMENT '榜单地区*',
    qty_choose int COMMENT '菜品数量*',
    qty_compute STRING COMMENT '销量计算周期*',
    qty_up_time STRING COMMENT '销量更新周期',
    up_time STRING COMMENT '更新时间',
    rules_introduce STRING COMMENT '规则介绍',
    sales_show STRING COMMENT '销量展示',
    dish_type_parent_code STRING COMMENT '菜品分类*',
    not_par_dish STRING COMMENT '不参与计算的菜品'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='热门榜单信息');

CREATE TABLE IF NOT EXISTS alg_prd.ads_dish_recommend_hot_list_di(
    list_code STRING COMMENT '榜单id',
    list_name STRING COMMENT '榜单名称',
    store_code STRING COMMENT '门店编码',
    dish_unicode STRING COMMENT '菜品编码',
    sales_qty double COMMENT '菜品销量',
    adb_time STRING COMMENT '业务时间',
    etl_time STRING COMMENT '数据写入时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='输出热门榜单菜品信息');

CREATE TABLE IF NOT EXISTS alg_prd.ods_dish_recommend_constant_label_di(
    label_code STRING COMMENT '标签id',
    activity_name STRING COMMENT '活动名称',
    activity_start_time STRING COMMENT '活动开始时间',
    activity_end_time STRING COMMENT '活动结束时间',
    label_name STRING COMMENT '标签名称',
    billing_rules STRING COMMENT '账单规则*',
    order_rules STRING COMMENT '排序规则',
    dish_num int COMMENT '菜品数量*',
    dish_type_parent_code STRING COMMENT '菜品分类*'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='常点标签');


CREATE TABLE IF NOT EXISTS alg_prd.ads_dish_recommend_constant_label_di(
    label_code STRING COMMENT '标签id',
    label_name STRING COMMENT '标签名称',
    mbr_id STRING COMMENT '会员id',
    dish_unicode STRING COMMENT '菜品编码',
    sales_qty double COMMENT '菜品销量',
    adb_time STRING COMMENT '业务时间',
    etl_time STRING COMMENT '数据写入时间'

) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='输出常点标签数据');



-------热门榜单信息 测试数据插入
INSERT INTO TABLE alg_prd_dev.ods_dish_recommend_hot_list_di PARTITION (ds= '${yestdate}')
SELECT
     '001' AS list_code --榜单id
    ,'热门榜单1' AS list_name --榜单名称
    ,'热门榜单2' AS foreign_name --对外名称
    ,'20221230' AS list_eff_start --榜单有效期开始时间
    ,'20230131' AS list_eff_end --榜单有效期结束时间
    ,'B' AS list_level --榜单级别*
    ,'11,12' AS list_region --榜单地区*
    ,10 AS qty_choose --菜品数量*
    ,'14天' AS qty_compute --销量计算周期*
    ,'每天' AS qty_up_time --销量更新周期
    ,'2022122909' AS up_time --更新时间
    ,'这是一个热卖榜单' AS rules_introduce --规则介绍
    ,'展示总销量和单菜品销量' AS sales_show --销量展示
    ,'13' AS dish_type_parent_code --菜品分类*
    ,'' AS not_par_dish --不参与计算的菜品

SELECT * FROM alg_prd_dev.ods_dish_recommend_hot_list_di
WHERE ds = 20221227;


-------常点标签信息 测试数据插入
INSERT INTO TABLE alg_prd_dev.ods_dish_recommend_constant_label_di PARTITION (ds= '${yestdate}')
SELECT
     '002' AS label_code --标签id',
	,'常点标签2' AS activity_name --活动名称',
	,'20230107' AS activity_start_time --活动开始时间',
	,'20230201' AS activity_end_time --活动结束时间',
	,'常点标签112' AS label_name --标签名称',
	,'3' AS billing_rules --账单规则*',
	,'' AS order_rules --排序规则',
	,15 AS dish_num --菜品数量*',
	,'13' AS dish_type_parent_code --菜品分类*'

----------------正式0104-----表结构----------------------------

--菜品类别 
udi.ods_pcm_pro_dish_type_df

SELECT * FROM udi.ods_pro_activity_config_detail_di WHERE ds = 20230104;  --活动配置详情表
SELECT * FROM udi.ods_pro_hot_list_activity_di      WHERE ds = 20230104;  --热门榜单
SELECT * FROM udi.ods_pro_regular_activity_di       WHERE ds = 20230103;  --常点榜单
SELECT * FROM udi.ods_pro_org_b_di                  WHERE ds = 20230103;  --区域门店映射

--获取门店营业id信息
SELECT * 
FROM udi.ods_pro_org_b_di a          
left join cmdm.dim_pub_store_basic_simple b
     ON a.shop_id = b.pos_store_id
    AND b.ds = 20230103
WHERE a.ds = 20230103;

SELECT * FROM cmdm.dim_pub_store_basic_simple WHERE ds = 20230103


-- 如果榜单级别为全国级（rank_level=1），需要查询榜单活动基本信息，和配置的菜品分类信息
-- 1.查询有效的活动信息
select * from udi.ods_pro_hot_list_activity_di 
where dr='N' and enable='Y' 
AND ds = 20230104
;


 
 -- 2.查询活动配置的参与榜单的菜品分类信息，菜品分类基础信息表为pro_dish_type 
 select cc.dish_type_code
 from udi.ods_pro_hot_list_activity_di  aa     --热门榜单
 join udi.ods_pro_activity_config_detail_di bb --活动配置详情表
    on aa.id=bb.activity_id 
   and bb.activity_type='rank'  --全国
   and bb.activity_detail_type='1' --菜品分类
   AND bb.ds = '20230104'
 join  udi.ods_pcm_pro_dish_type_df cc --菜品类别
    on bb.dish_type_relate_id=cc.relate_id
   AND cc.ds = '20230103'
 where aa.dr='N' 
 and aa.enable='Y' 
 and bb.dr='N' 
 and bb.enable='Y' 
 and cc.dr='N' 
 AND aa.rank_level=1 --1为全国级
 --and cc.enable='Y'
 AND aa.ds = '20230104' --当天
 ;


 
 -- 3.查询活动配置的不参与榜单计算的菜品明细信息
  select cc.dish_code 
    from udi.ods_pro_hot_list_activity_di aa  --热门榜单
      join udi.ods_pro_activity_config_detail_di bb --活动详情配置表
        on aa.id=bb.activity_id 
       and bb.activity_type='rank' 
       and bb.activity_detail_type='2'
       AND bb.ds = '20230104'
      join udi.ods_pcm_pro_dish_df cc --菜品表
        on bb.dish_relate_id=cc.relate_id 
       and cc.shop_id is null
       AND cc.ds = '20230103'
       AND cc.dish_type = 1
       AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
 where aa.dr='N' 
   and aa.enable='Y' 
   --and aa.end_time >now() 
   and bb.dr='N' 
   and bb.enable='Y' 
   and cc.dr='N' 
   and cc.enable='Y' 
   AND aa.rank_level=1 --1为全国级
   AND aa.ds = '20230104' --当天
;

 -- 如果榜单级别为区域级（ rank_level =2），
 -- 4.需要查询参与榜单计算的门店菜品,门店id最终取pro_org_b表的shop_id字段
select aa.*,t.store_code
from udi.ods_pro_hot_list_activity_di aa  --热门榜单
left join udi.ods_pro_activity_config_detail_di bb --活动详情配置表
       on aa.id=bb.activity_id 
      and bb.activity_type='rank' 
      and bb.activity_detail_type='1'
      AND bb.ds = '20230104'
left join udi.ods_pro_org_b_di AS cc --区域门店映射表
       on bb.org_h_id=cc.parent_id
      AND cc.ds = '20230103'         
left join cmdm.dim_pub_store_basic_simple t
     ON cc.shop_id = t.pos_store_id
    AND t.ds = 20230103
 where aa.dr='N' 
   and aa.enable='Y' 
   --and aa.end_time >now() 
   and bb.dr='N' 
   and bb.enable='Y' 
   and cc.dr='N' 
   --and cc.enable='Y'
   AND aa.rank_level=2 --2为区域级
   AND aa.ds = '20230104' --当天
   ;

--  如果榜单级别为门店级（rank_level=3），
 -- 5.需要查下当前活动分配了哪些门店,门店id最终取pro_activity_shop_relate 表的shop_id
select aa.*,bb.shop_id 
from udi.ods_pro_hot_list_activity_di aa  --热门榜单
left join udi.ods_pro_activity_shop_relate_di bb --活动与门店关系 暂未接入
       on aa.id =bb.activity_id 
      and bb.activity_type='rank'
      AND bb.ds = '20230104' --当天       
left join cmdm.dim_pub_store_basic_simple t
     ON bb.shop_id = t.pos_store_id
    AND t.ds = 20230103
 where aa.dr='N' 
   and aa.enable='Y' 
   --and aa.end_time >now() 
   and bb.dr='N' 
   and bb.enable='Y' 
   AND aa.ds = '20230104' --当天

--查看被排除菜品
SELECT * FROM udi.ods_pcm_pro_dish_df cc WHERE cc.relate_id = '42FD222044017B44000163E06628F000' AND ds = 20230102


--热门榜单
SELECT * FROM udi.ods_pro_hot_list_activity_di  a WHERE a.ds = '${today}' ;
--活动配置详情表
SELECT * FROM udi.ods_pro_activity_config_detail_di WHERE ds = '${today}' ;
--门店区域关系表
SELECT * FROM udi.ods_pro_org_b_di WHERE ds = '${bizdate}' ;
--活动与门店关系
SELECT * FROM udi.ods_pro_activity_shop_relate_di bb WHERE ds = '${today}' ;


--常点标签
select * from udi.ods_pro_regular_activity_di 
where dr='N' and enable='Y'
AND ds = '${bizdate}' ;

SELECT * FROM udi.ods_pro_org_b_di
WHERE ds = 20230105
;

{"dish_code":"10010337","sales_qty":1.0,"dish_price":17.0}

SELECT label_code,label_name,mbr_id,version,adb_time,ds
,to_json(WM_CONCAT(',',dish_code || sales_qty))
,TO_JSON(COLLECT_LIST(dish_code)) AS dish_code
,'{ "array": [' || WM_CONCAT(',','{"dish_code":"' || dish_code || '","sales_qty":"' || sales_qty || '","dish_price":"' || dish_price || '"}') || ']}'
FROM alg_prd.ads_dish_recommend_constant_label_di
WHERE ds = 20230105
AND mbr_id in ('0100000051174157','0100000051176022')
GROUP BY label_code,label_name,mbr_id,version,adb_time,ds
;


SELECT COUNT(DISTINCT mbr_id)
FROM alg_prd.ads_dish_recommend_constant_label_di
WHERE ds = 20230105

----------常点标签
-- 查询有效的活动信息
select * 
from udi.ods_pro_regular_activity_di  
where dr='N' 
  AND enable='Y' 
  AND ds = 20230104;




 -- 2.查询活动配置的参与榜单的菜品分类信息，菜品分类基础信息表为pro_dish_type
 select * ,cc.dish_type_code --菜品大类
 from udi.ods_pro_regular_activity_di aa --常点标签
 join udi.ods_pro_activity_config_detail_di bb --活动配置详情
        on aa.id=bb.activity_id 
       and bb.activity_type='regular' 
       and bb.activity_detail_type='1'
       AND bb.ds = '${curdate}' 
 join udi.ods_pcm_pro_dish_type_df cc --菜品类别
        on bb.dish_type_relate_id=cc.relate_id
       AND cc.ds = '${bizdate}'
 where aa.dr='N' 
   and aa.enable='Y' 
   --and aa.end_time >now() 
   and bb.dr='N' 
   and bb.enable='Y' 
   and cc.dr='N' 
   --and cc.enable='Y'
   AND aa.ds = '${bizdate}'
;

 
 -- 3.查询活动配置的不参与榜单计算的菜品明细信息
  select * from udi.ods_pro_regular_activity_di aa --常点标签
 join udi.ods_pro_activity_config_detail_di bb --活动配置详情
        on aa.id=bb.activity_id 
       and bb.activity_type='regular' 
       and bb.activity_detail_type='2'
       AND bb.ds = '${curdate}' 
 join  udi.ods_pcm_pro_dish_df cc --菜品表
        on bb.dish_relate_id=cc.relate_id 
       and cc.shop_id is null
       AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
       AND cc.ds = '${bizdate}'
 where aa.dr='N' 
   and aa.enable='Y' 
   --and aa.end_time >now() 
   and bb.dr='N' 
   and bb.enable='Y' 
   and cc.dr='N' 
   --and cc.enable='Y' 
   AND aa.ds = '${bizdate}'
;

  AND NOT EXISTS(select 1
                    from udi.ods_pro_activity_config_detail_di bb --活动详情配置表
                    join udi.ods_pcm_pro_dish_df cc --菜品表
                        on bb.dish_relate_id=cc.relate_id 
                    and cc.shop_id is null
                    AND cc.ds = '${yestdate}' 
                    AND cc.dish_type = 1
                    AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
                where bb.dr='N' 
                and bb.enable='Y' 
                and cc.dr='N' 
                --and cc.enable='Y' 
                AND aa.id=bb.activity_id --与主表关联
                and bb.activity_type='regular' 
                and bb.activity_detail_type='2'
                AND bb.ds = '${curdate}' 
                AND itm.dish_code = cc.dish_code --关联出菜品编码
                )  --剔除部分菜品



----------------------------验证热门榜单-------
select *
from alg_prd.ads_dish_recommend_hot_list_di  a     --热门榜单
where ds = 20230106
;