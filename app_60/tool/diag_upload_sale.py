"""Reproduce a failed sale/settlement upload against the 3.0 Apps Script API.

Usage:
  python3 tool/diag_upload_sale.py login
  python3 tool/diag_upload_sale.py upload <payload.json>
"""

import json
import sys
import urllib.request

URL = (
    'https://script.google.com/macros/s/'
    'AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec'
)
DEVICE = {
    'id': '54417d2d3572c3209618b5cf711e047eb4ed94ef12b5c48f3ac7453d86cc1734',
    'installId': 'bde1e767-4b11-4033-91d7-49736c5ead22',
    'platform': 'linux',
    'manufacturer': 'Unknown',
    'model': 'Unknown',
    'operatingSystem': 'Ubuntu 24.04.4 LTS',
    'appVersion': '4.0.0+40000001',
}


def call(body):
    request = urllib.request.Request(
        URL,
        data=json.dumps(body).encode(),
        headers={'Content-Type': 'text/plain;charset=utf-8'},
        method='POST',
    )
    with urllib.request.urlopen(request, timeout=90) as response:
        raw = response.read().decode()
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        return {'_raw': raw[:2000]}


def login():
    return call({
        'action': 'authenticate',
        'phone': '99115753',
        'password': 'admin23',
        'device': DEVICE,
    })


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else 'login'
    session = login()
    print('=== authenticate ===')
    print(json.dumps(session, ensure_ascii=False)[:800])
    token = (session.get('data') or session).get('token')
    if mode == 'login' or not token:
        return
    payload = json.load(open(sys.argv[2]))
    action = 'uploadSettlement' if payload.get('supplierName') is not None and 'lines' in payload else 'uploadSale'
    key = 'settlement' if action == 'uploadSettlement' else 'sale'
    print(f'=== {action} ===')
    print(json.dumps(call({'action': action, 'token': token, key: payload}), ensure_ascii=False)[:2000])


if __name__ == '__main__':
    main()
