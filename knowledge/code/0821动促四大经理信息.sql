
SELECT store_code
                 ,store_name
                 ,employ_name
                 ,employ_phone
                 ,job_name
                 ,employ_id
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
            AND EXISTS(SELECT 1
                    FROM alg_prd.dwd_jxc_meals_chain_df AS b
                    WHERE b.ds = 20230820
                      AND a.store_code = b.store_code
                      AND a.employ_phone = b.employ_phone
                    )
;
