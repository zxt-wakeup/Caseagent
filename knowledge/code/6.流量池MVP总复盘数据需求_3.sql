-- 分层策略对人群影响-会员跃迁
SELECT  store_category
        ,CASE   WHEN (
                            mbr_1.mbr_level_name = '金海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 12000 --AND cur_growth - overdue_growth_next1m < 12000
                ) THEN '待跃迁金海会员'
                WHEN (
                            mbr_1.mbr_level_name = '金海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 12000
                                AND mbr_2.mbr_level_name = '黑海'
                ) THEN '成功升级黑海会员'
                WHEN (
                            mbr_1.mbr_level_name = '银海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 6000 --AND cur_growth - overdue_growth_next1m < 6000
                ) THEN '待升级银海会员'
                WHEN (
                            mbr_1.mbr_level_name = '银海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 6000
                                AND mbr_2.mbr_level_name = '金海'
                ) THEN '成功升级金海会员'
                WHEN (
                            mbr_1.mbr_level_name = '红海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 2000 --AND cur_growth - overdue_growth_next1m < 2000
                ) THEN '待升级红海会员'
                WHEN (
                            mbr_1.mbr_level_name = '红海'
                                AND cur_growth - overdue_growth_next1m + 400 >= 2000
                                AND mbr_2.mbr_level_name = '银海'
                ) THEN '成功升级银海会员'
        END mbr_level_desc
        ,COUNT(DISTINCT mbr_1.mbr_id) mbr_level_num
FROM    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230802'
            AND     mbr_status_code = '0'
        ) mbr_1
INNER JOIN  (
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,mbr_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '20230810'
                AND     mbr_status_code = '0'
            ) mbr_2
ON      mbr_1.mbr_id = mbr_2.mbr_id
INNER JOIN  (
                SELECT  DISTINCT store_category
                        ,mbr_id
                FROM    (
                            SELECT  mbr_id
                                    ,belong_store_name
                                    ,CASE   WHEN belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店') THEN '30_store'
                                            WHEN belong_store_name IN ('北京十一店','北京六十六店','北京三十九店','北京四十店','北京八十五店','北京十六店','北京四十一店','北京三店','北京六十九店','北京五十一店','西安二十七店','西安新一店','西安二十四店','西安五十五店','西安八店','西安二十八店','西安四十八店','西安三十六店','西安四十店','西安二十三店','西安五十一店','西安三十七店','西安三十二店','西安五十二店','西安六十四店') THEN '25store'
                                    END store_category
                            FROM    edw_prd.dws_mbr_belong_df
                            WHERE   ds = '${bizdate}'
                            UNION ALL
                            SELECT  mbr_id
                                    ,belong_store_name
                                    ,'ALL' store_category
                            FROM    edw_prd.dws_mbr_belong_df
                            WHERE   ds = '${bizdate}'
                        ) t491845
                WHERE   store_category IS NOT NULL
            ) belong
ON      mbr_1.mbr_id = belong.mbr_id
LEFT OUTER JOIN (
                    SELECT  mbr_id
                            ,cur_growth -- 当前成长值
                            ,overdue_growth_next1m -- 即将过期成长值
                    FROM    edw_prd.dws_mbr_score_growth_df
                    WHERE   ds = '20230802'
                ) score
ON      mbr_1.mbr_id = score.mbr_id
GROUP BY store_category
         ,CASE   WHEN (
                             mbr_1.mbr_level_name = '金海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 12000 --AND cur_growth - overdue_growth_next1m < 12000
                 ) THEN '待跃迁金海会员'
                 WHEN (
                             mbr_1.mbr_level_name = '金海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 12000
                                 AND mbr_2.mbr_level_name = '黑海'
                 ) THEN '成功升级黑海会员'
                 WHEN (
                             mbr_1.mbr_level_name = '银海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 6000 --AND cur_growth - overdue_growth_next1m < 6000
                 ) THEN '待升级银海会员'
                 WHEN (
                             mbr_1.mbr_level_name = '银海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 6000
                                 AND mbr_2.mbr_level_name = '金海'
                 ) THEN '成功升级金海会员'
                 WHEN (
                             mbr_1.mbr_level_name = '红海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 2000 --AND cur_growth - overdue_growth_next1m < 2000
                 ) THEN '待升级红海会员'
                 WHEN (
                             mbr_1.mbr_level_name = '红海'
                                 AND cur_growth - overdue_growth_next1m + 400 >= 2000
                                 AND mbr_2.mbr_level_name = '银海'
                 ) THEN '成功升级银海会员'
         END
;
