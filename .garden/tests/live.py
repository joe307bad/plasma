"""Checks that the documentation is live: every page in the site's map is served over https with a
title, and every link and picture on those pages that stays on the site leads somewhere.

usage: live.py https://plasma.joebad.com
"""
import concurrent.futures, re, sys, urllib.parse, urllib.request

site = sys.argv[1].rstrip('/')


def get(url):
    for left in (2, 1, 0):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'docs-check'}), timeout=15) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            return e.code, b''
        except OSError as e:
            if not left:
                return str(e), b''


bad, linked = [], {}
with concurrent.futures.ThreadPoolExecutor(8) as pool:
    pages = re.findall(r'<loc>(.*?)</loc>', get(site + '/sitemap.xml')[1].decode())
    for page in ('/', '/install/', '/first-app/'):
        if site + page not in pages:
            bad.append('the site\'s map lacks ' + page)
    for url, (status, body) in zip(pages, pool.map(get, pages)):
        html = body.decode(errors='replace')
        title = re.search(r'<title>(.+?)</title>', html, re.S)
        print(status, url, title.group(1) if title else 'NO TITLE')
        if status != 200 or not title:
            bad.append('%s: %s' % (url, status if status != 200 else 'no title'))
        for to in re.findall(r'(?:href|src)="([^"]+)"', html):
            to = urllib.parse.urldefrag(urllib.parse.urljoin(url, to))[0]
            if to.startswith(site + '/') and to not in pages:
                linked.setdefault(to, url)
    for to, (status, _) in zip(linked, pool.map(get, linked)):
        if status != 200:
            bad.append('%s, on %s: %s' % (to, linked[to], status))
print('%d pages, %d other files they use, %d wrong' % (len(pages), len(linked), len(bad)))
print('\n'.join(bad))
sys.exit(bool(bad))
