#!/usr/bin/python3
"""Um Home Assistant a fingir (só /api/states, /api/config e /api/services) para testar o widget Casa."""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
REG = sys.argv[1]
E_ = {
    'light.sala': ('on', {'friendly_name': 'Luz da sala', 'brightness': 153}),
    'switch.cafeteira': ('off', {'friendly_name': 'Cafeteira'}),
    'sensor.temp_sala': ('21.4', {'friendly_name': 'Temperatura da sala', 'unit_of_measurement': '°C', 'device_class': 'temperature'}),
    'binary_sensor.porta': ('off', {'friendly_name': 'Porta da rua', 'device_class': 'door'}),
    'climate.casa': ('heat', {'friendly_name': 'Aquecimento', 'current_temperature': 20.5, 'temperature': 22}),
    'scene.cinema': ('2026-12-01', {'friendly_name': 'Cinema'}),
    'person.leo': ('home', {'friendly_name': 'Leo'}),
    'sensor.consumo': ('412', {'friendly_name': 'Consumo da casa', 'unit_of_measurement': 'W', 'device_class': 'power'}),
}
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _ok(self, d):
        b = json.dumps(d).encode(); self.send_response(200); self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        open(REG, 'a').write('GET %s\n' % self.path)
        if self.path == '/api/config': return self._ok({'location_name': 'Casa do Leo'})
        if self.path == '/api/states':
            return self._ok([{'entity_id': k, 'state': v[0], 'attributes': v[1]} for k, v in E_.items()])
        self.send_response(404); self.end_headers()
    def do_POST(self):
        n = int(self.headers.get('Content-Length') or 0); d = json.loads(self.rfile.read(n) or b'{}')
        open(REG, 'a').write('POST %s %s\n' % (self.path, json.dumps(d)))
        eid = d.get('entity_id')
        if self.path.endswith('/toggle') and eid in E_:
            E_[eid] = ('off' if E_[eid][0] == 'on' else 'on', E_[eid][1])
        self._ok([])
HTTPServer(('127.0.0.1', 18123), H).serve_forever()
