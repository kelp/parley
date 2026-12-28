-- Exercise the actions with a deterministic palette and a recording executor.
local actions, events, prompts, calls = {}, {}, {}, {}
local agent = { channel = "auth", address = "peer/codex:123", role = "api", cwd = "/tmp", updated = "now" }
local function prompt(opts)
  assert(#prompts > 0, "unexpected prompt: " .. opts.title)
  local value = table.remove(prompts, 1)
  if type(value) == "function" then return value(opts) end
  if value then return value end
end
rex = {
  ui = { pick = prompt, input = prompt },
  action = function(a) actions[a.name] = a.run end,
  on = function(name, handler) events[name] = handler end,
  json = { decode = function(_) return {agent} end },
  exec = function(argv)
    table.insert(calls, argv)
    if argv[3] == "read" then
      return { ok = true, stdout = "#1 2026-12-20 10:30:00Z claude:1  first\n#2 2026-12-20 10:31:00Z codex:2  second\n" }
    end
    return { ok = true, stdout = "ok" }
  end,
}
dofile("contrib/parley.lua")
local function invoke(name, ...)
  prompts = {...}
  actions["parley_" .. name]()
  assert(#prompts == 0)
  return calls[#calls]
end
local function check_agent(opts)
  assert(opts.items[1].title == "auth · api")
  return "1"
end
local result = invoke("agents", "shared", check_agent)
assert(result[3] == "--shared" and result[4] == "agents")
result = invoke("join", "local", "auth", "done")
assert(result[3] == "join" and result[4] == "auth")
result = invoke("message", "shared", check_agent, "$(echo hi) 'x'", "done")
assert(result[4] == "mention" and result[5] == "auth" and result[6] == agent.address)
assert(result[7] == "$(echo hi) 'x'")
invoke("history", "local", "auth", function(opts)
  assert(opts.items[1].title == "second" and opts.items[2].subtitle == "claude:1")
end)
result = invoke("spawn", "shared", "codex", "worker", "auth", "api", "/src/my project", "done")
assert(table.concat(result, " ", 2) == "spawn codex --shared --host worker --join auth --role api --cwd /src/my project")
local count = #calls
invoke("spawn", "local", "claude", "auth", "", false)
invoke("join", false)
assert(#calls == count)
dofile("contrib/parley-watch.lua")
events.block_closed({}, {block_id = "block:first"})
events["terminal.child_exited"]({block_id = "block:second"}, {})
assert(calls[count+1][2] == "_closed" and calls[count+1][3] == "block:first")
assert(calls[count+2][3] == "block:second")
