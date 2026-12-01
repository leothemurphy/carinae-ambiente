# (continua gerar.py: os restantes ícones do CarinaeOS)
def lg(id, c1, c2, x2=0, y2=1):
    return '<linearGradient id="%s" x1="0" y1="0" x2="%s" y2="%s"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (id, x2, y2, c1, c2)


def rg(id, c1, c2, cx=0.35, cy=0.3, r=0.8):
    return '<radialGradient id="%s" cx="%s" cy="%s" r="%s"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>' % (id, cx, cy, r, c1, c2)


def lotus(x, y, esc, fill, op=1.0):
    return ('<g transform="translate(%s %s) scale(%s)" opacity="%s">'
            '<path d="M0 14 C-6 2 -6 -10 0 -22 C6 -10 6 2 0 14 Z" fill="%s"/>'
            '<path d="M0 14 C-10 8 -20 -2 -22 -14 C-10 -12 -3 -4 0 14 Z" fill="%s" opacity="0.85"/>'
            '<path d="M0 14 C10 8 20 -2 22 -14 C10 -12 3 -4 0 14 Z" fill="%s" opacity="0.85"/>'
            '<path d="M0 15 C-14 15 -28 10 -34 2 C-20 0 -8 6 0 15 Z" fill="%s" opacity="0.6"/>'
            '<path d="M0 15 C14 15 28 10 34 2 C20 0 8 6 0 15 Z" fill="%s" opacity="0.6"/></g>') % (x, y, esc, op, fill, fill, fill, fill, fill)


# Atualizações: caixa de cartão com um selo verde de atualizar
icones['carinaeos-atualizacoes'] = base('#d6f7e6', '#8fe0b5', '#3fb47c', extra_defs=lg('cx1', '#f3c78d', '#d79a52') + lg('cx2', '#e0ad6b', '#b97a36') + lg('cx3', '#ffe0ae', '#f0bd7a') + rg('selo', '#7dffb2', '#13a45b'), corpo='''
  <g filter="url(#sombra)">
    <path d="M58 112 L128 84 L198 112 L198 182 L128 212 L58 182 Z" fill="url(#cx1)"/>
    <path d="M128 140 L198 112 L198 182 L128 212 Z" fill="url(#cx2)"/>
    <path d="M58 112 L128 84 L198 112 L128 140 Z" fill="url(#cx3)"/>
    <path d="M93 98 L163 126 L163 150 L150 145 L150 128 L82 102 Z" fill="#fff" opacity="0.55"/>
  </g>
  <g filter="url(#sombra)">
    <circle cx="176" cy="84" r="38" fill="url(#selo)"/>
    <path d="M196 84 A20 20 0 1 1 186 66" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>
    <path d="M178 54 L196 62 L182 76 Z" fill="#fff"/>
    <ellipse cx="164" cy="64" rx="14" ry="6" fill="#fff" opacity="0.35" transform="rotate(-30 164 64)"/>
  </g>''')

# Bem-vindo: uma lótus grande e brilhante com estrelinhas
icones['carinaeos-boasvindas'] = base('#ffb8e1', '#c77dff', '#6a3ff0', extra_defs=lg('pet', '#ffffff', '#ffc4ec') + lg('pet2', '#ffe3f6', '#ff8fd2'), corpo=
    '<g filter="url(#sombra)">' + lotus(128, 150, 3.2, 'url(#pet)') + '</g>' + lotus(128, 150, 2.0, 'url(#pet2)', 0.9) + '''
  <g fill="#fff">
    <path d="M58 70 l4 10 10 4 -10 4 -4 10 -4 -10 -10 -4 10 -4 Z"/>
    <path d="M196 56 l3 8 8 3 -8 3 -3 8 -3 -8 -8 -3 8 -3 Z" opacity="0.9"/>
    <path d="M204 150 l2.5 6 6 2.5 -6 2.5 -2.5 6 -2.5 -6 -6 -2.5 6 -2.5 Z" opacity="0.8"/>
  </g>''')

# Calculadora: calculadora de brincar com teclas coloridas
teclas = ''
cores = ['#ffffff', '#ffffff', '#ffffff', '#ff7a59', '#ffffff', '#ffffff', '#ffffff', '#ff7a59', '#ffffff', '#ffffff', '#ffffff', '#7c4dff']
for k, c in enumerate(cores):
    x = 82 + (k % 4) * 25
    y = 128 + (k // 4) * 25
    sombraT = '#c9c2d9' if c == '#ffffff' else ('#5a2fd8' if c == '#7c4dff' else '#c94a2e')
    teclas += '<rect x="%d" y="%d" width="20" height="20" rx="6" fill="%s"/><rect x="%d" y="%d" width="20" height="18" rx="6" fill="%s"/>' % (x, y + 2, sombraT, x, y, c)
icones['carinaeos-calculadora'] = base('#ffe2b8', '#ffb35c', '#f07c1e', extra_defs=lg('corpoC', '#3b3550', '#221e30') + lg('visor', '#b8ffd9', '#6fe0a5'), corpo='''
  <g filter="url(#sombra)">
    <rect x="70" y="52" width="116" height="164" rx="22" fill="url(#corpoC)"/>
    <rect x="72" y="54" width="112" height="30" rx="20" fill="#fff" opacity="0.08"/>
    <rect x="82" y="68" width="92" height="44" rx="10" fill="url(#visor)"/>
    <path d="M150 86 h18" stroke="#1d6b45" stroke-width="5" stroke-linecap="round" opacity="0.8"/>
    <path d="M150 96 h18" stroke="#1d6b45" stroke-width="5" stroke-linecap="round" opacity="0.8"/>
    <rect x="92" y="84" width="38" height="8" rx="4" fill="#1d6b45" opacity="0.5"/>
  </g>''' + teclas)

# Calendário: bloco com argolas e a folha a levantar
cal = ''
for k in range(12):
    x = 78 + (k % 4) * 27
    y = 122 + (k // 4) * 24
    cal += '<rect x="%d" y="%d" width="18" height="15" rx="4" fill="%s"/>' % (x, y, '#ff5a5f' if k == 6 else '#e6e1f2')
icones['carinaeos-calendario'] = base('#ffd6d6', '#ff8a8a', '#e5484d', extra_defs=lg('folha', '#ffffff', '#f1ecfa') + lg('topoC', '#ff6b6b', '#d63040'), corpo='''
  <g filter="url(#sombra)">
    <rect x="62" y="66" width="132" height="146" rx="18" fill="#d8d1e8"/>
    <rect x="62" y="60" width="132" height="146" rx="18" fill="url(#folha)"/>
    <path d="M62 78 q0-18 18-18 h96 q18 0 18 18 v24 H62 Z" fill="url(#topoC)"/>
    <rect x="64" y="62" width="128" height="16" rx="12" fill="#fff" opacity="0.25"/>''' + cal + '''
  </g>
  <g filter="url(#sombraLeve)">
    <rect x="92" y="46" width="12" height="30" rx="6" fill="#4a4458"/><rect x="152" y="46" width="12" height="30" rx="6" fill="#4a4458"/>
    <rect x="94" y="48" width="4" height="22" rx="2" fill="#fff" opacity="0.4"/><rect x="154" y="48" width="4" height="22" rx="2" fill="#fff" opacity="0.4"/>
  </g>
  <path d="M194 176 q-22 4 -32 30 h14 q18 0 18-18 Z" fill="#cfc5e6" filter="url(#sombraLeve)"/>''')

# Captura: câmara de brincar com lente brilhante e cantos de recorte
icones['carinaeos-captura'] = base('#bfeaff', '#5cc2f2', '#1f86c9', extra_defs=lg('cam', '#ffffff', '#d9e2f2') + rg('lente', '#9ff3ff', '#1a3fa8', 0.35, 0.3, 0.75) + lg('aroL', '#5b6178', '#2b2f40'), corpo='''
  <g filter="url(#sombra)">
    <rect x="96" y="70" width="40" height="22" rx="8" fill="#d6dbe8"/>
    <rect x="48" y="84" width="160" height="114" rx="24" fill="url(#cam)"/>
    <rect x="48" y="84" width="160" height="30" rx="24" fill="#fff" opacity="0.5"/>
    <rect x="164" y="96" width="26" height="12" rx="6" fill="#ff7a59"/>
    <circle cx="128" cy="144" r="44" fill="url(#aroL)"/>
    <circle cx="128" cy="144" r="32" fill="url(#lente)"/>
    <circle cx="128" cy="144" r="14" fill="#0b1a4a"/>
    <ellipse cx="116" cy="130" rx="10" ry="6" fill="#fff" opacity="0.7" transform="rotate(-30 116 130)"/>
  </g>
  <g stroke="#fff" stroke-width="7" stroke-linecap="round" fill="none" opacity="0.9">
    <path d="M30 70 v-24 h24"/><path d="M226 70 v-24 h-24"/><path d="M30 186 v24 h24"/><path d="M226 186 v24 h-24"/>
  </g>''')

# Casa: casinha 3D com telhado vermelho e a janela acesa
icones['carinaeos-casa'] = base('#c8f7ec', '#6fdcc0', '#1fa889', extra_defs=lg('parede', '#fff8ec', '#f0dcc0') + lg('paredeL', '#e8d0b0', '#cfae85') + lg('telh', '#ff7a6b', '#d9443a') + lg('telhL', '#d9443a', '#a92d26') + lg('jan', '#fff3a8', '#ffc44a'), corpo='''
  <ellipse cx="128" cy="210" rx="84" ry="12" fill="#0f6b55" opacity="0.25"/>
  <g filter="url(#sombra)">
    <rect x="164" y="74" width="16" height="34" rx="3" fill="#a92d26"/>
    <path d="M64 124 L128 92 L128 206 L64 194 Z" fill="url(#paredeL)"/>
    <path d="M128 92 L196 124 L196 194 L128 206 Z" fill="url(#parede)"/>
    <path d="M52 130 L128 60 L136 70 L64 138 Z" fill="url(#telhL)"/>
    <path d="M128 60 L208 130 L196 138 L136 70 Z" fill="url(#telh)"/>
    <rect x="146" y="132" width="32" height="28" rx="5" fill="url(#jan)"/>
    <path d="M162 132 v28 M146 146 h32" stroke="#e8a530" stroke-width="3"/>
    <path d="M82 202 v-42 q0-12 12-12 q12 0 12 12 v40 Z" fill="#7c4dff"/>
    <circle cx="100" cy="180" r="3" fill="#ffd86b"/>
  </g>''')

# Central: interruptores fofos
icones['carinaeos-central'] = base('#e3d9ff', '#a98bff', '#6b3df0', extra_defs=lg('pill', '#ffffff', '#e6e0f5'), corpo='''
  <g filter="url(#sombra)">
    <rect x="50" y="62" width="156" height="56" rx="28" fill="#34c77b"/><rect x="50" y="62" width="156" height="22" rx="22" fill="#fff" opacity="0.25"/>
    <circle cx="178" cy="90" r="22" fill="url(#pill)"/>
    <rect x="50" y="138" width="156" height="56" rx="28" fill="#4a4458"/><rect x="50" y="138" width="156" height="22" rx="22" fill="#fff" opacity="0.12"/>
    <circle cx="78" cy="166" r="22" fill="url(#pill)"/>
  </g>
  <circle cx="178" cy="90" r="6" fill="#34c77b"/><circle cx="78" cy="166" r="6" fill="#bdb5cc"/>''')

# Comando: lupa 3D
icones['carinaeos-comando'] = base('#ead9ff', '#b48cff', '#7c4dff', extra_defs=rg('vidroL', '#ffffff', '#cfe9ff') + lg('cabo', '#ff9a5c', '#d9502e') + lg('aroM', '#5b5470', '#2b2735'), corpo='''
  <g filter="url(#sombra)">
    <path d="M150 150 L204 204" stroke="url(#cabo)" stroke-width="30" stroke-linecap="round"/>
    <path d="M156 156 L198 198" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity="0.3"/>
    <circle cx="110" cy="110" r="62" fill="url(#aroM)"/>
    <circle cx="110" cy="110" r="48" fill="url(#vidroL)" opacity="0.95"/>
    <path d="M80 94 a36 36 0 0 1 30 -22" stroke="#fff" stroke-width="10" stroke-linecap="round" fill="none"/>
  </g>''')

# Compactador: caixa com fecho-éclair
dentes = ''.join('<rect x="%d" y="%d" width="10" height="6" rx="2" fill="#efe9f7"/>' % (122 + (k % 2) * 6 - 3, 140 + k * 8) for k in range(8))
icones['carinaeos-compactador'] = base('#f6dfc4', '#d9a870', '#9c6430', extra_defs=lg('cart', '#f4c98f', '#d8994f') + lg('cartE', '#d29a56', '#ab6f30') + lg('cartT', '#ffe1b3', '#f1bd78'), corpo='''
  <g filter="url(#sombra)">
    <path d="M52 104 L128 74 L204 104 L204 184 L128 216 L52 184 Z" fill="url(#cart)"/>
    <path d="M52 104 L128 134 L128 216 L52 184 Z" fill="url(#cartE)"/>
    <path d="M52 104 L128 74 L204 104 L128 134 Z" fill="url(#cartT)"/>
    <path d="M90 89 L166 119" stroke="#8a5a25" stroke-width="3" opacity="0.35"/>
  </g>
  <rect x="117" y="136" width="22" height="72" rx="6" fill="#5b4a8a"/>''' + dentes + '''
  <g filter="url(#sombraLeve)"><rect x="114" y="196" width="28" height="22" rx="7" fill="#7c4dff"/><circle cx="128" cy="210" r="4" fill="#fff"/></g>''')

# Emojis: carinha 3D com bochechas
icones['carinaeos-emojis'] = base('#fff2b3', '#ffd24a', '#f5a524', extra_defs=rg('cara', '#fff27a', '#ffb31a', 0.38, 0.3, 0.8), corpo='''
  <g filter="url(#sombra)">
    <circle cx="128" cy="132" r="80" fill="url(#cara)"/>
    <ellipse cx="102" cy="92" rx="30" ry="14" fill="#fff" opacity="0.5" transform="rotate(-25 102 92)"/>
  </g>
  <ellipse cx="98" cy="122" rx="10" ry="14" fill="#4a2b12"/><ellipse cx="158" cy="122" rx="10" ry="14" fill="#4a2b12"/>
  <circle cx="101" cy="117" r="3.5" fill="#fff"/><circle cx="161" cy="117" r="3.5" fill="#fff"/>
  <path d="M90 152 q38 42 76 0 q-38 14 -76 0 Z" fill="#7a2d12"/><path d="M106 168 q22 12 44 0 q-22 -6 -44 0 Z" fill="#ff6b8a"/>
  <ellipse cx="78" cy="152" rx="13" ry="8" fill="#ff7a8a" opacity="0.55"/><ellipse cx="178" cy="152" rx="13" ry="8" fill="#ff7a8a" opacity="0.55"/>''')

# Energia: pilha 3D com um raio
icones['carinaeos-energia'] = base('#efffb8', '#b9ef4a', '#6fb51f', extra_defs=lg('pilha', '#3b3550', '#221e30') + lg('carga', '#9dff6e', '#2fc46a') + lg('raio', '#fff59a', '#ffc21a'), corpo='''
  <g filter="url(#sombra)">
    <rect x="40" y="84" width="156" height="94" rx="20" fill="url(#pilha)"/>
    <rect x="196" y="112" width="18" height="38" rx="6" fill="#4a4458"/>
    <rect x="52" y="96" width="116" height="70" rx="12" fill="url(#carga)"/>
    <rect x="52" y="96" width="116" height="24" rx="12" fill="#fff" opacity="0.3"/>
  </g>
  <path d="M136 50 L98 138 H126 L112 210 L168 114 H138 L156 50 Z" fill="url(#raio)" stroke="#e08a00" stroke-width="3" stroke-linejoin="round" filter="url(#sombra)"/>''')

# Escudo: prateado e verde com o visto
icones['carinaeos-escudo'] = base('#c9f5d8', '#5fd68f', '#1f9e55', extra_defs=lg('esc1', '#ffffff', '#c8cde0', 1, 1) + lg('esc2', '#5df29a', '#14a04f'), corpo='''
  <g filter="url(#sombra)">
    <path d="M128 40 L200 66 V126 C200 172 168 202 128 218 C88 202 56 172 56 126 V66 Z" fill="url(#esc1)"/>
    <path d="M128 56 L186 77 V126 C186 162 162 188 128 202 C94 188 70 162 70 126 V77 Z" fill="url(#esc2)"/>
    <path d="M128 56 L186 77 V100 Q128 120 70 100 V77 Z" fill="#fff" opacity="0.25"/>
  </g>
  <path d="M98 128 L120 150 L162 104" fill="none" stroke="#fff" stroke-width="16" stroke-linecap="round" stroke-linejoin="round" filter="url(#sombraLeve)"/>''')


# Fotos: polaroides empilhadas
def polaroide(rot, cx, cy, ceu, sol, monte):
    return ('<g transform="rotate(%s %s %s)" filter="url(#sombra)">'
            '<rect x="%s" y="%s" width="112" height="124" rx="8" fill="#ffffff"/>'
            '<rect x="%s" y="%s" width="96" height="84" rx="4" fill="%s"/>'
            '<circle cx="%s" cy="%s" r="12" fill="%s"/>'
            '<path d="M%s %s l30 -34 22 22 14 -12 30 24 Z" fill="%s"/></g>') % (
        rot, cx, cy, cx - 56, cy - 62, cx - 48, cy - 54, ceu, cx + 22, cy - 30, sol, cx - 48, cy + 30, monte)


icones['carinaeos-fotos'] = base('#c8f7f0', '#6fd9cf', '#1fa3a8', corpo=polaroide(-12, 104, 128, '#ffd6e8', '#ff8a65', '#c77dff') + polaroide(9, 150, 136, '#bfe8ff', '#ffd24a', '#34c77b'))

# Manual: livro aberto com marcador
icones['carinaeos-manual'] = base('#d9e2ff', '#8ea8ff', '#4a5be8', extra_defs=lg('pagE', '#ffffff', '#e9e6f5', 1, 0) + lg('pagD', '#f3f1fb', '#ffffff', 1, 0) + lg('capa', '#7c4dff', '#4a24b8'), corpo='''
  <g filter="url(#sombra)">
    <path d="M36 82 Q84 64 128 86 Q172 64 220 82 V196 Q172 180 128 202 Q84 180 36 196 Z" fill="url(#capa)"/>
    <path d="M44 74 Q88 58 126 80 V190 Q88 172 44 186 Z" fill="url(#pagE)"/>
    <path d="M130 80 Q168 58 212 74 V186 Q168 172 130 190 Z" fill="url(#pagD)"/>
  </g>
  <g stroke="#c9c2e0" stroke-width="5" stroke-linecap="round" fill="none"><path d="M62 100 Q86 92 110 102"/><path d="M62 120 Q86 112 110 122"/><path d="M62 140 Q86 132 110 142"/>
  <path d="M146 102 Q170 92 194 100"/><path d="M146 122 Q170 112 194 120"/></g>
  <path d="M176 66 V128 L186 118 L196 128 V62 Z" fill="#ff5a5f" filter="url(#sombraLeve)"/>''')

# Monitor: um velocímetro com o ponteiro e o batimento
icones['carinaeos-monitor'] = base('#c9f5e2', '#4fd3a0', '#109e6f', extra_defs=lg('gaugeF', '#3b3550', '#1d1a29'), corpo='''
  <g filter="url(#sombra)">
    <circle cx="128" cy="132" r="86" fill="url(#gaugeF)"/>
    <path d="M74 166 A62 62 0 0 1 128 70" fill="none" stroke="#34c77b" stroke-width="18" stroke-linecap="round"/>
    <path d="M128 70 A62 62 0 0 1 176 96" fill="none" stroke="#ffd24a" stroke-width="18" stroke-linecap="round"/>
    <path d="M176 96 A62 62 0 0 1 182 166" fill="none" stroke="#ff5a5f" stroke-width="18" stroke-linecap="round"/>
    <path d="M128 136 L160 96" stroke="#fff" stroke-width="8" stroke-linecap="round"/>
    <circle cx="128" cy="136" r="12" fill="#fff"/><circle cx="128" cy="136" r="5" fill="#7c4dff"/>
    <ellipse cx="96" cy="78" rx="26" ry="10" fill="#fff" opacity="0.12" transform="rotate(-30 96 78)"/>
  </g>
  <path d="M86 190 h20 l8 -14 10 24 8 -10 h38" fill="none" stroke="#7dffb2" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>''')

# Música: disco de vinil com rótulo e nota
icones['carinaeos-musica'] = base('#ffc9dd', '#ff6fa3', '#e0306b', extra_defs=rg('vinil', '#4a4458', '#111018', 0.5, 0.5, 0.6) + lg('rotulo', '#ffd24a', '#ff7a59') + lg('nota', '#ffffff', '#e8e0ff'), corpo='''
  <g filter="url(#sombra)">
    <circle cx="116" cy="138" r="78" fill="url(#vinil)"/>
    <circle cx="116" cy="138" r="64" fill="none" stroke="#fff" stroke-opacity="0.08" stroke-width="2"/>
    <circle cx="116" cy="138" r="50" fill="none" stroke="#fff" stroke-opacity="0.08" stroke-width="2"/>
    <path d="M70 100 A62 62 0 0 1 116 76" stroke="#fff" stroke-opacity="0.35" stroke-width="6" fill="none" stroke-linecap="round"/>
    <circle cx="116" cy="138" r="26" fill="url(#rotulo)"/><circle cx="116" cy="138" r="5" fill="#111018"/>
  </g>
  <g filter="url(#sombra)">
    <path d="M178 54 V150" stroke="#ffffff" stroke-width="11" stroke-linecap="round"/>
    <path d="M178 50 Q208 58 216 88 Q198 74 178 74 Z" fill="url(#nota)"/>
    <ellipse cx="162" cy="154" rx="22" ry="17" fill="url(#nota)" transform="rotate(-20 162 154)"/>
  </g>''')

# Notas: bloco com argolas e um lápis
arg = ''.join('<rect x="%d" y="48" width="10" height="28" rx="5" fill="#5b5470"/>' % (78 + k * 26) for k in range(5))
icones['carinaeos-notas'] = base('#fff6c2', '#ffd94a', '#f0b21e', extra_defs=lg('bloco', '#fffdf0', '#fff3c4') + lg('lapis', '#ffcf5a', '#f0a020', 1, 0) + lg('ponta', '#ffe3c0', '#d9a46b'), corpo='''
  <g filter="url(#sombra)">
    <rect x="60" y="62" width="136" height="156" rx="16" fill="url(#bloco)"/>
    <path d="M60 78 q0-16 16-16 h104 q16 0 16 16 v10 H60 Z" fill="#ff9e5a"/>
  </g>''' + arg + '''
  <g stroke="#e6d28a" stroke-width="4" stroke-linecap="round"><path d="M80 116 h96"/><path d="M80 138 h96"/><path d="M80 160 h70"/><path d="M80 182 h84"/></g>
  <path d="M82 116 h54" stroke="#7c4dff" stroke-width="6" stroke-linecap="round"/>
  <g transform="rotate(40 170 150)" filter="url(#sombra)">
    <rect x="160" y="70" width="22" height="104" rx="4" fill="url(#lapis)"/>
    <rect x="160" y="66" width="22" height="14" rx="4" fill="#ff7a8a"/>
    <path d="M160 174 L171 200 L182 174 Z" fill="url(#ponta)"/><path d="M167 192 L171 200 L175 192 Z" fill="#3b3550"/>
  </g>''')

# PDF: folha com o canto dobrado e a fita vermelha
icones['carinaeos-pdf'] = base('#ffd3d3', '#ff7d7d', '#d9303a', extra_defs=lg('fol', '#ffffff', '#f1edf8') + lg('fita', '#ff5a5f', '#c21f2c'), corpo='''
  <g filter="url(#sombra)">
    <path d="M70 44 H158 L196 82 V212 Q196 222 186 222 H70 Q60 222 60 212 V54 Q60 44 70 44 Z" fill="url(#fol)"/>
    <path d="M158 44 V72 Q158 82 168 82 H196 Z" fill="#d9d2ea"/>
  </g>
  <g stroke="#d9d2ea" stroke-width="6" stroke-linecap="round"><path d="M82 82 h56"/><path d="M82 102 h90"/><path d="M82 196 h90"/></g>
  <g filter="url(#sombra)">
    <path d="M44 124 H212 V176 H44 Z" fill="url(#fita)"/>
    <path d="M44 176 L60 190 V176 Z" fill="#8a1520"/><path d="M212 176 L196 190 V176 Z" fill="#8a1520"/>
    <rect x="44" y="124" width="168" height="16" fill="#fff" opacity="0.2"/>
  </g>
  <text x="128" y="163" text-anchor="middle" font-family="Inter, DejaVu Sans, sans-serif" font-weight="800" font-size="36" fill="#fff">PDF</text>''')

# Pulsar: ondas de som em cápsulas coloridas
alt = [40, 70, 110, 80, 130, 90, 60, 36]
corB = ['#ffd24a', '#ffb648', '#ff8a65', '#ff6fa3', '#c77dff', '#9b7bff', '#5ca8ff', '#4fd3e0']
barras = ''.join('<rect x="%d" y="%d" width="16" height="%d" rx="8" fill="%s"/><rect x="%d" y="%d" width="6" height="%d" rx="3" fill="#fff" opacity="0.45"/>' % (
    54 + k * 20, 132 - h // 2, h, corB[k], 57 + k * 20, 136 - h // 2, max(8, h // 2)) for k, h in enumerate(alt))
icones['carinaeos-pulsar'] = base('#3b2a5c', '#24183f', '#140d26', corpo='<g filter="url(#sombra)">' + barras + '</g>')

# Supernova: estrela a explodir
icones['carinaeos-supernova'] = base('#ffb36b', '#ff5fa2', '#6b3df0', extra_defs=rg('nucleo', '#ffffff', '#ffe08a', 0.5, 0.5, 0.5) + rg('aura', '#fff6c2', '#ff9a5c', 0.5, 0.5, 0.5), corpo='''
  <circle cx="128" cy="128" r="80" fill="#fff" opacity="0.18"/>
  <g filter="url(#sombra)">
    <path d="M128 30 L146 106 L222 128 L146 150 L128 226 L110 150 L34 128 L110 106 Z" fill="url(#aura)"/>
    <path d="M128 64 L138 118 L192 128 L138 138 L128 192 L118 138 L64 128 L118 118 Z" fill="url(#nucleo)"/>
  </g>
  <circle cx="190" cy="62" r="8" fill="#fff"/><circle cx="64" cy="194" r="6" fill="#fff" opacity="0.8"/><circle cx="200" cy="190" r="4" fill="#fff" opacity="0.8"/>''')


# Teclado: teclas grandes e fofas
def tecla(x, y, w, sim):
    return ('<g filter="url(#sombra)"><rect x="%d" y="%d" width="%d" height="62" rx="16" fill="#b8b0d0"/>'
            '<rect x="%d" y="%d" width="%d" height="56" rx="16" fill="#ffffff"/>'
            '<rect x="%d" y="%d" width="%d" height="20" rx="12" fill="#f4f1fb"/>%s</g>') % (x, y + 8, w, x, y, w, x + 4, y + 4, w - 8, sim)


icones['carinaeos-teclado'] = base('#d8dcef', '#9aa3c9', '#5d6694', corpo=
    tecla(40, 56, 80, '<path d="M64 84 h32 M80 68 v32" stroke="#7c4dff" stroke-width="9" stroke-linecap="round"/>') +
    tecla(136, 56, 80, '<circle cx="176" cy="84" r="14" fill="none" stroke="#ff7a59" stroke-width="8"/>') +
    tecla(40, 140, 176, '<rect x="86" y="164" width="84" height="8" rx="4" fill="#cfc8e2"/>'))

# Telas: dois monitores
icones['carinaeos-telas'] = base('#d3e6ff', '#6aa6ff', '#2a62d6', extra_defs=lg('ec1', '#9ff3ff', '#3a8dde') + lg('ec2', '#ffd6e8', '#c77dff') + lg('mold', '#4a4458', '#2b2735'), corpo='''
  <g filter="url(#sombra)">
    <rect x="96" y="54" width="120" height="82" rx="12" fill="url(#mold)"/><rect x="104" y="62" width="104" height="66" rx="6" fill="url(#ec2)"/>
  </g>
  <g filter="url(#sombra)">
    <rect x="40" y="100" width="136" height="92" rx="14" fill="url(#mold)"/><rect x="48" y="108" width="120" height="76" rx="7" fill="url(#ec1)"/>
    <path d="M48 108 h120 v26 Q108 148 48 140 Z" fill="#fff" opacity="0.25"/>
    <rect x="96" y="192" width="24" height="16" fill="#3b3550"/><rect x="76" y="206" width="64" height="10" rx="5" fill="#4a4458"/>
  </g>''')

# Tube: ecrã vermelho com o play
icones['carinaeos-tube'] = base('#ffd0d0', '#ff6464', '#d61f2c', extra_defs=lg('tv', '#ff4d4d', '#c4111f') + lg('play', '#ffffff', '#ffe1e1'), corpo='''
  <g filter="url(#sombra)">
    <rect x="36" y="58" width="184" height="128" rx="36" fill="url(#tv)"/>
    <rect x="40" y="62" width="176" height="44" rx="30" fill="#fff" opacity="0.22"/>
    <path d="M110 94 L164 122 L110 150 Z" fill="url(#play)" stroke="#fff" stroke-width="10" stroke-linejoin="round"/>
  </g>
  <rect x="64" y="204" width="128" height="10" rx="5" fill="#fff" opacity="0.5"/><rect x="64" y="204" width="70" height="10" rx="5" fill="#fff"/>
  <circle cx="134" cy="209" r="10" fill="#fff" filter="url(#sombraLeve)"/>''')

# Tube Música: auscultadores com o play
icones['carinaeos-tube-musica'] = base('#ffc2c2', '#ff4d6a', '#b0102a', extra_defs=lg('auscu', '#3b3550', '#1d1a29') + rg('bolaR', '#ff6b6b', '#c4111f'), corpo='''
  <g filter="url(#sombra)">
    <path d="M58 150 V128 A70 70 0 0 1 198 128 V150" fill="none" stroke="url(#auscu)" stroke-width="16" stroke-linecap="round"/>
    <rect x="40" y="132" width="44" height="72" rx="18" fill="url(#auscu)"/><rect x="172" y="132" width="44" height="72" rx="18" fill="url(#auscu)"/>
    <rect x="48" y="140" width="28" height="56" rx="12" fill="#ff5a6e"/><rect x="180" y="140" width="28" height="56" rx="12" fill="#ff5a6e"/>
    <circle cx="128" cy="140" r="36" fill="url(#bolaR)"/>
    <path d="M118 122 L146 140 L118 158 Z" fill="#fff"/>
    <ellipse cx="116" cy="118" rx="12" ry="6" fill="#fff" opacity="0.4" transform="rotate(-30 116 118)"/>
  </g>''')

# Zonas: janelas de vidro coloridas encaixadas
icones['carinaeos-zonas'] = base('#e0dcff', '#9b8bff', '#5b4ae8', extra_defs=lg('z1', '#c7b3ff', '#7c4dff') + lg('z2', '#9ff3ff', '#36b8e8') + lg('z3', '#ffd6a8', '#ff8a65'), corpo='''
  <g filter="url(#sombra)">
    <rect x="44" y="50" width="88" height="156" rx="18" fill="url(#z1)"/><rect x="48" y="54" width="80" height="30" rx="14" fill="#fff" opacity="0.3"/>
    <rect x="144" y="50" width="68" height="72" rx="18" fill="url(#z2)"/><rect x="148" y="54" width="60" height="22" rx="12" fill="#fff" opacity="0.35"/>
    <rect x="144" y="134" width="68" height="72" rx="18" fill="url(#z3)"/><rect x="148" y="138" width="60" height="22" rx="12" fill="#fff" opacity="0.35"/>
  </g>
  <g fill="#fff" opacity="0.9"><circle cx="62" cy="68" r="4"/><circle cx="160" cy="66" r="3.5"/><circle cx="160" cy="150" r="3.5"/></g>''')
