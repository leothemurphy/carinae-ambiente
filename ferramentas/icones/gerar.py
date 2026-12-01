#!/usr/bin/python3
"""CarinaeOS — ícones novos (proposta). Estilo: objetos 3D brilhantes, como brinquedos (Switch/ArtCraft),
num quadrado arredondado (squircle) com luz por cima. 256x256."""
import math, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'svg')
os.makedirs(OUT, exist_ok=True)


def squircle(cx=128, cy=128, r=112, n=5.0, pts=180):
    p = []
    for i in range(pts):
        t = 2 * math.pi * i / pts
        c, s = math.cos(t), math.sin(t)
        x = cx + r * math.copysign(abs(c) ** (2 / n), c)
        y = cy + r * math.copysign(abs(s) ** (2 / n), s)
        p.append('%.2f %.2f' % (x, y))
    return 'M' + ' L'.join(p) + ' Z'


SQ = squircle()


def base(c1, c2, c3=None, extra_defs='', corpo='', nome=''):
    c3 = c3 or c2
    return '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">
<defs>
  <linearGradient id="fundo" x1="0.1" y1="0" x2="0.9" y2="1">
    <stop offset="0" stop-color="%s"/><stop offset="0.55" stop-color="%s"/><stop offset="1" stop-color="%s"/>
  </linearGradient>
  <radialGradient id="luzTopo" cx="0.32" cy="0.06" r="0.85">
    <stop offset="0" stop-color="#fff" stop-opacity="0.45"/><stop offset="0.55" stop-color="#fff" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="aro" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff" stop-opacity="0.55"/><stop offset="0.25" stop-color="#fff" stop-opacity="0.08"/>
    <stop offset="1" stop-color="#000" stop-opacity="0.18"/>
  </linearGradient>
  <filter id="sombraBase" x="-20%%" y="-20%%" width="140%%" height="145%%">
    <feDropShadow dx="0" dy="5" stdDeviation="5" flood-color="#1a1030" flood-opacity="0.35"/>
  </filter>
  <filter id="sombra" x="-30%%" y="-30%%" width="160%%" height="170%%">
    <feDropShadow dx="0" dy="6" stdDeviation="6" flood-color="#160a30" flood-opacity="0.38"/>
  </filter>
  <filter id="sombraLeve" x="-30%%" y="-30%%" width="160%%" height="170%%">
    <feDropShadow dx="0" dy="3" stdDeviation="3" flood-color="#160a30" flood-opacity="0.28"/>
  </filter>
  %s
</defs>
<g filter="url(#sombraBase)"><path d="%s" fill="url(#fundo)"/></g>
<path d="%s" fill="url(#luzTopo)"/>
<path d="%s" fill="none" stroke="url(#aro)" stroke-width="2.5"/>
%s
</svg>
''' % (c1, c2, c3, extra_defs, SQ, SQ, SQ, corpo)


def brilho(id, op=0.7):
    return '<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="%s"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>' % (id, op)


icones = {}

# ---- Documentos: três pastas em leque (cinzento escuro com aba lótus), papéis coloridos a espreitar, lótus na da frente
icones['carinaeos-arquivos'] = base('#f6f1ff', '#e4d9ff', '#c9b6ff', extra_defs='''
  <linearGradient id="pasta" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a4458"/><stop offset="1" stop-color="#2b2735"/></linearGradient>
  <linearGradient id="pastaF" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5a5370"/><stop offset="1" stop-color="#34303f"/></linearGradient>
  <linearGradient id="aba" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#9a74ff"/><stop offset="1" stop-color="#7c4dff"/></linearGradient>
  <linearGradient id="lot" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c8b3ff"/><stop offset="1" stop-color="#8b5cff"/></linearGradient>
  ''' + brilho('br', 0.35), corpo='''
  <g filter="url(#sombra)">
    <!-- pasta de trás, inclinada -->
    <g transform="rotate(-9 128 150)">
      <path d="M58 86 q0-8 8-8 h38 q6 0 9 5 l6 9 h66 q8 0 8 8 v84 q0 8-8 8 H66 q-8 0-8-8 Z" fill="url(#pasta)"/>
    </g>
    <!-- papéis coloridos a espreitar -->
    <g transform="rotate(-4 128 140)">
      <rect x="78" y="70" width="86" height="96" rx="7" fill="#ffffff"/>
      <rect x="90" y="86" width="50" height="7" rx="3.5" fill="#7c4dff" opacity="0.85"/>
      <rect x="90" y="100" width="62" height="6" rx="3" fill="#cfc6e6"/>
      <rect x="90" y="112" width="56" height="6" rx="3" fill="#cfc6e6"/>
    </g>
    <g transform="rotate(7 150 140)">
      <rect x="112" y="64" width="80" height="94" rx="7" fill="#fff6d6"/>
      <circle cx="138" cy="92" r="11" fill="#ffb648"/>
      <path d="M118 140 l20-22 14 14 10-9 24 17 Z" fill="#4cc38a"/>
    </g>
    <!-- pasta da frente -->
    <path d="M44 112 q0-9 9-9 h44 q6 0 10 5 l7 9 h89 q9 0 9 9 v74 q0 10-10 10 H54 q-10 0-10-10 Z" fill="url(#pastaF)"/>
    <path d="M44 126 h168 v-1 q0-8-9-8 H118 l-7-9 q-4-5-10-5 H53 q-9 0-9 9 Z" fill="url(#aba)"/>
    <path d="M44 126 h168 v80 q0 10-10 10 H54 q-10 0-10-10 Z" fill="url(#pastaF)"/>
    <path d="M44 126 h168 v26 H44 Z" fill="url(#br)"/>
  </g>
  <!-- lótus gravada na pasta -->
  <g transform="translate(128 176) scale(1.05)" opacity="0.95">
    <path d="M0 14 C-6 2 -6 -10 0 -22 C6 -10 6 2 0 14 Z" fill="url(#lot)"/>
    <path d="M0 14 C-10 8 -20 -2 -22 -14 C-10 -12 -3 -4 0 14 Z" fill="url(#lot)" opacity="0.85"/>
    <path d="M0 14 C10 8 20 -2 22 -14 C10 -12 3 -4 0 14 Z" fill="url(#lot)" opacity="0.85"/>
    <path d="M0 15 C-14 15 -28 10 -34 2 C-20 0 -8 6 0 15 Z" fill="url(#lot)" opacity="0.6"/>
    <path d="M0 15 C14 15 28 10 34 2 C20 0 8 6 0 15 Z" fill="url(#lot)" opacity="0.6"/>
  </g>
''')

# ---- Juntar discos: três discos (cilindros) de cores diferentes que se unem num só, com um laço de luz
def disco(cx, cy, w, h, c1, c2, id):
    return '''<linearGradient id="%s" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="%s"/><stop offset="0.5" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>''' % (id, c2, c1, c2), \
        '''<g>
      <path d="M%d %d v%d a%d %d 0 0 0 %d 0 v-%d Z" fill="url(#%s)"/>
      <ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="%s"/>
      <ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="#fff" opacity="0.25"/>
      <circle cx="%d" cy="%d" r="%d" fill="#fff" opacity="0.9"/>
    </g>''' % (cx - w, cy, h, w, w * 0.32, 2 * w, h, id, cx, cy, w, w * 0.32, c1, cx, cy - 2, w * 0.7, w * 0.18, cx + w * 0.62, cy + h * 0.55, max(3, w // 10))

d1, g1 = disco(80, 132, 34, 34, '#ff8a65', '#d9502e', 'd1')
d2, g2 = disco(176, 132, 34, 34, '#4fc3f7', '#1f86c9', 'd2')
d3, g3 = disco(128, 96, 40, 40, '#b39bff', '#6b3df0', 'd3')
icones['carinaeos-juntar'] = base('#2b2340', '#1d1830', '#120e20', extra_defs=d1 + d2 + d3 + '''
  <linearGradient id="laco" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ff8a65"/><stop offset="0.5" stop-color="#b39bff"/><stop offset="1" stop-color="#4fc3f7"/></linearGradient>
  <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#b39bff" stop-opacity="0.55"/><stop offset="1" stop-color="#b39bff" stop-opacity="0"/></radialGradient>''', corpo='''
  <ellipse cx="128" cy="150" rx="100" ry="60" fill="url(#halo)"/>
  <g filter="url(#sombra)">''' + g1 + g2 + '''
    <!-- o laço que os junta -->
    <path d="M60 196 C 90 226, 166 226, 196 196" fill="none" stroke="url(#laco)" stroke-width="10" stroke-linecap="round"/>
    <path d="M80 178 L 80 196 M176 178 L 176 196" stroke="url(#laco)" stroke-width="8" stroke-linecap="round"/>''' + g3 + '''
  </g>
  <circle cx="128" cy="214" r="9" fill="#fff" filter="url(#sombraLeve)"/>
  <path d="M123 214 h10 M128 209 v10" stroke="#7c4dff" stroke-width="3.2" stroke-linecap="round"/>
''')

# ---- Restaurar: uma lótus dentro de uma seta circular que volta atrás (como um rebobinar)
icones['carinaeos-restaurar'] = base('#8f6bff', '#6a3ff0', '#3d1fb0', extra_defs='''
  <linearGradient id="seta" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#e3d9ff"/></linearGradient>
  <linearGradient id="lot2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd3f1"/><stop offset="1" stop-color="#ff7ac8"/></linearGradient>
  <radialGradient id="relog" cx="0.5" cy="0.45" r="0.55"><stop offset="0" stop-color="#ffffff" stop-opacity="0.32"/><stop offset="1" stop-color="#ffffff" stop-opacity="0.04"/></radialGradient>''', corpo='''
  <circle cx="128" cy="132" r="70" fill="url(#relog)"/>
  <g filter="url(#sombra)" transform="translate(256 0) scale(-1 1)">
    <path d="M196 132 A68 68 0 1 1 156 70" fill="none" stroke="url(#seta)" stroke-width="16" stroke-linecap="round"/>
    <path d="M140 46 L 178 62 L 150 92 Z" fill="#ffffff"/>
  </g>
  <!-- marcas do relógio -->
  <g fill="#ffffff" opacity="0.55">
    <circle cx="128" cy="84" r="4"/><circle cx="176" cy="132" r="4"/><circle cx="128" cy="180" r="4"/><circle cx="80" cy="132" r="4"/>
  </g>
  <g transform="translate(128 142)" filter="url(#sombraLeve)">
    <path d="M0 18 C-8 3 -8 -13 0 -28 C8 -13 8 3 0 18 Z" fill="url(#lot2)"/>
    <path d="M0 18 C-13 10 -26 -3 -28 -18 C-13 -15 -4 -5 0 18 Z" fill="url(#lot2)" opacity="0.88"/>
    <path d="M0 18 C13 10 26 -3 28 -18 C13 -15 4 -5 0 18 Z" fill="url(#lot2)" opacity="0.88"/>
    <path d="M0 19 C-18 19 -36 13 -44 3 C-26 0 -10 8 0 19 Z" fill="#fff" opacity="0.75"/>
    <path d="M0 19 C18 19 36 13 44 3 C26 0 10 8 0 19 Z" fill="#fff" opacity="0.75"/>
  </g>
''')

# ---- Terminal: um ecrã de vidro escuro com o cursor a brilhar e uma tecla grande por baixo
icones['carinaeos-terminal'] = base('#3b3f52', '#23252f', '#111218', extra_defs='''
  <linearGradient id="ecra" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1b1d27"/><stop offset="1" stop-color="#0d0e14"/></linearGradient>
  <linearGradient id="tecla" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fdfdff"/><stop offset="1" stop-color="#d9d7e6"/></linearGradient>
  <filter id="neon" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
  ''' + brilho('vid', 0.22), corpo='''
  <g filter="url(#sombra)">
    <rect x="40" y="52" width="176" height="122" rx="16" fill="url(#ecra)" stroke="#4a4e63" stroke-width="2"/>
    <circle cx="58" cy="68" r="5" fill="#ff5f57"/><circle cx="74" cy="68" r="5" fill="#febc2e"/><circle cx="90" cy="68" r="5" fill="#28c840"/>
    <rect x="42" y="54" width="172" height="40" rx="14" fill="url(#vid)"/>
  </g>
  <g filter="url(#neon)">
    <path d="M66 104 L 92 122 L 66 140" fill="none" stroke="#7dffb2" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>
    <rect x="104" y="134" width="46" height="10" rx="5" fill="#b39bff"/>
  </g>
  <!-- a tecla Enter, grande e fofa -->
  <g filter="url(#sombra)">
    <rect x="132" y="160" width="76" height="52" rx="14" fill="#8f86ad"/>
    <rect x="132" y="154" width="76" height="50" rx="14" fill="url(#tecla)"/>
    <path d="M186 168 v14 h-28 m8 -8 l-8 8 8 8" fill="none" stroke="#6b3df0" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
  </g>
''')

# ---- Configurações: duas rodas dentadas brilhantes (uma prateada, uma lótus) encaixadas
def roda(cx, cy, r, dentes, larg, id):
    pts = []
    for i in range(dentes * 2):
        a = math.pi * i / dentes
        rr = r if i % 2 == 0 else r * 0.80
        # dente com cantos
        a1, a2 = a - math.pi / dentes * larg, a + math.pi / dentes * larg
        pts.append('%.1f %.1f' % (cx + rr * math.cos(a1), cy + rr * math.sin(a1)))
        pts.append('%.1f %.1f' % (cx + rr * math.cos(a2), cy + rr * math.sin(a2)))
    return '<path d="M%s Z" fill="url(#%s)"/>' % (' L'.join(pts), id)

icones['carinaeos-configuracoes'] = base('#e3e7f3', '#b9bfd6', '#8a91ad', extra_defs='''
  <linearGradient id="prata" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.5" stop-color="#b8bdd0"/><stop offset="1" stop-color="#7d8299"/></linearGradient>
  <linearGradient id="lilas" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c7b3ff"/><stop offset="0.5" stop-color="#8b5cff"/><stop offset="1" stop-color="#5a2fd8"/></linearGradient>''', corpo='''
  <g filter="url(#sombra)">''' + roda(108, 110, 62, 10, 0.5, 'prata') + '''
    <circle cx="108" cy="110" r="32" fill="#8d92a8"/><circle cx="108" cy="110" r="26" fill="url(#prata)"/><circle cx="108" cy="110" r="12" fill="#5d6178"/>
  </g>
  <g filter="url(#sombra)">''' + roda(172, 176, 40, 8, 0.5, 'lilas') + '''
    <circle cx="172" cy="176" r="18" fill="#4a24b8"/><circle cx="172" cy="176" r="13" fill="url(#lilas)"/><circle cx="172" cy="176" r="6" fill="#2e1680"/>
  </g>
  <ellipse cx="94" cy="80" rx="22" ry="9" fill="#fff" opacity="0.45" transform="rotate(-30 94 80)"/>
''')

# ---- Órbita: um planeta brilhante com anel e uma luazinha
icones['carinaeos-orbita'] = base('#1b1540', '#2b1d6b', '#4a2bbf', extra_defs='''
  <radialGradient id="planeta" cx="0.35" cy="0.3" r="0.75"><stop offset="0" stop-color="#9ff3ff"/><stop offset="0.45" stop-color="#36b8e8"/><stop offset="1" stop-color="#1a3fa8"/></radialGradient>
  <linearGradient id="anel" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffd27a" stop-opacity="0.2"/><stop offset="0.5" stop-color="#ffb648"/><stop offset="1" stop-color="#ff7a59" stop-opacity="0.3"/></linearGradient>
  <radialGradient id="lua" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#c9b8ff"/></radialGradient>''', corpo='''
  <g fill="#fff"><circle cx="60" cy="64" r="2.5"/><circle cx="196" cy="58" r="2"/><circle cx="212" cy="120" r="1.6"/><circle cx="48" cy="170" r="1.8"/><circle cx="90" cy="40" r="1.4"/></g>
  <g filter="url(#sombra)">
    <path d="M44 150 C 40 128, 216 92, 214 112" fill="none" stroke="url(#anel)" stroke-width="12" stroke-linecap="round"/>
    <circle cx="128" cy="130" r="58" fill="url(#planeta)"/>
    <path d="M78 104 C 100 110, 150 98, 178 108" fill="none" stroke="#fff" stroke-width="7" opacity="0.25" stroke-linecap="round"/>
    <path d="M74 140 C 110 150, 150 138, 184 146" fill="none" stroke="#0e2a7a" stroke-width="8" opacity="0.25" stroke-linecap="round"/>
    <path d="M214 112 C 218 140, 52 186, 44 150" fill="none" stroke="url(#anel)" stroke-width="12" stroke-linecap="round"/>
    <ellipse cx="104" cy="98" rx="20" ry="11" fill="#fff" opacity="0.45" transform="rotate(-25 104 98)"/>
  </g>
  <circle cx="196" cy="186" r="16" fill="url(#lua)" filter="url(#sombraLeve)"/>
''')

exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'icones2.py')).read())

for n, svg in icones.items():
    open(os.path.join(OUT, n + '.svg'), 'w').write(svg)
print('\n'.join(icones))
