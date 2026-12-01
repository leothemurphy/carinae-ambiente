#!/usr/bin/python3
"""Pastas do CarinaeOS no modelo do Ubuntu (Yaru), em cinza-escuro com o roxo do lótus.
   python3 yaru.py <folders.svg do Yaru> <WhiteSur places/scalable> <lotus.svg> <pasta de saída>"""
import copy
import os
import re
import sys
import xml.etree.ElementTree as ET

FOLHA, WS, LOTUS, SAIDA = sys.argv[1:5]
SVG = 'http://www.w3.org/2000/svg'
INK = 'http://www.inkscape.org/namespaces/inkscape'
XL = 'http://www.w3.org/1999/xlink'
for p, u in (('', SVG), ('inkscape', INK), ('xlink', XL),
             ('sodipodi', 'http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd')):
    ET.register_namespace(p, u)
L = '{%s}label' % INK

FUNDO = '#26262b'        # o cinza-escuro da pasta
ESCURO = '#6d28d9'       # as sombras e o lado de trás: roxo fundo
PICTO = '#c4b5fd'        # o desenho em cima: o roxo do lótus
PICTO_ESC = '#7c3aed'

arv = ET.parse(FOLHA)
raiz = arv.getroot()
defs = [e for e in raiz if e.tag == '{%s}defs' % SVG]
icones = {}
for g in raiz:
    if g.tag != '{%s}g' % SVG:
        continue
    nome = g.attrib.get(L, '')
    if nome == 'folder (clone source)':
        nome = 'folder'
    m = re.search(r'translate\(([-\d.e]+),\s*([-\d.e]+)\)', g.attrib.get('transform', ''))
    tx, ty = (float(m.group(1)), float(m.group(2))) if m else (0.0, 0.0)
    icones[nome] = (g, tx, ty)


def cores(elem, no_picto):
    for e in elem.iter():
        for at in ('style', 'fill', 'stroke', 'stop-color', 'flood-color'):
            v = e.attrib.get(at)
            if not v:
                continue
            if no_picto:
                v = re.sub('#00ff03', PICTO, v, flags=re.I)
                v = re.sub('#008502', PICTO_ESC, v, flags=re.I)
            else:
                v = re.sub('#00ff03', FUNDO, v, flags=re.I)
                v = re.sub('#008502', ESCURO, v, flags=re.I)
            e.attrib[at] = v


def montar(g, tx, ty, extra=None):
    g = copy.deepcopy(g)
    for filho in list(g):
        rot = filho.attrib.get(L, '')
        if rot == 'Baseplate':
            g.remove(filho)
        else:
            cores(filho, rot == 'Pictogram')
    novo = ET.Element('{%s}svg' % SVG, {'width': '256', 'height': '256',
                                         'viewBox': '%g %g 256 256' % (tx + 24, ty + 28)})
    # só as definições (degradês, filtros, recortes) que este ícone usa, e as que elas usam
    pordid = {}
    for d in defs:
        for e in d.iter():
            if 'id' in e.attrib:
                pordid[e.attrib['id']] = e
    def refs(el):
        txt = ET.tostring(el, encoding='unicode')
        return set(re.findall(r'url\(#([^)]+)\)', txt)) | set(re.findall(r'href="#([^"]+)"', txt))
    precisa, fila = set(), list(refs(g) | (refs(extra) if extra is not None else set()))
    while fila:
        i = fila.pop()
        if i in precisa or i not in pordid:
            continue
        precisa.add(i)
        fila.extend(refs(pordid[i]))
    nd = ET.SubElement(novo, '{%s}defs' % SVG)
    for d in defs:
        for e in d:
            if e.attrib.get('id') in precisa:
                e2 = copy.deepcopy(e)
                cores(e2, False)
                nd.append(e2)
    novo.append(g)
    if extra is not None:
        extra.attrib['transform'] = 'translate(%g %g) ' % (tx, ty) + extra.attrib.get('transform', '')
        novo.append(extra)
    return novo


def lotus_marca():
    """O lótus (desenhado a traço) gravado fundo na frente da pasta: sombra por cima, luz por baixo."""
    t = ET.parse(LOTUS).getroot()
    vb = [float(x) for x in t.attrib['viewBox'].split()]
    formas = [e for e in t.iter() if e.tag.split('}')[1] == 'path']
    g = ET.Element('{%s}g' % SVG)
    lado = 132.0
    esc = lado / max(vb[2], vb[3])
    cx, cy = 24 + 128, 28 + 150            # o centro da frente da pasta
    base = 'translate(%g %g) scale(%g) translate(%g %g)' % (cx - lado / 2, cy - lado / 2, esc, -vb[0], -vb[1])
    # (deslocamento, cor, opacidade, largura do traço): a sombra dentro do sulco, a luz na borda de baixo,
    # o fundo do sulco, e um fio roxo do lótus no fundo
    for dy, cor, op, w in ((-2.2, '#000000', '0.75', 3.4), (2.4, '#ffffff', '0.14', 3.0),
                           (0.0, '#151318', '1', 3.0), (0.4, PICTO, '0.30', 1.2)):
        camada = ET.SubElement(g, '{%s}g' % SVG, {
            'transform': 'translate(0 %g) ' % dy + base, 'opacity': op, 'fill': 'none', 'stroke': cor,
            'stroke-width': str(w), 'stroke-linecap': 'round', 'stroke-linejoin': 'round'})
        for f in formas:
            c = ET.SubElement(camada, '{%s}path' % SVG, {'d': f.attrib['d']})
            if 'fill' in f.attrib and f.attrib['fill'] != 'none':
                c.attrib['fill'] = cor
                c.attrib['fill-opacity'] = '0.35'
    return g


def glifo_whitesur(nome):
    """O desenho de uma pasta do WhiteSur (seta, nota, logótipo…), para pôr como carimbo numa pasta Yaru."""
    try:
        svg = open(os.path.realpath(os.path.join(WS, nome + '.svg')), encoding='utf-8').read()
    except OSError:
        return None
    i = svg.find('fill="#fff" opacity=".1"')
    if i == -1:
        return None
    cauda = svg[i:]
    els = re.findall(r'<(?:path|circle|rect|ellipse)\b[^>]*opacity="\.15"[^>]*/>', cauda)
    if not els:
        return None
    g = ET.Element('{%s}g' % SVG)
    # o WhiteSur desenha em 16.933; o desenho dele fica ~ entre 5.5 e 12.7: centrado na frente da pasta Yaru
    s = 256 / 16.933 * 0.92
    base = 'translate(%g %g) scale(%g) translate(-8.4665 -9.2)' % (24 + 128, 28 + 158, s)
    for dy, cor, op in ((-2.5, PICTO_ESC, '0.9'), (2.0, '#ffffff', '0.10'), (0.0, PICTO, '1')):
        camada = ET.SubElement(g, '{%s}g' % SVG, {'transform': 'translate(0 %g) ' % dy + base, 'opacity': op})
        for e in els:
            traco = ' stroke=' in e
            e = re.sub(r'\s(fill|color|class|opacity|style|stroke)="[^"]*"', '', e)
            el = ET.fromstring(e.replace('<path', '<path xmlns="%s"' % SVG, 1).replace('<circle', '<circle xmlns="%s"' % SVG, 1)
                               .replace('<rect', '<rect xmlns="%s"' % SVG, 1).replace('<ellipse', '<ellipse xmlns="%s"' % SVG, 1))
            if traco:
                el.attrib['stroke'] = cor
                el.attrib['fill'] = 'none'
            else:
                el.attrib['fill'] = cor
            camada.append(el)
    return g


os.makedirs(SAIDA, exist_ok=True)
YARU = {   # os nomes do sistema -> a pasta do Yaru
    'folder': 'folder', 'folder-open': 'folder-open', 'folder-music': 'folder-music', 'folder-publicshare': 'folder-publicshare',
    'folder-remote': 'folder-remote', 'folder-dropbox': 'folder-dropbox', 'folder-documents': 'folder-documents',
    'folder-download': 'folder-download', 'folder-downloads': 'folder-download', 'folder-templates': 'folder-templates',
    'user-home': 'user-home', 'folder-home': 'user-home', 'folder-videos': 'folder-videos', 'folder-video': 'folder-videos',
    'folder-pictures': 'folder-pictures', 'folder-images': 'folder-pictures', 'folder-photos': 'folder-pictures',
    'folder-picture': 'folder-pictures', 'folder-photo': 'folder-pictures', 'user-desktop': 'user-desktop',
    'folder-desktop': 'user-desktop', 'desktop': 'user-desktop', 'folder-documents-open': 'folder-documents',
    'folder-download-open': 'folder-download', 'folder-music-open': 'folder-music', 'folder-pictures-open': 'folder-pictures',
    'folder-publicshare-open': 'folder-publicshare', 'folder-templates-open': 'folder-templates', 'folder-videos-open': 'folder-videos',
    'folder-remote-open': 'folder-remote', 'folder-network': 'folder-remote', 'network-workgroup': 'folder-remote',
}
nomes = sorted(n[:-4] for n in os.listdir(WS) if n.endswith('.svg')
               and '#46a2d7' in open(os.path.realpath(os.path.join(WS, n)), encoding='utf-8').read().lower())
feitos = {'yaru': 0, 'carimbo': 0, 'lotus': 0}
for nome in nomes:
    base_nome = nome[len('default-'):] if nome.startswith('default-') else nome
    if base_nome in YARU:
        g, tx, ty = icones[YARU[base_nome]]
        extra = lotus_marca() if YARU[base_nome] in ('folder', 'folder-open') else None
        doc = montar(g, tx, ty, extra)
        feitos['lotus' if extra is not None else 'yaru'] += 1
    else:
        gl = glifo_whitesur(nome)
        g, tx, ty = icones['folder']
        doc = montar(g, tx, ty, gl if gl is not None else lotus_marca())
        feitos['carimbo' if gl is not None else 'lotus'] += 1
    ET.ElementTree(doc).write(os.path.join(SAIDA, nome + '.svg'), encoding='utf-8', xml_declaration=False)
print(feitos)
