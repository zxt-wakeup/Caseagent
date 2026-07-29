--@exclude_input=udi.src_crm_black_record_df
--odps sql 
--********************************************************************--
--创建时间:2023-08-22 14:10:35
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_anticheat_crm_black_record_df PARTITION (ds = ${bizdate})
SELECT  UUID() AS data_id
        ,id
        ,type
        ,code
        ,mobile
        ,member_id
        ,next_register_time
        ,gmt_create
        ,extra_info
        ,expire_time
        ,prompt
        ,priority
        ,GETDATE() AS etl_time
        ,'${bizdate}' AS adb_time
        ,reason
FROM    (
            SELECT  a.id
                    ,a.type
                    ,a.code
                    ,a.mobile
                    ,a.member_id
                    ,a.next_register_time
                    ,a.gmt_create
                    ,a.extra_info
                    ,a.expire_time
                    ,a.prompt
                    ,a.priority
                    ,b.rule_text AS reason
            FROM    (
                        SELECT  id
                                ,type
                                ,code
                                ,mobile
                                ,member_id
                                ,next_register_time
                                ,gmt_create
                                ,extra_info
                                ,expire_time
                                ,prompt
                                ,priority
                        FROM    udi.src_crm_black_record_df
                        WHERE   ds = ${bizdate} --
                    ) a
            LEFT JOIN   (
                            SELECT  rule_code
                                    ,rule_text
                            FROM    alg_prd.dws_anticheat_rule_hi
                            WHERE   type = 'mbr'
                            AND     ds > "20230508" --AND (rule_code LIKE "%bn%" OR rule_code LIKE "%fr%" )
                            GROUP BY rule_code
                                     ,rule_text
                        ) b
            ON      a.code = b.rule_code

            UNION ALL --拼接手工解封 (冻结数不全)

            SELECT  NULL AS id
                    ,NULL AS type
                    ,code
                    ,b.mbr_mobile AS mobile
                    ,member_id
                    ,NULL AS next_register_time
                    ,gmt_modified AS gmt_create
                    ,NULL AS extra_info
                    ,gmt_modified AS expire_time
                    ,NULL AS prompt
                    ,NULL AS priority
                    ,reason
            FROM    (
                        SELECT  *
                        FROM    (
                                    SELECT  member_id
                                            ,gmt_modified
                                            ,ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY gmt_modified DESC ) AS rn
                                            ,comment
                                            ,SPLIT_PART(comment,';',3) AS reason
                                            ,CASE   WHEN value_after = "0" THEN "df000101"
                                                    ELSE 'crm_freeze'
                                            END AS code
                                    FROM    udi.src_crm_member_opt_log_df
                                    WHERE   ds = ${bizdate}
                                    AND     comment LIKE "%手工调整%"
                                )  
                                WHERE code = 'df000101'
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,mbr_level_name
                                    ,mbr_mobile
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = ${bizdate}
                            AND     mbr_status_code = '0'
                        ) b
            ON      a.member_id = b.mbr_id
        ) 
        -- ORDER BY gmt_create DESC 



--CREATE TABLE IF NOT EXISTS alg_prd.ads_anticheat_crm_black_record_df(
--  data_id STRING,
--	id BIGINT COMMENT '会员id',
--	type BIGINT COMMENT '封禁类型',
--	code STRING COMMENT '策略码',
--	mobile STRING COMMENT '手机号',
--	member_id STRING COMMENT '会员id',
--	next_register_time DATETIME,
--	gmt_create DATETIME COMMENT '封禁时间',
--	extra_info STRING,
--	expire_time DATETIME COMMENT '过期时间',
--	prompt STRING,
--	priority BIGINT,
--    etl_time DATETIME,
--    adb_time STRING
--) comment  'CRM系统封禁详情'
--PARTITIONED BY (ds STRING) 


--增加字段：
--alter table alg_prd.ads_anticheat_crm_black_record_df 
--  add columns (reason STRING COMMENT '封禁原因')



--1.0 维护一张策略手工表关联
--2.0 每小时抽一次hi




