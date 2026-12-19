"""Build the static Markdown endpoints from the six public HTML documents."""
from pathlib import Path
from urllib.parse import urljoin, urlsplit
import json
import re

from bs4 import BeautifulSoup
from markdownify import MarkdownConverter

ROOT = Path(__file__).resolve().parents[1]
SITE = 'https://bitaid-whitepaper.pages.dev/'
PAGES = {
    'index.html': 'bitaid_v6_whitepaper.md',
    'bitaid_v6_specification.html': 'bitaid_v6_specification.md',
    'bitaid_v6_foundations.html': 'bitaid_v6_foundations.md',
    'BitaidGuide/index.html': 'BitaidGuide.md',
    'brief/index.html': 'brief.md',
    'brief/es/index.html': 'brief_es.md',
}

class Converter(MarkdownConverter):
    def convert_td(self, el, text, parent_tags):
        return super().convert_td(el, text.replace('|', r'\|'), parent_tags)
    def convert_th(self, el, text, parent_tags):
        return super().convert_th(el, text.replace('|', r'\|'), parent_tags)
    def convert_pre(self, el, text, parent_tags):
        return super().convert_pre(el, el.get_text(), parent_tags)

def convert(src, page):
    soup = BeautifulSoup(src, 'html.parser')
    body = soup.body
    for node in body.select('script, style, .ai-links, nav.docs, .skip, header nav, button, noscript, div[aria-hidden=true], #mdg-controls, #mdg-legend'):
        node.decompose()
    url = SITE + page.removesuffix('index.html')
    for cite in body.select('blockquote cite'):
        cite.insert_before(' — ')
    for graph in body.select('#mdg-container'):
        link = soup.new_tag('a', href=url+'#mdg-container')
        link.string = 'Interactive graph'
        graph.replace_with(link)
    ids = {e['id'] for e in body.select('[id]')}
    for a in body.select('a[href]'):
        ref = urlsplit(urljoin(url, a['href']))
        if ref.netloc != urlsplit(SITE).netloc:
            continue
        path = ref.path.lstrip('/')
        if not path or path.endswith('/'):
            path += 'index.html'
        if path == 'bitaid_v6_whitepaper.html':
            path = 'index.html'
        if path in PAGES:
            if path == page and ref.fragment and ref.fragment not in ids:
                a.unwrap()
                continue
            a['href'] = (SITE + 'ai/' + PAGES[path]) + ('#'+ref.fragment if ref.fragment else '')
    for svg in body.select('svg'):
        label = svg.get('aria-label')
        if label:
            h = svg.find_previous(['h2','h3','h4'], id=True)
            link = soup.new_tag('a', href=url + ('#'+h['id'] if h else ''))
            link.string = 'Figure — ' + label
            p = soup.new_tag('p')
            p.append(link)
            svg.replace_with(p)
        else:
            svg.decompose()
    anchors = {}
    for i, h in enumerate(body.select('main[id],h1[id],h2[id],h3[id],h4[id],h5[id],h6[id]')):
        key = 'BITAIDANCHOR%06dEND' % i
        if re.fullmatch(r'[\w.:-]+',h['id']):
            anchors[key] = '<a id="' + h['id'] + '"></a>'
            p = soup.new_tag('p')
            p.string = key
            h.insert_before(p)
    md = Converter(heading_style='ATX', bullets='-', escape_underscores=False,
                   code_language_callback=lambda e:'json' if 'json' in e.get('class',[]) else '').convert_soup(body)
    md = re.sub('BITAIDANCHOR[0-9]+END', lambda m: anchors[m[0]], md)
    if not re.search(r'^# ',md,re.M) or len(md)<1000:
        raise ValueError('Incomplete conversion of '+page)
    for block in re.findall(r'^```json\n(.*?)\n```', md, re.M | re.S):
        json.loads(block)
    return md.strip() + '\n'


DOCUMENTS = [
    ('Whitepaper', 'Start here for the mechanism and its rationale.'),
    ('Specification', 'Protocol rules, draft designs, open problems and test results.'),
    ('Foundations', 'Economic arguments, objections and references.'),
    ('Guide', 'A plain-language walkthrough.'),
    ('Brief', 'A short introduction in English.'),
    ('Resumen', 'Introducción breve en español.'),
]


def build():
    files = {}
    index = ['# Bitaid', '', '> Peer-to-peer emergency response on Bitcoin.',
             '', '## Documents', '']
    full = []
    for (page, name), (title, description) in zip(PAGES.items(), DOCUMENTS):
        source = (ROOT / page).read_text(encoding='utf8')
        path = 'ai/' + name
        if f'href="/{path}" download' not in source:
            raise ValueError(f'Missing Markdown link in {page}')
        md = convert(source, page)
        # Links also work when a reader saves the file outside the site.
        md = md.replace('](#', '](' + SITE + path + '#')
        files[path] = md
        index.append(f'- [{title}]({SITE}{path}): {description}')
        full.append(md)
    index.extend([f'- [All six documents]({SITE}llms-full.txt)', '',
                  '## Specification by section', ''])
    spec = files['ai/bitaid_v6_specification.md']
    headings = list(re.finditer(r'^<a id="([^"]+)"></a>\s*^## (.+)$', spec, re.M))
    if len(headings) != spec.count('\n## ') or len(headings) < 20:
        raise ValueError('Check the specification heading structure')
    for i, heading in enumerate(headings):
        anchor, title = heading.groups()
        if not re.fullmatch(r'[a-z0-9-]+', anchor):
            raise ValueError(anchor)
        slug = {'s3':'3-escrow', 's10':'10-arbitration', 's11':'11-verdict-checklists',
                's12':'12-forfeiture'}.get(anchor, anchor)
        path = f'ai/spec/{slug}.md'
        if path in files:
            raise ValueError(f'Duplicate section {path}')
        end = headings[i+1].start() if i+1 < len(headings) else len(spec)
        section = spec[heading.start():end].strip()
        files[path] = (f'# Bitaid Specification\n\n[HTML source]({SITE}bitaid_v6_specification.html#{anchor})'
                       f' · [Document index]({SITE}llms.txt)\n\n{section}\n')
        index.append(f'- [{title}]({SITE}{path})')
    files['llms.txt'] = '\n'.join(index) + '\n'
    files['llms-full.txt'] = '\n---\n\n'.join(full)
    for path, data in files.items():
        target = ROOT / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data.encode('utf8'))
    for old in (ROOT / 'ai/spec').glob('*.md'):
        if old.relative_to(ROOT).as_posix() not in files:
            old.unlink()
    print(f'Generated {len(full)} documents, {len(headings)} sections, index and combined download.')


if __name__ == '__main__':
    build()
