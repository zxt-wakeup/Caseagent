create table UAT.dymd_0624 AS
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
            AND job_name IN ('店经理','大堂经理','后堂经理','值班经理','库管','水吧员','门迎组二徒弟酒水员')
            --AND store_name IN ('杭州四十四店','杭州一店','慈溪二店','慈溪一店','奉化一店','乐清一店','临海一店','宁波八店','宁波二十一店','宁波九店','宁波六店','宁波七店','宁波三店','宁波十八店','宁波十二店','宁波十六店','宁波十一店','宁波四店','宁波一店','台州二店','台州六店','台州一店','温岭一店','仙居一店','象山一店','余姚二店','余姚一店','玉环一店','舟山二店','舟山一店'
               -- )
;
