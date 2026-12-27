-- Run locally with rex do --all. init.lua does not receive events.
local program = os.getenv("HOME") .. "/.local/bin/parley"
local function closed(ctx, ev)
  local block = ctx.block_id or ev.block_id
  if not block then return end
  local result, err = rex.exec({ program, "_closed", block }, { timeout = 40 })
  if not result or not result.ok then
    rex.log("warn", err or result.stderr)
  end
end
rex.on("block_closed", closed)
rex.on("terminal.child_exited", closed)
