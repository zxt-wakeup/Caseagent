
SELECT store_name
                 ,employ_name
                 ,job_name
                 ,employ_phone
                 ,employ_id
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
            AND job_name IN ('店经理','大堂经理','后堂经理','值班经理','库管','水吧员','门迎组二徒弟酒水员')
            AND store_name IN ('抚州一店','赣州二店','赣州一店','吉安二店','吉安一店','景德镇一店','九江二店'
,'九江一店','南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店'
,'南昌十店','南昌十一店','南昌四店','南昌五店','南昌一店','上饶二店','新余一店','鹰潭一店')
;
