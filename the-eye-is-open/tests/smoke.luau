--!nocheck
local E = require("./engine")
E.boot()
E.step(0.05)
local a = E.join(101, "Ana")
for _ = 1, 200 do E.step(0.05) end
for _, e in E.errors do print(e) end
for w in E.warnings do print("AVISO", w) end
print("errores", #E.errors, "perfil", a.booted, a.modules ~= nil)
