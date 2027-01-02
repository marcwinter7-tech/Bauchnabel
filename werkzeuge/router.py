"""Nachgebauter Router für internet.sh: router.py <art> <eigene Adresse>. art=gut|nein|dslite|frist|belegt|belegt2|langsam"""
import socket,struct,sys,threading,time,re
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
art=sys.argv[1]; ip=sys.argv[2]; P=49000
S='urn:schemas-upnp-org:service:WANIPConnection:1'
DESC=f'''<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion><device><deviceType>urn:schemas-upnp-org:device:InternetGatewayDevice:1</deviceType><friendlyName>Nachbau</friendlyName><manufacturer>x</manufacturer><modelName>x</modelName><UDN>uuid:1</UDN><deviceList><device><deviceType>urn:schemas-upnp-org:device:WANDevice:1</deviceType><UDN>uuid:2</UDN><serviceList><service><serviceType>urn:schemas-upnp-org:service:WANCommonInterfaceConfig:1</serviceType><serviceId>a</serviceId><controlURL>/c</controlURL><eventSubURL>/e</eventSubURL><SCPDURL>/s.xml</SCPDURL></service></serviceList><deviceList><device><deviceType>urn:schemas-upnp-org:device:WANConnectionDevice:1</deviceType><UDN>uuid:3</UDN><serviceList><service><serviceType>{S}</serviceType><serviceId>urn:upnp-org:serviceId:WANIPConn1</serviceId><controlURL>/w</controlURL><eventSubURL>/e</eventSubURL><SCPDURL>/s.xml</SCPDURL></service></serviceList></device></deviceList></device></deviceList></device></root>'''
offen={}
class H(BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def sende(s,b,c=200):
        b=b.encode(); s.send_response(c); s.send_header('Content-Type','text/xml'); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    def do_GET(s): s.sende(DESC)
    def do_POST(s):
        k=s.rfile.read(int(s.headers['Content-Length'])).decode(); a=s.headers['SOAPAction'].strip('"').split('#')[1]
        if art=='langsam': time.sleep(1.5)
        w=lambda n:(re.search(f'<{n}>(.*?)</{n}>',k) or [0,''])[1]
        ok=lambda i='':s.sende(f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><u:{a}Response xmlns:u="{S}">{i}</u:{a}Response></s:Body></s:Envelope>')
        nein=lambda c:s.sende(f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><s:Fault><faultcode>s:Client</faultcode><faultstring>UPnPError</faultstring><detail><UPnPError xmlns="urn:schemas-upnp-org:control-1-0"><errorCode>{c}</errorCode></UPnPError></detail></s:Fault></s:Body></s:Envelope>',500)
        if a=='GetStatusInfo': ok('<NewConnectionStatus>Connected</NewConnectionStatus><NewLastConnectionError>ERROR_NONE</NewLastConnectionError><NewUptime>9</NewUptime>')
        elif a=='GetExternalIPAddress': ok(f"<NewExternalIPAddress>{'100.72.3.4' if art=='dslite' else '84.123.45.67'}</NewExternalIPAddress>")
        elif a=='AddPortMapping':
            p,f=w('NewExternalPort'),w('NewLeaseDuration'); print('BITTE',p,'->',w('NewInternalClient'),w('NewInternalPort'),w('NewProtocol'),'Frist',f,flush=True)
            if art=='nein': nein(606)
            elif art=='frist' and f!='0': nein(725)
            elif art=='belegt' and p=='24517' or art=='belegt2' and p=='443': nein(718)
            else: offen[p]=1; ok()
        elif a=='DeletePortMapping': offen.pop(w('NewExternalPort'),0); print('ZU',w('NewExternalPort'),'noch offen:',list(offen),flush=True); ok()
        else: print('?',a,flush=True); ok()
threading.Thread(target=ThreadingHTTPServer(('0.0.0.0',P),H).serve_forever,daemon=True).start()
u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); u.bind(('',1900))
u.setsockopt(socket.IPPROTO_IP,socket.IP_ADD_MEMBERSHIP,struct.pack('4s4s',socket.inet_aton('239.255.255.250'),socket.inet_aton(ip)))
print('bereit',flush=True)
while 1:
    d,a=u.recvfrom(2048); m=re.search(rb'\nST: *(\S+)',d)
    if m and b'M-SEARCH' in d: u.sendto(f"HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=100\r\nST: {m[1].decode()}\r\nUSN: uuid:1::{m[1].decode()}\r\nEXT:\r\nSERVER: x UPnP/1.0 x\r\nLOCATION: http://{ip}:{P}/d.xml\r\n\r\n".encode(),a)
