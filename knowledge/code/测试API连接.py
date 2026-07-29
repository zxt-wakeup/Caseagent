'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import requests

app_id = "cli_a3cb85acb1fc900d"
app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
# 请求Header（字典形式储存）
header_app = {"content-type": "application/json; charset=utf-8"}
# 请求Body（字典形式储存）
post_data_app = {"app_id": app_id,
                    "app_secret": app_secret}
# 发送POST请求
r_app = requests.post(url_app, post_data_app, header_app)
# 获取tenant_access_token
global tenant_access_token
tenant_access_token = r_app.json()['tenant_access_token']
#print(tenant_access_token)
print(tenant_access_token)