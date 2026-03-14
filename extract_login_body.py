import json

def extract_login_body(file_path):
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        def recurse(item):
            if 'name' in item and item['name'].endswith('/api/Auth/GirisYap'):
                if 'request' in item and 'body' in item['request']:
                    print("--- FOUND GirisYap BODY ---")
                    print(item['request']['body'].get('raw', 'No raw body'))
                    return True
            
            if 'item' in item:
                for sub_item in item['item']:
                    if recurse(sub_item):
                        return True
            return False

        recurse(data)
                
    except Exception as e:
        print(f"Error: {e}")

extract_login_body(r'c:\BilsoftAjanda\Bilsoft V4.postman_collection (1).json')
