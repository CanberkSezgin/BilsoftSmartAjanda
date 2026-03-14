import json

try:
    with open('Bilsoft.postman_collection (1).json', 'r', encoding='utf-8') as f:
        data = json.load(f)

    def print_items(items, depth=0):
        for item in items:
            indent = "  " * depth
            print(f"{indent}- {item.get('name')}")
            if 'request' in item:
                url = item['request'].get('url', {})
                raw_url = url.get('raw', '') if isinstance(url, dict) else url
                method = item['request'].get('method', '')
                print(f"{indent}  [{method}] {raw_url}")
                
                # Check for headers
                headers = item['request'].get('header', [])
                for h in headers:
                     print(f"{indent}    Header: {h.get('key')}: {h.get('value')}")
                
                # Check body for login fields
                if 'body' in item['request']:
                    body = item['request']['body']
                    if 'raw' in body:
                         # print(f"{indent}    Body: {body['raw'][:100]}...")
                         pass

            if 'item' in item:
                print_items(item['item'], depth + 1)

    print("--- Collection Item Structure (Filtered for Auth/Login) ---")
    
    def search_auth(items):
        for item in items:
            name = item.get('name', '').lower()
            if 'auth' in name or 'login' in name or 'giris' in name:
                print(f"Found candidate: {item.get('name')}")
                if 'request' in item:
                    print(f"  URL: {item['request'].get('url', {}).get('raw', '')}")
                    print(f"  Method: {item['request'].get('method', '')}")
                    print(f"  Headers: {[h['key'] for h in item['request'].get('header', [])]}")
                    if 'body' in item['request']:
                         print(f"  Body: {item['request']['body'].get('raw', '')}")
                if 'response' in item:
                    for resp in item['response']:
                        print(f"  Response ({resp.get('name')}): {resp.get('body', '')[:200]}...")
            if 'item' in item:
                search_auth(item['item'])
                
    if 'item' in data:
        search_auth(data['item'])

    print("\n--- Variables ---")
    if 'variable' in data:
        for v in data['variable']:
            print(f"{v.get('key')}: {v.get('value')}")

except Exception as e:
    print(f"Error: {e}")
