-- Rex configuration. Rex's default shortcuts are used wherever they exist
-- (cmd+t tab, cmd+1..9 go to tab, ctrl+tab next tab, cmd+d / shift+cmd+d split,
-- alt+cmd+arrows focus pane, shift+cmd+enter zoom, cmd+w close, cmd+k sessions,
-- shift+cmd+c copy mode, shift+cmd+p palette). The ctrl+b prefix only holds
-- what has no default.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
rex.bind("ctrl+b>r", "client.config.reload")

-- Cycle sessions, tmux-style prefix ( and ). Keys follow the layout and are
-- written unshifted, so on the Norwegian layout ( is shift+8 and ) is shift+9.
rex.bind("ctrl+b>shift+8", "session.previous")
rex.bind("ctrl+b>shift+9", "session.next")

-- Resize mode: ctrl+b ctrl+r enters, arrows resize, enter or escape leaves.
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+b>ctrl+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("resize/left", "pane.resize", { amount = 5, direction = "left" })
rex.bind("resize/right", "pane.resize", { amount = 5, direction = "right" })
rex.bind("resize/up", "pane.resize", { amount = 5, direction = "up" })
rex.bind("resize/down", "pane.resize", { amount = 5, direction = "down" })

-- iTerm2 (profiles FloatDark and Dev, Keyboard Map): single-byte hex codes.
-- The ctrl+2..ctrl+8 mappings (0x00, 0x1b, 0x1c, 0x1d, 0x1e, 0x1f, 0x7f) are
-- not ported: OmniWM binds Control+1..9 globally to switchWorkspace
-- (~/.config/omniwm/settings.toml), so those keys never reach Rex.
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" }) -- 0x2d-0x40000 sends 0x1f

-- Session picker, mirroring the tmux sesh popup (tmux.conf:98, bind T,
-- ~/.config/tmux/tmux-sesh.sh). Lists live sessions (except the current one),
-- then directories found by fd: depth 1 under ~ and ~/Downloads, depth 3 under
-- ~/Documents. Picking a session switches to it; picking a directory switches
-- to the session named after it (basename, dots as underscores) or creates one.
local home = os.getenv("HOME")

rex.action{
  name = "project_session",
  title = "Open Project Session…",
  description = "Switch to a session, or open one in a directory (like tmux sesh).",
  category = "Sessions",
  keywords = "sesh session project directory",
  run = function(ctx, args)
    local by_label, items, seen = {}, {}, {}

    local list = rex.call("session.list", {})
    for _, s in ipairs(list.sessions or {}) do
      by_label[s.label] = s.session_id
      if s.session_id ~= ctx.session_id then
        items[#items + 1] = {
          id = "session:" .. s.session_id,
          title = "[session] " .. s.label,
          icon = "terminal",
        }
      end
    end

    local function add_fd(depth, ...)
      local cmd = { "fd", "-t", "d", "-d", tostring(depth), "." }
      for _, root in ipairs({ ... }) do cmd[#cmd + 1] = root end
      local r = rex.exec(cmd, { stderr = false })
      if not (r and r.stdout) then return end
      for dir in r.stdout:gmatch("[^\n]+") do
        dir = dir:gsub("/$", "")
        if not seen[dir] then
          seen[dir] = true
          items[#items + 1] = {
            id = "dir:" .. dir,
            title = (dir:gsub("^" .. home, "~")),
            icon = "folder",
          }
        end
      end
    end
    add_fd(1, home, home .. "/Downloads")
    add_fd(3, home .. "/Documents")

    local pick = rex.ui.pick{
      title = "sesh",
      placeholder = "Filter sessions and directories",
      items = items,
    }
    if pick == nil then return end

    local target
    if pick:sub(1, 8) == "session:" then
      target = pick:sub(9)
    else
      local dir = pick:sub(5)
      local name = (dir:match("([^/]+)$") or dir):gsub("%.", "_")
      target = by_label[name]
      if not target then
        target = rex.call("session.create", {
          label = name,
          initial_windows = {
            { layout = rex.layout.block{
                flavor = "com.superlogical.terminal.shell",
                options = { cwd = dir },
              } },
          },
        }).session_id
      end
    end
    rex.client.queue("session.select", { session_id = target })
  end,
}
rex.bind("ctrl+b>shift+t", "project_session")

-- Remote Rex servers over SSH (uses ~/.ssh/config aliases, keys and agent).
-- Needs rex on the remote PATH or in ~/.local/bin; on Linux also run
-- `loginctl enable-linger` there so sessions survive logout.
rex.host{ label = "uni-server", endpoint = "ssh://uni-server", icon = "server" }

-- SSH picker: lists Host aliases from ~/.ssh/config and ~/.ssh/config.local
-- (wildcard patterns skipped) and opens the pick in a new tab. ssh runs inside
-- a shell, so leaving the remote drops back to a local prompt.
local function ssh_hosts()
  local hosts, seen = {}, {}
  for _, file in ipairs({ home .. "/.ssh/config", home .. "/.ssh/config.local" }) do
    local f = io.open(file, "r")
    if f then
      for line in f:lines() do
        local names = line:match("^%s*[Hh][Oo][Ss][Tt]%s+(.+)$")
        if names then
          for name in names:gmatch("%S+") do
            if not name:find("[%*%?!]") and not seen[name] then
              seen[name] = true
              hosts[#hosts + 1] = name
            end
          end
        end
      end
      f:close()
    end
  end
  return hosts
end

rex.action{
  name = "ssh_tab",
  title = "SSH to Host…",
  description = "Open a new tab running ssh to a host from ~/.ssh/config.",
  category = "Sessions",
  keywords = "ssh remote host server connect",
  run = function(ctx, args)
    local items = {}
    for _, h in ipairs(ssh_hosts()) do
      items[#items + 1] = { id = h, title = h, icon = "server" }
    end
    local host = rex.ui.pick{
      title = "ssh",
      placeholder = "Filter hosts",
      items = items,
    }
    if host == nil then return end
    rex.session.new_window{
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = { initial_input = "ssh " .. host .. "\n" },
      },
    }
  end,
}
rex.bind("ctrl+b>shift+h", "ssh_tab")

-- Resume after a restart (see Rex docs: Resume Rules, Detecting Programs).
-- Disabled: Rex 0.1.0-preview.37 rejects `detect` and rex.match.any
-- ("unknown member"). Uncomment once the installed Rex supports them.
-- -- ssh to a bare alias or host, with the flags used in practice.
-- rex.set("resume.trust.ssh", {
--   command = { "ssh", rex.match.any },
--   flags = {
--     ["-A"] = "keep",
--     ["-X"] = "keep",
--     ["-Y"] = "keep",
--     ["-l"] = { "keep", values = 1 },
--     ["-p"] = { "keep", values = 1 },
--   },
--   detect = true,
-- })

-- -- nvim on a file inside the usual work trees, or bare nvim anywhere.
-- rex.set("resume.trust.nvim", {
--   command = { "nvim", rex.match.under(home .. "/Documents") },
--   detect = true,
-- })
-- rex.set("resume.trust.nvim_dotfiles", {
--   command = { "nvim", rex.match.under(home .. "/dotfiles") },
--   detect = true,
-- })
-- rex.set("resume.trust.nvim_bare", {
--   command = { "nvim" },
--   detect = true,
-- })
