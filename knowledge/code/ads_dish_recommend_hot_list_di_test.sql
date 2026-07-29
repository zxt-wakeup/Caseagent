--@exclude_input=edw_prd.dws_trd_dish_sale_shop_di
--@exclude_input=cmdm.dim_pub_store_basic_simple
--@exclude_input=udi.ods_pcm_pro_dish_df
--@exclude_input=udi.ods_pcm_pro_dish_type_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-07-20 10:43:28
--创建者:孙文润 
--所属主题：算法域
--功能说明：菜品推荐项目_热门榜单
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS
(
--全国
SELECT a.id             AS list_code --榜单id
      ,a.activity_name  AS list_name --榜单名称
      ,''               AS store_code --门店编码
      ,a.rank_level     AS list_level --榜单级别
      ,itm.dish_code                  --菜品编码（不带规格）
      ,CAST(SUM(trd.pay_money)/SUM(trd.pay_quantity) AS DOUBLE ) AS sales_price --菜品价值
      ,CAST(SUM(trd.pay_quantity) AS BIGINT ) AS sales_qty --菜品销量
      ,a.version                      --版本号
      ,itm.ds           AS adb_time --业务时间
FROM udi.ods_pro_hot_list_activity_di_test  a     --热门榜单
LEFT JOIN edw_prd.dws_trd_dish_sale_shop_di AS trd
       ON trd.ds <= '${yestdate}' 
      AND trd.ds > DECODE(CAST (a.rank_compute_cycle AS STRING )
                            ,'1',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -1, 'dd'),1,10),'-','')
                            ,'7',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -7, 'dd'),1,10),'-','')
                            ,'14',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -14, 'dd'),1,10),'-','')
                            ,'30',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -30, 'dd'),1,10),'-','')
                        )  --选取销量计算周期
      AND trd.pay_quantity > 0
JOIN cmdm.dim_itm_dish AS itm
  ON itm.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -2, 'dd'),1,10),'-','')
 AND itm.dish_type IN ('1','2')
 AND itm.is_sale = 'Y'
 AND itm.is_delete = 'N'
 AND itm.mdm_dish_id = trd.dish_connect_stan_id
JOIN cmdm.dim_pub_store_basic AS bs --限制区域 大陆
  ON itm.store_code = bs.store_code
 AND itm.ds = bs.ds
 AND bs.store_type='大陆'
WHERE a.ds = '${curdate}' 
  --AND itm.dish_type_parent_code = a.dish_type_parent_code --一类菜品分类是唯一的情况，如果不是需要修改关联aa.dr='N' 
  AND EXISTS(select 1
            from udi.ods_pro_activity_config_detail_di_test bb --活动配置详情表
            join  udi.ods_pcm_pro_dish_type_df cc 
                on bb.dish_type_relate_id=cc.relate_id
            AND cc.ds = '${yestdate}' 
            where bb.dr='N' 
            and bb.enable='Y' 
            and cc.dr='N' 
            AND a.id=bb.activity_id --与主表关联
            and bb.activity_type='rank'  --全国
            and bb.activity_detail_type='1' --菜品分类
            AND bb.ds = '${curdate}' 
            AND itm.dish_type_parent_code = cc.dish_type_code --关联出菜品大类编码
            ) --取出菜品大类
  AND NOT EXISTS(select 1
                    from udi.ods_pro_activity_config_detail_di_test bb --活动详情配置表
                    join udi.ods_pcm_pro_dish_df cc --菜品表
                        on bb.dish_relate_id=cc.relate_id 
                    --and cc.shop_id is null
                    AND cc.ds = '${yestdate}' 
                    AND cc.dish_type = 1
                    AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
                where bb.dr='N' 
                and bb.enable='Y' 
                and cc.dr='N' 
                --and cc.enable='Y' 
                AND a.id=bb.activity_id --与主表关联
                and bb.activity_type='rank' 
                and bb.activity_detail_type='2'
                AND bb.ds = '${curdate}' 
                AND itm.dish_code = cc.dish_code --关联出菜品编码
                )  --剔除部分菜品
 and a.enable='Y' 
 --and bb.dr='N' 
 --and bb.enable='Y' 
 --and cc.dr='N' 
 AND a.rank_level=1 --1为全国级 --分三层 第三层 限制全国级别
GROUP BY a.id,a.activity_name,a.shop_id,a.rank_level,itm.dish_code ,a.version,itm.ds
UNION ALL
--区域
SELECT a.id             AS list_code --榜单id
      ,a.activity_name  AS list_name --榜单名称
      ,''               AS store_code --门店编码
      ,a.rank_level     AS list_level --榜单级别
      ,itm.dish_code                  --菜品编码（不带规格）
      ,CAST(SUM(trd.pay_money)/SUM(trd.pay_quantity) AS DOUBLE ) AS sales_price --菜品价值
      ,CAST(SUM(trd.pay_quantity) AS BIGINT ) AS sales_qty --菜品销量
      ,a.version                      --版本号
      ,itm.ds           AS adb_time --业务时间
FROM udi.ods_pro_hot_list_activity_di_test  a     --热门榜单
LEFT JOIN edw_prd.dws_trd_dish_sale_shop_di AS trd
       ON trd.ds <= '${yestdate}' 
      AND trd.ds > DECODE(CAST (a.rank_compute_cycle AS STRING )
                            ,'1',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -1, 'dd'),1,10),'-','')
                            ,'7',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -7, 'dd'),1,10),'-','')
                            ,'14',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -14, 'dd'),1,10),'-','')
                            ,'30',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -30, 'dd'),1,10),'-','')
                        )  --选取销量计算周期
      AND trd.pay_quantity > 0
JOIN cmdm.dim_itm_dish AS itm
  ON itm.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -2, 'dd'),1,10),'-','')
 AND itm.dish_type IN ('1','2')
 AND itm.is_sale = 'Y'
 AND itm.is_delete = 'N'
 AND itm.mdm_dish_id = trd.dish_connect_stan_id
JOIN cmdm.dim_pub_store_basic AS bs --限制区域 大陆
  ON itm.store_code = bs.store_code
 AND itm.ds = bs.ds
 AND bs.store_type='大陆'
WHERE a.ds = '${curdate}' 
  --AND itm.dish_type_parent_code = a.dish_type_parent_code --一类菜品分类是唯一的情况，如果不是需要修改关联aa.dr='N' 
  AND EXISTS(select 1
            from udi.ods_pro_activity_config_detail_di_test bb --活动详情配置表
            join udi.ods_pro_org_b_di_test AS cc --区域门店映射表
                on bb.org_h_id=cc.parent_id
                AND cc.ds = '${curdate}'      
            join cmdm.dim_pub_store_basic_simple t
                ON cc.shop_id = t.pos_store_id
                AND t.ds = '${yestdate}'
            where bb.dr='N' 
            and bb.enable='Y' 
            and cc.dr='N' 
            --and cc.enable='Y'
            AND a.id=bb.activity_id --与主表关联
            and bb.activity_type='rank' 
            and bb.activity_detail_type='3'
            AND bb.ds = '${curdate}' 
            AND bs.store_code = t.store_code --限制区域内门店编码
            )
  AND EXISTS(select 1
            from udi.ods_pro_activity_config_detail_di_test bb --活动配置详情表
            join  udi.ods_pcm_pro_dish_type_df cc 
                on bb.dish_type_relate_id=cc.relate_id
            AND cc.ds = '${yestdate}' 
            where bb.dr='N' 
            and bb.enable='Y' 
            and cc.dr='N' 
            AND a.id=bb.activity_id --与主表关联
            and bb.activity_type='rank'  --全国
            and bb.activity_detail_type='1' --菜品分类
            AND bb.ds = '${curdate}' 
            AND itm.dish_type_parent_code = cc.dish_type_code --关联出菜品大类编码
            ) --取出菜品大类
  AND NOT EXISTS(select 1
                    from udi.ods_pro_activity_config_detail_di_test bb --活动详情配置表
                    join udi.ods_pcm_pro_dish_df cc --菜品表
                        on bb.dish_relate_id=cc.relate_id 
                    --and cc.shop_id is null
                    AND cc.ds = '${yestdate}' 
                    AND cc.dish_type = 1
                    AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
                where bb.dr='N' 
                and bb.enable='Y' 
                and cc.dr='N' 
                --and cc.enable='Y' 
                AND a.id=bb.activity_id --与主表关联
                and bb.activity_type='rank' 
                and bb.activity_detail_type='2'
                AND bb.ds = '${curdate}' 
                AND itm.dish_code = cc.dish_code --关联出菜品编码
                )  --剔除部分菜品
 and a.enable='Y' 
 --and bb.dr='N' 
 --and bb.enable='Y' 
 --and cc.dr='N' 
 AND a.rank_level=2 --2为区域级 --分三层 第二层 限制区域级别
GROUP BY a.id,a.activity_name,a.shop_id,a.rank_level,itm.dish_code ,a.version,itm.ds
UNION ALL

--门店
SELECT a.id             AS list_code --榜单id
      ,a.activity_name  AS list_name --榜单名称
      ,bs.pos_store_id  AS store_code --门店编码
      ,a.rank_level     AS list_level --榜单级别
      ,itm.dish_code                  --菜品编码（不带规格）
      ,CAST(SUM(trd.pay_money)/SUM(trd.pay_quantity) AS DOUBLE ) AS sales_price --菜品价值
      ,CAST(SUM(trd.pay_quantity) AS BIGINT ) AS sales_qty --菜品销量
      ,a.version                      --版本号
      ,itm.ds           AS adb_time --业务时间
FROM udi.ods_pro_hot_list_activity_di_test  a     --热门榜单
LEFT JOIN edw_prd.dws_trd_dish_sale_shop_di AS trd
       ON trd.ds <= '${yestdate}' 
      AND trd.ds > DECODE(CAST (a.rank_compute_cycle AS STRING )
                            ,'1',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -1, 'dd'),1,10),'-','')
                            ,'7',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -7, 'dd'),1,10),'-','')
                            ,'14',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -14, 'dd'),1,10),'-','')
                            ,'30',replace(substr(dateadd(to_date('${yestdate}', 'yyyymmdd'), -30, 'dd'),1,10),'-','')
                        )  --选取销量计算周期
      AND trd.pay_quantity > 0
JOIN cmdm.dim_itm_dish AS itm
  ON itm.ds = replace(substr(dateadd(to_date(a.ds, 'yyyymmdd'), -2, 'dd'),1,10),'-','')
 AND itm.dish_type IN ('1','2')
 AND itm.is_sale = 'Y'
 AND itm.is_delete = 'N'
 AND itm.mdm_dish_id = trd.dish_connect_stan_id
JOIN cmdm.dim_pub_store_basic AS bs --限制区域 大陆
  ON itm.store_code = bs.store_code
 AND itm.ds = bs.ds
 AND bs.store_type='大陆'
WHERE a.ds = '${curdate}' 
  --AND itm.dish_type_parent_code = a.dish_type_parent_code --一类菜品分类是唯一的情况，如果不是需要修改关联aa.dr='N' 
  AND EXISTS(SELECT 1 
             FROM udi.ods_pro_activity_shop_relate_di_test bb --活动与门店关系
            where a.id =bb.activity_id 
            and bb.activity_type='rank'
            AND bb.ds = '${curdate}'  --当天       
            and bb.dr='N' 
            and bb.enable='Y' 
            AND bb.shop_id = bs.pos_store_id
            ) --取出配置门店表
  AND EXISTS(select 1
            from udi.ods_pro_activity_config_detail_di_test bb --活动配置详情表
            join  udi.ods_pcm_pro_dish_type_df cc 
                on bb.dish_type_relate_id=cc.relate_id
            AND cc.ds = '${yestdate}' 
            where bb.dr='N' 
            and bb.enable='Y' 
            and cc.dr='N' 
            AND a.id=bb.activity_id --与主表关联
            and bb.activity_type='rank'  --全国
            and bb.activity_detail_type='1' --菜品分类
            AND bb.ds = '${curdate}' 
            AND itm.dish_type_parent_code = cc.dish_type_code --关联出菜品大类编码
            ) --取出菜品大类
  AND NOT EXISTS(select 1
                    from udi.ods_pro_activity_config_detail_di_test bb --活动详情配置表
                    join udi.ods_pcm_pro_dish_df cc --菜品表
                        on bb.dish_relate_id=cc.relate_id 
                    --and cc.shop_id is null
                    AND cc.ds = '${yestdate}' 
                    AND cc.dish_type = 1
                    AND (cc.shop_id IS NOT NULL OR LENGTH(TRIM(cc.shop_id)) != 0)
                where bb.dr='N' 
                and bb.enable='Y' 
                and cc.dr='N' 
                --and cc.enable='Y' 
                AND a.id=bb.activity_id --与主表关联
                and bb.activity_type='rank' 
                and bb.activity_detail_type='2'
                AND bb.ds = '${curdate}' 
                AND itm.dish_code = cc.dish_code --关联出菜品编码
                )  --剔除部分菜品
 and a.enable='Y' 
 --and bb.dr='N' 
 --and bb.enable='Y' 
 --and cc.dr='N' 
 AND a.rank_level=3 --3为门店级 --分三层 第一层 限制门店级别
GROUP BY a.id,a.activity_name,bs.pos_store_id,a.rank_level,itm.dish_code ,a.version,itm.ds,bs.store_code
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_hot_list_di_test PARTITION (ds= '${curdate}')
--全国
SELECT list_code --榜单id
      ,list_name --榜单名称
      ,store_code --门店编码
      ,list_level --榜单级别
      ,dish_code  --菜品编码（不带规格）
      ,sales_price --菜品价值
      ,sales_qty --菜品销量
      ,version                      --版本号
      ,adb_time --业务时间
      ,row_number() OVER (PARTITION BY list_code,store_code,list_level,version,adb_time ORDER BY sales_qty DESC,sales_price DESC,dish_code DESC) AS rn
      ,GETDATE()        AS etl_time
FROM tb
--LIMIT 1000
;
