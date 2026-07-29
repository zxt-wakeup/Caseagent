-- SELECT  COUNT(*)
-- FROM    (
SELECT  CONCAT('A_',mbr.mbr_id) 会员ID
        ,mbr_name 会员称呼
        ,mbr.mbr_mobile 会员手机号
        ,mbr_summary.last_store 最近消费门店
        ,belong.belong_store_name 归属门店s
        ,store.manager_region_name 大区
        ,mbr_summary.dinner_num_td 历史消费次数
        ,mbr.mbr_sex_name 性别
        ,MAX(IF(mbr_level.ds = '20230401',mbr_level_name,0)) AS 4月1日等级
        ,MAX(IF(mbr_score.ds = '20230401',cur_growth,0)) AS 4月1日成长值
        ,MAX(IF(mbr_level.ds = '20230501',mbr_level_name,0)) AS 5月1日等级
        ,MAX(IF(mbr_score.ds = '20230501',cur_growth,0)) AS 5月1日成长值
        ,MAX(IF(mbr_level.ds = '20230601',mbr_level_name,0)) AS 6月1日等级
        ,MAX(IF(mbr_score.ds = '20230601',cur_growth,0)) AS 6月1日成长值
        ,MAX(IF(mbr_level.ds = '20230701',mbr_level_name,0)) AS 7月1日等级
        ,MAX(IF(mbr_score.ds = '20230701',cur_growth,0)) AS 7月1日成长值
FROM    (
            SELECT  DISTINCT mbr_id
                    ,mbr_name
                    ,mbr_mobile
                    ,mbr_level_code
                    ,mbr_sex_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230401'
        ) mbr
LEFT JOIN (
              SELECT  DISTINCT mbr_id
                      ,t2.store_name last_store
                      ,dinner_num_td
              FROM    edw_prd.dws_mbr_bill_df t1 INNER
              JOIN    (
                          SELECT  DISTINCT store_name
                                  ,store_code
                          FROM    cmdm.dim_pub_store_basic
                          WHERE   ds = '20230705'
                      ) t2
              ON      t1.last_store = t2.store_code
              WHERE   ds = '20230705'
          ) mbr_summary
ON      mbr.mbr_id = mbr_summary.mbr_id LEFT
JOIN    (
            SELECT  DISTINCT mbr_id
                    ,belong_store_name
                    ,belong_store_code
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '20230705'
        ) belong
ON      mbr.mbr_id = belong.mbr_id
LEFT JOIN (
              SELECT  DISTINCT manager_region_name
                      ,store_code
              FROM    cmdm.dim_pub_store_basic
              WHERE   ds = '20230705'
          ) store
ON      belong.belong_store_code = store.store_code LEFT
JOIN    (
            SELECT  DISTINCT ds
                    ,mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds IN ('20230401','20230501','20230601','20230701')
        ) mbr_level
ON      mbr.mbr_id = mbr_level.mbr_id
LEFT JOIN (
              SELECT  DISTINCT ds
                      ,mbr_id
                      ,cur_growth
              FROM    edw_prd.dws_mbr_score_growth_df
              WHERE   ds IN ('20230401','20230501','20230601','20230701')
          ) mbr_score
ON      mbr.mbr_id = mbr_score.mbr_id
WHERE   mbr.mbr_level_code = 4
GROUP BY mbr.mbr_id
         ,mbr.mbr_name
         ,mbr.mbr_mobile
         ,mbr_summary.last_store
         ,belong.belong_store_name
         ,store.manager_region_name
         ,mbr_summary.dinner_num_td
         ,mbr.mbr_sex_name
--         ) t
-- ;


