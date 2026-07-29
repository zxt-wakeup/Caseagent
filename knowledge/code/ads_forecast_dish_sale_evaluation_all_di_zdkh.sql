--odps sql 
--********************************************************************--
--创建时间:2023-06-16 17:59:59
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（开货线上/测试门店）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;



INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_evaluation_all_di_zdkh PARTITION(ds,model,calc_date_t)
SELECT a.data_id
      ,a.store_code
      ,a.adb_time
      ,a.data_time
      ,a.dish_unicode
      ,a.dish_code
      ,a.dish_name
      ,a.dish_type_children_code
      ,a.dish_type_children_name
      ,a.forecast_qty
      ,a.real_qty
      ,a.version
      ,a.source
      ,a.model_name
      ,a.etl_time
      ,a.calc_log
      ,a.calc_date
      ,a.ds
      ,a.model
      ,a.calc_date_t
FROM    alg_prd.ads_forecast_dish_sale_evaluation_all_di AS a
LEFT JOIN cmdm.dim_pub_store_basic_lite AS b  
       ON a.store_code = b.store_code
      AND b.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
WHERE   a.ds >= '${bizdate_1}'
--开货门店限制
  AND   (  
        --酒水开货门店
            (
                a.dish_type_children_name IN ('酒水','饮料')
            AND b.store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店'
                                ,'西安三十八店','西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店'
                                ,'西安十店','西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店'
                                ,'西安二十三店','西安二十七店','西安三十四店','西安三十六店','西安三十七店','西安四十六店'
                                ,'西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店','宝鸡一店',
                                -----0717新增10家门店
                                '北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店',
                                '北京五十一店','北京五十五店','北京九十三店'                                                
                                                )
            )
        --底料
        OR     
            (
                a.dish_type_children_name IN ('锅底类')
            AND b.store_name IN ('西安十一店','西安四十七店','西安三十八店',                                
                                -----0717新增10家门店
                                '北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店',
                                '北京五十一店','北京五十五店','北京九十三店'
            )
            )
        --小份菜 上海门店
        OR 
            (
                b.store_name IN ('上海四十九店','上海三十四店')
            )

        )
  
;
