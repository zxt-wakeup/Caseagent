SELECT t3.dept_store_deptname
        ,count(t1.unionid)


    SELECT dept_user_id,COUNT(t1.unionid)
    FROM(
        SELECT  dept_userid
                ,wx_ext_userid
                ,unionid
                ,add_way
                ,add_time
        FROM udi_dev.src_mbr_ope_qiwei_member_all_df
        WHERE ds = MAX_PT("udi_dev.src_mbr_ope_qiwei_member_all_df")
            AND dept_userid IS NOT NULL
            AND SUBSTR(add_time,1,10) <= CONCAT(SUBSTR('${bizdate}',1,4),'-',SUBSTR('${bizdate}',5,2),'-',SUBSTR('${bizdate}',7,2))
            -- AND SUBSTR(add_time,1,10) = '2023-10-18'
            -- AND add_way NOT IN ('202','0')
    )t1
    INNER JOIN(
        SELECT dept_user_id,dept_store_deptname
        FROM(
            SELECT dept_user_id,dept_store_deptname
                    ,ROW_NUMBER() OVER(PARTITION BY dept_user_id ORDER BY ds DESC) AS rn 
            FROM(
                SELECT dept_user_id,dept_store_deptname,ds
                FROM udi.src_mbr_ope_qiwei_dept_df
                WHERE ds > 0
            )a
        )b
        WHERE rn = 1
            AND dept_store_deptname = '东莞六店'
    )t3
    ON t1.dept_userid = t3.dept_user_id
    GROUP BY dept_user_id;


10347759


                SELECT *
                FROM udi.src_mbr_ope_qiwei_dept_df
                WHERE ds = '20231017'
                AND dept_user_id IN(
                    '15293728895'
                )



        SELECT  *
        FROM udi.src_mbr_ope_qiwei_member_all_df
        WHERE ds = '20231016'
            AND dept_userid IS NOT NULL
            and dept_userid = '89F0701147'
        GROUP BY dept_userid
        MINUS 
        SELECT  *
        FROM udi_dev.src_mbr_ope_qiwei_member_all_df
        WHERE ds = '20231017'
            AND dept_userid IS NOT NULL
            and dept_userid = '89F0701147'
        GROUP BY dept_userid      

;
