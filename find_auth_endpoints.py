import json

def find_endpoints(file_path):
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        endpoints = []
        
        def recurse(item):
            if 'item' in item:
                for sub_item in item['item']:
                    recurse(sub_item)
            if 'request' in item:
                url_data = item['request'].get('url', {})
                if isinstance(url_data, dict):
                    raw_url = url_data.get('raw', '')
                    endpoints.append(raw_url)
                elif isinstance(url_data, str):
                    endpoints.append(url_data)

        recurse(data)
        
        print("--- Auth & Sube Endpoints ---")
        for ep in endpoints:
            if 'Auth' in ep or 'Sube' in ep:
                print(ep)
                
    except Exception as e:
        print(f"Error: {e}")

find_endpoints(r'c:\BilsoftAjanda\Bilsoft V4.postman_collection (1).json')
