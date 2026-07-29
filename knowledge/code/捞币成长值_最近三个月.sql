--odps sql 
--********************************************************************--
--创建时间:2023-06-02 09:44:20
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

--①汇总表：金黑海 6月各区间成长值的人数、已获得6月专属成长值1000的人数、6月已消费过的人数
--②明细表：需要会员账号、ID、现有成长值、是否获得6月专属成长值、最近1次消费时间和消费实付金额、近3个月消费次数
--注：所有数据只取会员状态有效且未处于冻结状态的数据
--edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
--edw_prd.dwd_mbr_growth_detail_di --会员成长值明细表
--dws_mbr_consume_info_mf--会员消费轻度汇总表
--一键启动 只需要更新时间即可bizdate即可

--DROP TABLE uat.growth_detail_0612;
--CREATE TABLE uat.growth_detail_0612 LIFECYCLE 3 AS
--CREATE TABLE uat.growth_collect_0615 LIFECYCLE 1 AS

WITH fr AS 
(
SELECT  mbr_id
        ,mbr_level
        ,mbr_moblie
        ,createTime
        ,expireTime
FROM    (
            SELECT  --CONCAT('#',cast(key AS string)) AS mbr_id
                    key AS mbr_id
                    ,SPLIT(feature,'\\|')[1] AS mbr_moblie
                    ,SPLIT(feature,'\\|')[0] AS mbr_level
                    ,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
                    ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
                    ,ROW_NUMBER() OVER (PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn
            FROM    alg_prd.dws_anticheat_rule_hi --策略表找处于冻结状态的会员（下边要排除未处于冻结状态的会员）
            WHERE   type = 'mbr'
            AND     ds >= '20230508'
            AND     SUBSTRING(rule_code,1,2) IN ('fr','bn')
            AND     execute_code = '1'
        ) 
WHERE   rn = 1
AND     createtime <= '2023-06-01 00:00:00'
AND     expireTime > GETDATE()
)
,detail AS 
(
    SELECT  mbr_mobile
            ,a.mbr_id
            ,mbr_status_name
            ,cur_growth
            ,mbr_level_name
            ,growth_num
            ,change_reason
            ,last_actual_bill_money
            ,most_recent_bill_time
            ,sum_actual_bill_money_3m
            ,sum_actual_mbr_3m
    FROM    (
                --1.六月会员成长值
                SELECT  mbr_id --,score_date
                        ,cur_growth
                FROM    edw_prd.dws_mbr_score_growth_df a 
                WHERE   NOT EXISTS (SELECT 1 FROM fr WHERE a.mbr_id = fr.mbr_id )
                AND 
                ds = '${bizdate}' --AND     SUBSTR(score_date,5,2) = '06'
            ) a
    JOIN    (
                --2.找金黑海账号
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,mbr_status_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '20230629'
                AND     mbr_level_code IN ("2","3","4")
                AND     mbr_status_code = '0'
            ) b
    ON      a.mbr_id = b.mbr_id
    LEFT JOIN   (
                    --3.是否获得6月成长值
                    SELECT  mbr_id --,store_code
                            ,growth_num
                            ,change_reason
                    FROM    edw_prd.dwd_mbr_growth_detail_di
                    WHERE   ds <= '${bizdate}'--20230612改时间
                    AND     ds >= '20230601'
                    AND     is_invalid = '1'
                    AND     change_reason = '6月就餐奖励成长值'
                ) c
    ON      a.mbr_id = c.mbr_id
    LEFT JOIN   (
                    SELECT  mbr_id AS mbr_id --会员id
                            ,SUM(actual_bill_money) AS sum_actual_bill_money_3m --三个月消费金额 
                            ,COUNT(mbr_id) AS sum_actual_mbr_3m --三个月总消费频次
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   ds >= CONCAT(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),-2,'mm'),'yyyymm'),'01')
                    AND     ds <= ${bizdate}
                    AND     mbr_id IS NOT NULL
                    AND     pay_status = '2'
                    AND     (
                                is_empl_dining = 0
                                OR      discount_rate > 80
                    )
                    AND     store_type = '大陆'
                    GROUP BY mbr_id
                ) d
    ON      a.mbr_id = d.mbr_id
    LEFT JOIN   (
                    SELECT  mbr_id AS mbr_id --会员id
                            ,last_actual_bill_money --最近一次消费实付金额
                            ,bill_time AS most_recent_bill_time --最近1次消费时间
                    FROM    (
                                SELECT  mbr_id --会员id
                                        ,store_name --门店store_name
                                        ,bill_time --账单时间    
                                        ,actual_bill_money AS last_actual_bill_money
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC ) AS max_bill_time_num --最近一次实际
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds <= ${bizdate}
                                AND     mbr_id IS NOT NULL
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                                AND     (
                                            is_empl_dining = 0
                                            OR      discount_rate > 80
                                )
                            ) 
                    WHERE   max_bill_time_num = 1
                ) f
    ON      a.mbr_id = f.mbr_id
)

--V2.0汇总
SELECT  mbr_level_name
        ,COUNT(DISTINCT mbr_id) AS number
        ,SUM(IF(change_reason IS NULL,0,1)) AS is_get
        ,SUM(IF(most_recent_bill_time <= '2023-06-01 00:00:00',0,1)) AS pos_cnt
        --,INT (cur_growth/500) AS x  
        ,CONCAT(INT(cur_growth/500)*500 ,'-',(INT (cur_growth/500)+1)*500) AS  growth_range
FROM    detail
GROUP BY mbr_level_name,CONCAT(INT(cur_growth/500)*500 ,'-',(INT (cur_growth/500)+1)*500) ,INT (cur_growth/500)
ORDER BY mbr_level_name,INT (cur_growth/500)



--1.0明细
--SELECT 
--mbr_mobile
--,CONCAT('#',cast(mbr_id AS string)) AS mbr_id
--,mbr_status_name
--,cur_growth
--,mbr_level_name
--,growth_num
--,change_reason
--,last_actual_bill_money
--,most_recent_bill_time
--,sum_actual_bill_money_3m
--,sum_actual_mbr_3m
--FROM detail;














