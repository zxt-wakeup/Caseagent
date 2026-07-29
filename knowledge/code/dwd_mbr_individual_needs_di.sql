--odps sql 
--********************************************************************--
--创建时间:2023-06-16 10:31:48
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

--udi.ods_mbr_basic_df 明细汇总 --edw_prd.dws_mbr_belong_df --门店归属
--V2.0升级为全量，但表名没有改为df

WITH belong AS 
(
    SELECT  ds--TO_CHAR(CAST(last_bill_time AS DATETIME),'yyyymmdd') AS bill_time
            ,belong_store_name
            ,mbr_id
            ,bill_cou
            ,belong_city_name
            ,belong_province_name
            ,last_bill_time
            ,belong_store_code
            ,manager_region_name
    FROM    edw_prd.dws_mbr_belong_df a
    LEFT JOIN   (
                    SELECT  manager_region_name
                            ,store_code
                    FROM    cmdm.dim_pub_store_basic
                    WHERE   ds = '${bizdate}'
                ) b
    ON      a.belong_store_code = b.store_code
    WHERE   ds = '${bizdate}'
    --AND     TO_CHAR(CAST(last_bill_time AS DATETIME),'yyyymmdd') = '${bizdate}'
)
,mbr AS 
(
    SELECT  a.mbr_id
            ,a.mbr_level_name
            ,a.mbr_mobile
            ,a.birthday_solar
            ,NVL(a.personal_needs,'') AS personal_needs
            ,b.master_waiter
            ,b.slave_waiter
    FROM    (
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,birthday_solar
                        ,personal_needs
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
                AND     mbr_status_code = '0'
            ) a
    LEFT JOIN   (
                    SELECT  id
                            ,master_waiter
                            ,slave_waiter
                    FROM    udi.ods_mbr_basic_df
                    WHERE   ds = '${bizdate}'
                    AND     STATUS = '0'
                ) b
    ON      a.mbr_id = b.id
)
,yesterday AS 
(
    SELECT  a.mbr_id
            ,a.mbr_level_name
            ,a.mbr_mobile
            ,a.birthday_solar
            ,NVL(a.personal_needs,'') AS personal_needs
            ,b.master_waiter
            ,b.slave_waiter
    FROM    (
                SELECT  mbr_id
                        ,mbr_level_name
                        ,mbr_mobile
                        ,birthday_solar
                        ,personal_needs
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${yesterday}'
                AND     mbr_status_code = '0'
            ) a
    LEFT JOIN   (
                    SELECT  id
                            ,master_waiter
                            ,slave_waiter
                    FROM    udi.ods_mbr_basic_df
                    WHERE   ds = '${yesterday}'
                    AND     STATUS = '0'
                ) b
    ON      a.mbr_id = b.id
)

INSERT OVERWRITE TABLE alg_prd.dwd_mbr_individual_needs_di PARTITION (ds='${bizdate}')
SELECT  ds
        ,belong_store_name
        ,manager_region_name
        ,COUNT(DISTINCT mbr_id) AS mbr_cnt
        ,SUM(IF(if_change_needs = '无个性需求' ,1,0)) AS no_personal_needs_cnt
        ,SUM(IF(if_change_needs = '未变更' ,1,0)) AS not_change_cnt 
        ,SUM(IF(if_change_needs = '变更' ,1,0)) AS is_change_cnt
        ,SUM(IF(master_waiter IS NULL ,1,0)) AS not_master_waiter
        ,SUM(IF(master_waiter IS NOT NULL ,1,0)) AS is_master_waiter
        ,SUM(IF(slave_waiter IS NULL ,1,0)) AS not_slave_waiter
        ,SUM(IF(slave_waiter IS NOT NULL ,1,0)) AS is_slave_waiter
FROM    (
            --1.0归属门店
            SELECT  belong.ds
                    ,belong.belong_store_name
                    ,belong.manager_region_name
                    ,belong.mbr_id --,a.mbr_id
                    ,a.personal_needs
                    ,a.yesterday_mbr_id
                    ,a.yesterday_personal_needs
                    ,a.if_change_needs
                    ,a.master_waiter
                    ,a.slave_waiter
            FROM    belong
            JOIN   (
                            --2.0会员状态
                            SELECT  mbr.mbr_id
                                    ,mbr.personal_needs
                                    ,yesterday.mbr_id AS yesterday_mbr_id
                                    ,yesterday.personal_needs AS yesterday_personal_needs
                                    ,mbr.master_waiter
                                    ,mbr.slave_waiter                        
                                    ,CASE 
                                          WHEN ((TRIM(yesterday.personal_needs) = '' AND TRIM(mbr.personal_needs) = '') OR (yesterday.personal_needs IS NULL AND TRIM(mbr.personal_needs) = '' )) THEN '无个性需求'
                                          WHEN ((TRIM(yesterday.personal_needs) != '' AND TRIM(mbr.personal_needs) !='' AND yesterday.personal_needs = mbr.personal_needs) OR (yesterday.personal_needs IS NULL AND TRIM(mbr.personal_needs) != '')) THEN '未变更'
                                          ELSE '变更' 
                                          END AS  if_change_needs
                            FROM    mbr
                            LEFT JOIN yesterday
                            ON      mbr.mbr_id = yesterday.mbr_id
                        ) a
            ON      belong.mbr_id = a.mbr_id
        )  --dwd明细层
GROUP BY ds
         ,belong_store_name
         ,manager_region_name





--CREATE TABLE if NOT EXISTS alg_prd_dev.dwd_mbr_individual_needs_di (
--    bill_time string COMMENT '日期',
--    belong_store_name string COMMENT '归属门店',
--    manager_region_name string COMMENT '大区经理',
--    mbr_cnt string COMMENT '归属门店会员数',
--    no_personal_needs_cnt string COMMENT '无个性需求会员数',
--    not_change_cnt string COMMENT '无变更会员数',
--    is_change_cnt string COMMENT '有变更会员数',
--    not_master_waiter string COMMENT '未绑定主客户经理会员数',
--    is_master_waiter string COMMENT '绑定主客户经理会员数' ,
--    not_slave_waiter string COMMENT '未绑定次客户经理会员数',
--    is_slave_waiter string COMMENT '绑定次客户经理会员数'
--)COMMENT'会员个性需求变更与是否绑定主次客户经理'
--PARTITIONED BY (ds string);