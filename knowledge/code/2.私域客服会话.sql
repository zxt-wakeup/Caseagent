-- 映射关系
SELECT * FROM  udi.src_mbr_ope_qiwei_member_all_df WHERE ds = '${bizdate}'
and chat_id is NOT NULL AND dept_userid is not null;



SELECT * FROM  udi.src_mbr_ope_qiwei_dept_df WHERE ds = '${bizdate}' LIMIT 100;



-- 看板底表
SELECT * FROM  udi.src_private_customer_chat_data_df WHERE ds = '${bizdate}'LIMIT 100;




SELECT  *
FROM    udi.src_mbr_ope_qiwei_member_all_df t1
INNER JOIN udi.src_mbr_ope_qiwei_dept_df t2
ON      t1.dept_userid = t2.dept_user_id
WHERE   t1.ds = 20231224
AND     t2.ds = 20231224
;




SELECT  t1.*
        ,'|' 分隔
        ,t2.*
FROM    udi.src_mbr_ope_qiwei_dept_df t1
INNER JOIN udi.src_private_customer_chat_data_df t2
ON      t1.dept_user_id = t2.botwxid
WHERE   t1.ds = 20231224
AND     t2.ds = 20231224
;

SELECT *
FROM    udi.src_mbr_ope_qiwei_dept_df
WHERE ds = 20231224 AND dept_user_name LIKE  '%曾馨娴%';


SELECT  t1.*
        ,'|' 分隔
        ,t2.*
FROM    udi.src_mbr_ope_qiwei_member_all_df t1
INNER JOIN udi.src_private_customer_chat_data_df t2
ON      t1.chat_id = t2.sendby
WHERE   t1.ds = 20231224
AND     t2.ds = 20231224
;







SELECT  *
FROM    (
            SELECT  dept_user_id
                    ,dept_user_name
                    ,dept_store_deptid
                    ,dept_store_deptname
                    ,COUNT(DISTINCT dept_store_deptid) OVER (PARTITION BY dept_user_name ) AS cnt
            FROM    udi.src_mbr_ope_qiwei_dept_df
            WHERE   ds = 20231224
        ) t
WHERE   cnt > 1
ORDER BY dept_user_name
;



SELECT  dept_user_id
        ,COUNT(DISTINCT dept_store_deptid) AS cnt
FROM    udi.src_mbr_ope_qiwei_dept_df
WHERE   ds = 20231224
GROUP BY dept_user_id
HAVING  cnt > 1
;


SELECT  DISTINCT  dept_user_name
        ,dept_store_deptname
FROM    udi.src_mbr_ope_qiwei_dept_df
WHERE   ds = 20231224 and dept_user_name in ('冯丹','刘丹丹')
;

SELECT  DISTINCT ds
        ,roomid
        ,botwxid
        ,dept_user_id
        ,dept_user_name
        ,dept_store_deptid
        ,dept_store_deptname
        ,cnt
FROM    (
            SELECT  t2.ds
                    ,roomid
                    ,botwxid
                    ,dept_user_id
                    ,dept_user_name
                    ,dept_store_deptid
                    ,dept_store_deptname
                    ,COUNT(DISTINCT botwxid) OVER (PARTITION BY t2.ds,roomid ) AS cnt
            FROM    udi.src_mbr_ope_qiwei_dept_df t1
            INNER JOIN udi.src_private_customer_chat_data_df t2
            ON      t1.dept_user_id = t2.botwxid
            WHERE   t1.ds = 20231224
            AND     t2.ds = 20231224
            AND     t2.roomid != 'nan'
        ) t
WHERE   cnt > 1
ORDER BY ds,roomid,cnt
;


SELECT * 
FROM uds.ads_tydc_creator_order_di
WHERE ds = 20231224
LIMIT 1000
;




SELECT  t1.employee,t1.employee_no
        ,'|' 分隔
        ,t2.*
FROM    uds.ads_tydc_creator_order_di t1
INNER JOIN udi.src_private_customer_chat_data_df t2
ON      t1.employee_no = t2.botwxid
WHERE   t1.ds > 20231201
AND     t2.ds = 20231224
;




SELECT COUNT(1)  FROM uds.ads_tydc_creator_order_di WHERE ds > 0;


SELECT  *
FROM    (
            SELECT  ds,botwxid
                    ,COUNT(DISTINCT chatid) AS chatid_num
                    ,COUNT(DISTINCT roomid) AS roomid_num
            FROM    udi.src_private_customer_chat_data_df
            WHERE   ds > 20231201
            GROUP BY ds,botwxid
        ) t1
FULL OUTER JOIN (
                    SELECT  ds,employee_no
                            ,employee
                            ,SUM(order_suc_num) AS 成功数量
                            ,SUM(order_suc_get_store_num) AS 到店成功数量
                    FROM    uds.ads_tydc_creator_order_di
                    WHERE   ds > 20231201
                    GROUP BY ds,employee_no
                             ,employee
                ) t2
ON  t1.ds = t2.ds  and   t1.botwxid = t2.employee_no
WHERE employee_no IS NOT   NULL AND botwxid is NOT NULL 
;



