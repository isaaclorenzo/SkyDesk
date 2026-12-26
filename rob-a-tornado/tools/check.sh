#!/bin/sh
# Análisis estático: tipos con luau-lsp y estilo con selene.
rojo sourcemap -o sourcemap.json --include-non-scripts >/dev/null
/root/tools/lspbuild/luau-lsp analyze --definitions=@roblox=/root/tools/globalTypes.d.luau --sourcemap=sourcemap.json src
