import sys,datetime,json
import os
import pandas as pd
from odps import ODPS
from odps import options

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

def contrst(ver1):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='alg_prd',
             # odps上的项目名称
             endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    sql = f"""
select version from alg_prd.ads_material_recommend_num_di where ds = 'result' group by version;
    """
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df['version'].values[0] == ver1

class outputData():
    def __init__(self,ds,conf):
        #self.db = db
        self.ds = ds
        self.conf = conf
        #self.table = table
        #self.df = pd.DataFrame()
        pass 
        
    def genOutputData(self,df,calc_time,version):
        result = []
        column_cnt = 17

        for index,row in df.iterrows():
            im_data = json.loads(row["calc_log"])
            store_code = row["store_code"]
            shop_id = row["pos_store_id"]
            shop_name = row["shop_name"]
            material_name = row["material_name"]
            material_code = row["material_code"]
            if "ortools_info" in im_data and "order_result_with_minQty" in im_data["ortools_info"] and im_data["ortools_info"]['or_model_sign']=="True":
                recommend_num = im_data["ortools_info"]["order_result_with_minQty"]
            elif "post_proc" in im_data and "final_order_result_with_post" in im_data["post_proc"]:
                recommend_num = im_data["post_proc"]["final_order_result_with_post"]
            elif "hood" in im_data and "new_recommend_num" in im_data["hood"] and (im_data["hood"]["hood_sign"]=="true" or im_data["hood"]["hood_sign"]=="True" or im_data["hood"]["hood_sign"]==True):
                recommend_num = im_data["hood"]["new_recommend_num"]
            else:
                recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
            # recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
            recommend_unit = im_data["rslt_spec"]["order_unit_name"]
            recommend_unit_code = im_data["rslt_spec"]["order_unit_code"]
            turn_unit_code =  row["material_base_unit_code"]
            turn_unit_name =  row["material_base_unit_name"]
        
            source_code = im_data["rslt_spec"]["source_code"]
            try:
                unit_denominator = im_data["rslt_spec"]["transfer_dic"]["unit_denominator"]
                unit_molecule = im_data["rslt_spec"]["transfer_dic"]["unit_molecule"]
            except Exception:
                print('抛出异常')
                unit_denominator = 1
                unit_molecule = 1
            business_type = im_data["rslt_spec"]["business_type"]
            #判断数据状态
            if im_data["rslt_spec"]["status"] == 0 and len(row["fc_list"]) > 2:
                status = 0
            elif (im_data["tgt_inv"]["status"] == 1 and im_data["material_status"] != 0 and row["store_status_code"] == 0 and len(row["spec"])  > 2) or len(row["bom"])  == 2 or (im_data["deduct"]["target_inventory"] == 0 and im_data["tgt_inv"]["status"] == 0) or (row["route_categories"] == "default" and len(row["spec"])  > 2):
                status = 1
            elif len(row["bom"]) > 2 and ((len(row["spec"])  == 2 ) or im_data["tgt_inv"]["status"] == 2 or (im_data["tgt_inv"]["status"] == 1 and im_data["material_status"] == 0)) or (im_data["tgt_inv"]["status"] == 1 and row["store_status_code"] != 0) or (row["route_categories"] == "default" and len(row["spec"]  == 2)):
                status = 2
            elif im_data["rslt_spec"]["status"] == 0 and len(row["fc_list"]) == 2:
                status = 3
            else :
                status = -1
            current_date = calc_time
            version = version

            output_row = [store_code,shop_id,shop_name,material_name,material_code,recommend_num,recommend_unit,recommend_unit_code,turn_unit_code,turn_unit_name,source_code,unit_denominator,unit_molecule,self.ds,current_date,version,row["calc_log"],row["err_log"],status,business_type]
            for i in range(column_cnt):
                if output_row[i] is None:
                    output_row[i] = ""
            result.append(output_row)

        return result

    def toDb(self,data,version):
        conf = self.conf
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='alg_prd', #odps上的项目名称                                                                                       
            endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api')
        out_table = self.conf.get(section="output", option="recommend")
        table = o.get_table(out_table)
        pt='ds='+self.ds 
        o.write_table(out_table, data, partition=pt, create_partition=True)
        try:
            use_type = self.conf.get(section="category_type", option="type_name")
        except :
            print('您未配置usetype的数值类型')
            use_type = 6
        pt_work = f"ds='batch{use_type}'"
        table.delete_partition(pt_work, if_exists=True)  
        o.write_table(out_table, data, partition=pt_work, create_partition=True)

        # pt_work = "ds='test'"
        # table.delete_partition(pt_work, if_exists=True)  
        # o.write_table(out_table, data, partition=pt_work, create_partition=True)


    def toTaskLog(self,status_log,df):
        conf = self.conf
        out_table = self.conf.get(section="output", option="task_st")
        st_y = 0
        st_r = 0
        st_n = 0

        if isinstance(df, pd.DataFrame):
            for index,row in df.iterrows():
                im_data = json.loads(row["calc_log"])
                if im_data["rslt_spec"]["status"] == 0 and len(row["fc_list"]) > 2:
                    #status = 0
                    st_y+=1
                elif (im_data["tgt_inv"]["status"] == 1 and im_data["material_status"] != 0) or len(row["bom"])  == 2 or (im_data["deduct"]["target_inventory"] == 0 and im_data["tgt_inv"]["status"] == 0) or (row["route_categories"] == "default" and len(row["spec"])  > 2):
                    #status = 1
                    st_n+=1
                elif len(row["bom"]) > 2 and ((len(row["spec"])  == 2 and im_data["tgt_inv"]["status"] == 0) or im_data["tgt_inv"]["status"] == 2 or (im_data["tgt_inv"]["status"] == 1 and im_data["material_status"] == 0)) or (im_data["tgt_inv"]["status"] == 1 and row["store_status_code"] != 0) or (row["route_categories"] == "default" and len(row["spec"]  == 2)):
                    #status = 2
                    st_n+=1
                elif im_data["rslt_spec"]["status"] == 0 and len(row["fc_list"]) == 2:
                    #status = 3
                    st_r+=1
                    st_y+=1
                else:
                    st_n+=1
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='alg_prd', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口 
        
        list1 = []
        
        status_log["finish_time"] = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        status_log["success_order_cnt"] = st_y
        status_log["error_order_cnt"] = st_n
        status_log["warning_order_cnt"] = st_r

        list1 = status_log[["version","calc_date","calc_hour","create_time","finish_time","status_code","status_msg","run_log","order_cnt","success_order_cnt","error_order_cnt","warning_order_cnt","conf","order_conf","source"]].values.tolist()[0]
        
        #删除目标分区
        table = o.get_table(out_table)
        o.write_table(out_table, list1, partition='ds='+str(status_log["calc_date"].tolist()[0])+',hh='+str(status_log["calc_hour"].tolist()[0]), create_partition=True)
        
        table.delete_partition('ds='+str(status_log["calc_date"].tolist()[0])+',hh=result', if_exists=True)  # 存在的时候才删除
        o.write_table(out_table, list1, partition='ds='+str(status_log["calc_date"].tolist()[0])+',hh=result', create_partition=True)

    def output(self,df,calc_time,version):
        result = self.genOutputData(df,calc_time,version)
        self.toDb(result,version)
    

        