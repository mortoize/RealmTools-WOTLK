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
        self.authorize()

    def authorize(self):
        """Legacy feature suites use a stable authorised-server fixture.

        Cold discovery, denial, freshness and identity tests do not call this.
        No test-only switch or fallback permission exists in the addon.
        """
        self.rt.Access.BuildRegistry(self.rt.Access)
        stamp=self.lua.globals().GetTime()
        identity=self.rt.Identity(self.rt)
        for _, row in self.rt.NativeIndex.items():
            self.rt.Access.commands[row.command.lower()]=self.table(allowed=True,at=stamp,identity=identity)
        for path in ["gm on","gm off","playerbots admin","playerbots access","dm access"]:
            self.rt.Access.commands[path]=self.table(allowed=True,at=stamp,identity=identity)
        self.rt.Access.ttl=86400
        self.rt.Access.rank=3;self.rt.Access.rankAt=stamp
        self.rt.Access.lastProbeAt=stamp
        for module in ["playerbots","dungeonmaster"]:
            self.rt.modules[module].access=self.table(
                ownAccess=True,gmBypass=True,moduleState="enabled",runtimeReady=True,
                groupCoverage=True,accountId="1",at=stamp,identity=identity)
        self.rt.Access.accountId="1";self.rt.Access.realmId="1"

    def discovery_reply(self):
        """Answer one read-only discovery with the reviewed native grammar."""
        import json
        op=self.rt.Broker.active
        if op is None:return False
        if op.action=="connection.ping":self.reply();return True
        if op.action=="access.commands":
            parent="" if op.command=="commands" else op.command[5:]
            children=self.rt.Access.tree[parent]
            lines=[]
            syntax=self.rt.Access.defaults[parent]
            if syntax:lines.append(syntax)
            lines.append("Available commands:" if not parent else "Possible subcommands:")
            for token,_ in sorted(children.items()):
                path=token if not parent else parent+" "+token
                branch=self.rt.Access.tree[path]
                lines.append("|- "+token+(" ..." if branch is not None and len(branch)>0 else ""))
            self.reply(lines);return True
        if op.action=="access.rank":self.reply("Your account level is: 3");return True
        if op.action in ["access.playerbots","access.dungeonmaster"]:
            pb=op.action=="access.playerbots"
            body=json.dumps({"schemaVersion":1,"ok":True,"realmId":"1","evaluatedAt":"2026-12-14T12:00:00Z",
                "data":{"module":"Playerbots.Use" if pb else "DM.Use","accountId":"1",
                        "ownAccess":True,"gmBypass":True,"moduleState":"enabled",
                        **({"runtimeReady":True} if pb else {"groupCoverage":True})}},
                separators=(",",":"))
            self.reply()
            for start in range(0,len(body),240):self.rt.Deferred.Receive(self.rt.Deferred,body[start:start+240])
            return True
        bodies={"bots.list":"Bot roster: ","ff.profiles":"FastForward levels: 60 / 70 / 80",
                "treasure.discover":".treasure list basic/rare/epic",
                "ff.catalog":"paladin: --role heal --spec holy (configured Playerbots PvE template 0)"}
        if op.action in bodies:self.reply(bodies[op.action]);return True
        return False

    def reply(self, body='', final='o', ack=True):
        broker = self.rt.Broker
        counter = broker.active.counter
        if ack:
            broker.Receive(broker, 'AzerothCore', 'a' + counter, 'WHISPER', 'Tester')
        for line in (body if isinstance(body,list) else [body]):
            if line:broker.Receive(broker, 'AzerothCore', 'm' + counter + line, 'WHISPER', 'Tester')
        broker.Receive(broker, 'AzerothCore', final + counter, 'WHISPER', 'Tester')
