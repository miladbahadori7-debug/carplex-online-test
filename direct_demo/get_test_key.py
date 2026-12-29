import getpass
import json
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def main():
    print('Carplex local test only. Do not enter real credentials.')
    account = input('Test phone [09000000061]: ').strip() or '09000000061'
    password = getpass.getpass('Test password: ')
    req = Request('http://127.0.0.1:8765/login',
                  data=json.dumps({'account': account, 'password': password}).encode(),
                  headers={'Content-Type': 'application/json'})
    try:
        with urlopen(req, timeout=5) as response:
            token = json.load(response)['token']
        print('\nTemporary test account key (do not share):\n' + token)
    except HTTPError as exc:
        print(f'Login failed: HTTP {exc.code}.')
    except (URLError, TimeoutError):
        print('Local demo server is not reachable. Keep its CMD window open.')


if __name__ == '__main__':
    main()
