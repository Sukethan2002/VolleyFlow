from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from urllib.request import Request, urlopen

class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *_args):
        pass

with ThreadingHTTPServer(('127.0.0.1', 0), partial(QuietHandler, directory='build/web')) as server:
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        url = f'http://127.0.0.1:{server.server_port}/downloads/volleyflow.apk'
        with urlopen(Request(url, method='HEAD'), timeout=10) as response:
            assert response.status == 200
            assert int(response.headers['Content-Length']) > 1_000_000
            assert 'text/html' not in response.headers['Content-Type']
            print('Hosted APK URL: HTTP 200, correct binary content and file size.')
    finally:
        server.shutdown()
