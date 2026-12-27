-- Run on the peer's session host. The payload is a positional argument.
rex.action{
  name = "parley_notify",
  title = "Parley notice",
  args = { notice = "string" },
  run = function(ctx, args)
    local result, err = rex.exec.session({
      "/bin/sh", "-c", [[exec "$HOME/.local/bin/parley" _notify "$1"]],
      "parley", args.notice,
    }, { timeout = 15, max_bytes = 4096 })
    if not result then error(err, 0) end
    return result
  end,
}
