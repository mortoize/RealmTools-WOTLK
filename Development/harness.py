"""Lua 5.1 execution harness. Native primitives are a model, not game acceptance."""
from pathlib import Path
import os
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
RUNTIME = ROOT / 'Source/Mortoizes_RealmTools'


class Harness:
    def __init__(self, source=None, late=False, saved=None, account_saved=None):
        self.source = Path(source) if source else RUNTIME
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((Path(__file__).parent / 'Fixtures/native.lua').read_text(encoding='utf-8'))
        secure=os.environ.get('REALMTOOLS_SECURE_TEMPLATES')
        if secure:self.lua.execute(Path(secure).read_text(encoding='utf-8'))
        self.lua.execute((Path(__file__).parent / 'Fixtures/secure.lua').read_text(encoding='utf-8'))
        if saved is not None:self.lua.globals().MortoizesRealmToolsDB=self.lua.table_from(saved,recursive=True)
        if account_saved is not None:self.lua.globals().MortoizesRealmToolsAccountDB=self.lua.table_from(account_saved,recursive=True)
        peer=os.environ.get('REALMTOOLS_ELVUI_SKINS')
        if peer:self.lua.execute(Path(peer).read_text(encoding='utf-8'))
        if late:self.lua.execute('ElvUI[1].initialized=true')
        self.ns = self.lua.table()
        loader = self.lua.eval('function(src,name,ns) local f,e=loadstring(src); assert(f,e); return f(name,ns) end')
        toc = (self.source / 'Mortoizes_RealmTools.toc').read_text(encoding='utf-8')
        for line in toc.splitlines():
            if line and not line.startswith('#'):
                path = self.source / line.replace('\\', '/')
                loader(path.read_text(encoding='utf-8'), 'Mortoizes_RealmTools', self.ns)
        self.rt = self.ns.RT
        self.rt.Initialize(self.rt)

    def table(self, **kwargs):
        return self.lua.table_from(kwargs)

    def eval(self, expression):
        return self.lua.eval(expression)

    def build(self, action, **kwargs):
        return self.rt.Prepare(self.rt, action, self.table(**kwargs))

    def connect(self):
        self.rt.runtime.connection = 'present'
        for _, module in self.rt.modules.items():
            module.presence = 'present'

    def reply(self, body='', final='o', ack=True):
        broker = self.rt.Broker
        counter = broker.active.counter
        if ack:
            broker.Receive(broker, 'AzerothCore', 'a' + counter, 'WHISPER', 'Tester')
        for line in (body if isinstance(body,list) else [body]):
            if line:broker.Receive(broker, 'AzerothCore', 'm' + counter + line, 'WHISPER', 'Tester')
        broker.Receive(broker, 'AzerothCore', final + counter, 'WHISPER', 'Tester')
