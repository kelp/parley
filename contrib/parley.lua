-- Palette actions run on the machine that loaded this config.
local program = os.getenv("HOME") .. "/.local/bin/parley"

local function show(title, message)
  rex.ui.pick{ title = title, items = { { id = "done", title = message } } }
end

local function run(argv)
  table.insert(argv, 1, program)
  local result, err = rex.exec(argv, { timeout = 40 })
  if not result or not result.ok then
    local reason = err or result.stderr
    if result and result.timed_out then reason = "Timed out. Check state before retrying." end
    show("Parley failed", reason)
    return
  end
  return (result.stdout:gsub("%s+$", ""))
end

local function scope()
  return rex.ui.pick{ title = "Channel scope", items = {
    { id = "local", title = "Local", subtitle = "On the machine running this action" },
    { id = "shared", title = "Shared", subtitle = "Across the connected bridge" },
  } }
end

local function palette(where, ...)
  local args = { "palette" }
  if where == "shared" then table.insert(args, "--shared") end
  for _, value in ipairs({...}) do table.insert(args, value) end
  return run(args)
end

local function choose_agent(where, title)
  local data = palette(where, "agents")
  if not data then return end
  local agents = rex.json.decode(data)
  local items = {}
  for i, agent in ipairs(agents) do
    if i > 2000 then break end
    table.insert(items, {
      id = tostring(i),
      title = agent.channel .. " · " .. (agent.role ~= "" and agent.role or agent.address),
      subtitle = agent.address .. " · " .. agent.cwd,
      detail = agent.updated .. " UTC",
    })
  end
  if #items == 0 then
    show(title, "No agents registered in this scope")
    return
  end
  local choice = rex.ui.pick{ title = title, items = items }
  if choice then return agents[tonumber(choice)] end
end

local function action(name, title, fn)
  rex.action{
    name = "parley_" .. name, title = "Parley: " .. title, category = "Parley",
    run = function()
      local where = scope()
      if where then fn(where) end
    end,
  }
end

action("agents", "Show Agents", function(where)
  choose_agent(where, "Registered agents · last channel activity")
end)

local function channel_name()
  return rex.ui.input{ title = "Channel name", placeholder = "feature-auth" }
end

action("join", "Join Channel", function(where)
  local channel = channel_name()
  if not channel or channel == "" then return end
  local result = palette(where, "join", channel)
  if result then show("Parley", result) end
end)

action("message", "Message Agent", function(where)
  local agent = choose_agent(where, "Choose an agent to mention")
  if not agent then return end
  local body = rex.ui.input{
    title = "Public mention in " .. agent.channel .. " · " .. agent.address,
    confirm = "Post as user:rex and notify this agent",
  }
  if not body or not body:find("%S") then return end
  local result = palette(where, "mention", agent.channel, agent.address, body)
  if result then show("Parley", result) end
end)

action("history", "Open Channel History", function(where)
  local channel = channel_name()
  if not channel or channel == "" then return end
  local output = palette(where, "read", channel)
  if not output then return end
  local items = {}
  for line in output:gmatch("[^\n]+") do
    local id, time, author, message = line:match("^(#%d+) (.-Z) (%S+)  (.*)$")
    if id then
      table.insert(items, 1, { id = id, title = message, subtitle = author, detail = time })
    end
  end
  if #items == 0 then show(channel, "No messages yet") else
    rex.ui.pick{ title = channel .. " · newest first", items = items }
  end
end)

action("spawn", "Spawn Agent", function(where)
  local provider = rex.ui.pick{ title = "Agent", items = { "codex", "claude", "agy" } }
  if not provider then return end
  local args = { "spawn", provider }
  if where == "shared" then
    local host = rex.ui.input{ title = "Bridge peer", placeholder = "Blank for the bridge host" }
    if not host then return end
    table.insert(args, "--shared")
    if host ~= "" then
      table.insert(args, "--host")
      table.insert(args, host)
    end
  end
  local channel = channel_name()
  if not channel or channel == "" then return end
  table.insert(args, "--join")
  table.insert(args, channel)
  local role = rex.ui.input{ title = "Role (optional)", placeholder = "backend" }
  if not role then return end
  if role ~= "" then
    table.insert(args, "--role")
    table.insert(args, role)
  end
  local dir = rex.ui.input{ title = "Absolute project path on destination", confirm = "Start " .. provider }
  if not dir then return end
  if dir:sub(1, 1) ~= "/" then show("Parley", "Enter an absolute project path") return end
  table.insert(args, "--cwd")
  table.insert(args, dir)
  local result = run(args)
  if result then show("Check Show Agents for registration", result) end
end)
