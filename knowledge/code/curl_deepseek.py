# -*- coding: utf-8 -*-
from odps.udf import annotate

from volcenginesdkarkruntime import Ark

@annotate("string->string")
class curl_deepseek(object):
    chat = None
    def __init__(self):
        self.chat = Ark(
            api_key="dd3fd451-5927-4ea9-b062-4dd9fa2d8683", 
            base_url="https://ark.cn-beijing.volces.com/api/v3"
        )

    def skylark(self,prompt):
        completion = self.client.chat.completions.create(
            model="ep-20250829074826-cjjms",
            # model="ep-20250403191349-2rjnh",
            messages = [
                {"role": ChatRole.USER, "content": prompt},
            ],
        )
        response_content = completion.choices[0].message.content
        return response_content

    

    def evaluate(self, prompt):
        retry_cnt=3
        for attempt in range(retry_cnt+1):
            try:
                response = chat.skylark(prompt)
                print('*'*13+'response'+'*'*13)
                print(response)
                print('*'*30)
                response_json = json.loads(response)
                break  # 如果成功，跳出循环
            except Exception as e:
                # print(f"Attempt {attempt + 1} failed: {str(e)}")
                print(e)
                if attempt < retry_cnt:
                    print("Retrying in 1 second...")
                    time.sleep(1)  # 等待1秒后重试
                else:
                    # print(f"All {retry_cnt} retries failed.")
                    raise  # 重试次数用完后抛出异常
        return response_json
        