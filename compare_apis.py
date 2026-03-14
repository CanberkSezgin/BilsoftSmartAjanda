import json
import sys

files = [
    'Bilsoft V4.postman_collection (1).json'
]

def analyze_file(filename):
    print(f"\n{'='*20} ANALYZING: {filename} {'='*20}")
    try:
        with open(filename, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        # 1. Base URL
        base_url = "Not Found"
        if 'variable' in data:
            for v in data['variable']:
                if v.get('key') == 'baseUrl':
                    base_url = v.get('value')
        print(f"Base URL Variable: {base_url}")

        # 2. Ajanda/Calendar Check
        ajanda_count = 0
        endpoints = []
        
        def traverse_items(items):
            nonlocal ajanda_count
            for item in items:
                name = item.get('name', '').lower()
                
                # Check for Ajanda
                if 'ajanda' in name or 'calendar' in name:
                    ajanda_count += 1
                    if 'request' in item:
                         url = item['request'].get('url', {})
                         raw_url = url.get('raw', '') if isinstance(url, dict) else url
                         endpoints.append(f"  - {item.get('name')} ({raw_url})")

                # Check for Auth
                if 'auth' in name or 'login' in name or 'giris' in name:
                     if 'request' in item and 'body' in item['request']:
                         print(f"Auth/Login Found: {item.get('name')}")
                         body_raw = item['request']['body'].get('raw', '')
                         print(f"  Body: {body_raw[:300].replace(chr(10), ' ')}...") # Print first 300 chars flattened

                if 'item' in item:
                    traverse_items(item['item'])

        if 'item' in data:
            traverse_items(data['item'])
        
        print(f"\nAjanda/Calendar Related Endpoints found: {ajanda_count}")
        for ep in endpoints[:10]: # Limit output
            print(ep)
        if len(endpoints) > 10:
            print(f"  ... and {len(endpoints)-10} more.")

    except Exception as e:
        print(f"Error reading {filename}: {e}")

for f in files:
    analyze_file(f)
