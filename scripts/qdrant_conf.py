"""Where Qdrant is: QDRANT_URL / QDRANT_API_KEY, else ~/.pear/qdrant.url and ~/.pear/qdrant.key, else localhost without a key.
Importing this adds the api-key header to urllib requests that go to that URL (never to another host)."""
import os,urllib.request
def _read(name):
    try:
        with open(os.path.expanduser('~/.pear/'+name)) as f: return f.read().strip()
    except OSError: return ''
URL=(os.environ.get('QDRANT_URL') or _read('qdrant.url') or 'http://localhost:6333').rstrip('/')
KEY=os.environ.get('QDRANT_API_KEY') or _read('qdrant.key')
class _Key(urllib.request.BaseHandler):
    def http_request(self,r):
        if KEY and r.full_url.startswith(URL+'/'): r.add_unredirected_header('api-key',KEY)
        return r
    https_request=http_request
urllib.request.install_opener(urllib.request.build_opener(_Key))
