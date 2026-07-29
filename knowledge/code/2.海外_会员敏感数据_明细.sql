-- 背景：非大陆地区同一手机号加0和不加0可注册不同会员，同一邮箱大小写可注册不同会员，导致顾客就餐不知道常用会员是哪一个，对于顾客认知手机号或邮箱一致应属于同一会员，影响顾客体验，造成门店解释成本增加
-- 需求内容：
-- 1、非大陆12个地区同一手机号加0和不加0注册的会员明细（所有手机号0开头+为0和不为0相同手机号数据明细）
-- 手机号加0
SELECT  *
FROM    (
            SELECT  t1.id mbr_id_with_0
                    ,t1.mobile mobile_with_0
                    ,t2.id mbr_id
                    ,t2.mobile
            FROM    (
                        SELECT  DISTINCT id
                                ,mobile
                        FROM    udi.ods_mbr_basic_df
                        WHERE   ds = 20230822
                        AND     mobile LIKE '0%'
                        AND     area_code != '+86'
                    ) t1
            INNER JOIN  (
                            SELECT  DISTINCT id
                                    ,mobile
                            FROM    udi.ods_mbr_basic_df
                            WHERE   ds = 20230822
                            AND     mobile NOT LIKE '0%'
                            AND     area_code != '+86'
                        ) t2
            ON      t1.mobile = CONCAT('0',t2.mobile) --t1.mobile = SUBSTR(t2.mobile,2)
        ) basic
LEFT JOIN   (
                SELECT  member_id
                        ,country
                        ,score
                FROM    (
                            SELECT  member_id
                                    ,country
                                    ,score
                                    ,gmt_modified
                                    ,gmt_create
                                    ,ROW_NUMBER() OVER (PARTITION BY member_id,country ORDER BY gmt_modified DESC ) rn
                            FROM    udi.src_mbr_country_df
                            WHERE   ds = '${bizdate}'
                            AND     status = 0
                        ) a
                WHERE   rn = 1
            ) country
ON      basic.id = country.member_id
LEFT JOIN   (
                SELECT  member_id
                        ,country
                        ,level
                        ,member_code
                        ,gmt_modified
                        ,gmt_create
                FROM    (
                            SELECT  member_id
                                    ,country
                                    ,level
                                    ,member_code
                                    ,gmt_modified
                                    ,gmt_create
                                    ,ROW_NUMBER() OVER (PARTITION BY member_id,country ORDER BY gmt_modified DESC ) rn
                            FROM    udi.src_mbr_level_df
                            WHERE   ds = '${bizdate}'
                            AND     status = 0
                        ) a
                WHERE   rn = 1
            ) level
ON      basic.id = level.member_id
AND     country.country = level.country
;

DROP TABLE alg_prd_dev.overseas_sensitive_mobile
;

CREATE TABLE alg_prd_dev.overseas_sensitive_mobile AS
SELECT  belong_city_name
        ,mbr.mbr_mobile
        ,mbr.mbr_id
        ,mbr.mbr_level_name
        ,belong_store_name
FROM    (
            -- SELECT  DISTINCT id
            --         ,mobile
            -- FROM    udi.ods_mbr_basic_df
            -- WHERE   ds = 20230822
            -- AND     mobile LIKE '0%'
            -- AND     area_code != '+86'
            -- UNION ALL
            SELECT  t1.id mbr_id_with_0
                    ,t1.mobile mobile_with_0
                    ,t2.id mbr_id
                    ,t2.mobile
            FROM    (
                        SELECT  DISTINCT id
                                ,mobile
                        FROM    udi.ods_mbr_basic_df
                        WHERE   ds = 20230822
                        AND     mobile LIKE '0%'
                        AND     area_code != '+86'
                    ) t1
            INNER JOIN  (
                            SELECT  DISTINCT id
                                    ,mobile
                            FROM    udi.ods_mbr_basic_df
                            WHERE   ds = 20230822
                            AND     mobile NOT LIKE '0%'
                            AND     area_code != '+86'
                        ) t2
            ON      t1.mobile = SUBSTR(t2.mobile,2)
        ) src_mbr
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                        ,mbr_mobile
                        ,mbr_level_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = 20230822
                AND     mbr_status_code = '0'
                AND     area_code != '+86'
            ) mbr
ON      src_mbr.id = mbr.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT mbr_id
                        ,belong_store_name
                        ,belong_store_code
                        ,belong_city_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = 20230822
            ) belong
ON      mbr.mbr_id = belong.mbr_id
;

SELECT  *
FROM    alg_prd_dev.overseas_sensitive_mobile
;

-- 2、非大陆12个地区同一邮箱大小写注册的会员明细（同时判断过滤特殊字符、空格后邮箱相同数据
SELECT  *
FROM    udi.ods_mbr_basic_df
WHERE   ds = '${bizdate}'
AND     mbr_status_code = '0'
AND     area_code != '+86'
LIMIT   1000
;

SELECT  *
FROM    udi.ods_mbr_basic_df
WHERE   ds = '${bizdate}'
AND     mbr_status_code = '0'
AND     area_code != '+86'
AND     mbr_mobile IN ('0127144249','0197706660','0167517700','127144249','197706660','167517700')
LIMIT   1000
;

-- heng
-- 邮箱
SELECT  t1.*
        ,t2.*
FROM    (
            SELECT  email
            FROM    udi.src_mbr_basic_df
            WHERE   ds = '${bizdate}'
            AND     email IS NOT NULL
            AND     email != ''
            GROUP BY email
        ) t1
LEFT OUTER JOIN (
                    SELECT  email
                    FROM    udi.src_mbr_basic_df
                    WHERE   ds = '${bizdate}'
                    AND     email IS NOT NULL
                    AND     email != ''
                    GROUP BY email
                ) t2
ON      TOLOWER(t1.email) = TOLOWER(t2.email)
WHERE   t1.email != t2.email
;

-- 手机号
SELECT  t1.*
        ,t2.*
FROM    (
            SELECT  mbr_mobile
            FROM    udi.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            GROUP BY mbr_mobile
        ) t1
LEFT OUTER JOIN (
                    SELECT  mbr_mobile
                    FROM    udi.dim_mbr_basic
                    WHERE   ds = '${bizdate}'
                    GROUP BY mbr_mobile
                ) t2
ON      CONCAT('0',t1.mbr_mobile) = t2.mbr_mobile
WHERE   t1.mbr_mobile != t2.mbr_mobile
;

