import requests
import json
import datetime

# Credentials from api_service.dart
API_USER = "BLS-ab4215d9ad0a"
API_PASS = "0cc38a28-f44d-4d66-a22b-0bda19fa2fa4"

# Mock User Data (Sufficient to trigger API User check)
PAYLOAD = {
  "vergiNumarasi": "49864531453", # Taken from screenshot
  "kullaniciAdi": "canberk",
  "kullaniciSifre": "1234",
  "veritabaniAd": "TEST",
  "donemYil": "2025", # Force 2025 to test validity
  "subeAd": "MERKEZ",
  "macAdresi": "test_script",
  "apiKullaniciAdi": API_USER,
  "apiKullaniciSifre": API_PASS
}

ENDPOINTS = [
    ("V4 (Current)", "https://apiv4.bilsoft.com/api/Auth/GirisYap"),
    ("V3 (Old)", "https://api.bilsoft.com/api/Auth/GirisYap")
]

YEARS_TO_TEST = ["2024", "2025", "2026", ""]
print(f"--- API DIAGNOSTIC TOOL ---")
print(f"Testing API User: {API_USER}")

for yr in YEARS_TO_TEST:
    print(f"\nTesting Year: '{yr}' on V4...")
    PAYLOAD['donemYil'] = yr
    url = "https://apiv4.bilsoft.com/api/Auth/GirisYap"
    try:
        response = requests.post(url, json=PAYLOAD, headers={'Content-Type': 'application/json'}, timeout=10)
        try:
            data = response.json()
            print(f"Status: {response.status_code}, Code: {data.get('code', 'N/A')}, Msg: {data.get('message', 'N/A')}")
        except:
            print(f"Status: {response.status_code}, Body: {response.text[:100]}")
    except Exception as e:
        print(f"Error: {e}")
print("-" * 50)
