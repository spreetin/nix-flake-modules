--!nonstrict
--
-- Netwatch bar indicator.
--
-- The v4 bar did this with a CustomButton: textCommand ran netwatch-bar.sh,
-- textStream kept it open, parseJson read the fields below, and
-- hideMode = "expandWithOutput" collapsed the widget whenever the command
-- printed nothing. v5's custom_button has a static label and no command
-- support, so the file reading and rendering live here instead.
--
-- netwatch (dotfiles: modules/gui/netwatch) is untouched and still owns every
-- probe. The contract is its status file, written atomically by rename:
--
--   up:   {"text":""}
--   down: {"text":"NO NETWORK","textColor":"error","iconColor":"error",
--          "tooltip":"No TCP/UDP egress since HH:MM"}
--
-- Empty text is "nothing to report", so an up network, a missing file, and a
-- malformed file all render the same way: hidden. That is deliberate -- this
-- widget must never be the thing that tells you netwatch is broken, because a
-- widget stuck showing a stale "NO NETWORK" would be worse than silence.
--
-- iconColor is ignored: no glyph is drawn, matching v4's showIcon = false.

local DEFAULT_BASENAME = "netwatch/status.json"
local FALLBACK_COLOR = "error"
local DEFAULT_POLL_SECONDS = 2

-- nil = nothing rendered yet, false = currently hidden, true = showing text.
local visible = nil
local renderedText = nil
local renderedTooltip = nil

local function resolvePath()
  local configured = noctalia.getConfig("status_path")
  if type(configured) == "string" and configured ~= "" then
    return configured
  end
  -- Same precedence netwatch.sh itself applies, so pointing the service
  -- somewhere else moves the widget with it rather than silently going blank.
  local override = noctalia.getenv("NETWATCH_STATUS")
  if type(override) == "string" and override ~= "" then
    return override
  end
  local runtime = noctalia.getenv("XDG_RUNTIME_DIR")
  if type(runtime) == "string" and runtime ~= "" then
    return runtime .. "/" .. DEFAULT_BASENAME
  end
  return nil
end

local function hide()
  if visible == false then
    return
  end
  visible = false
  renderedText = nil
  renderedTooltip = nil
  barWidget.clearTooltip()
  barWidget.setVisible(false)
end

local function show(text, tooltip, color)
  if visible ~= true then
    visible = true
    barWidget.setVisible(true)
    -- Re-send text and tooltip after a hide; what the bar kept is not known.
    renderedText = nil
    renderedTooltip = nil
  end

  if text ~= renderedText then
    barWidget.setText(text)
    barWidget.setColor(color)
    renderedText = text
  end

  if tooltip ~= renderedTooltip then
    if tooltip then
      barWidget.setTooltip(tooltip)
    else
      barWidget.clearTooltip()
    end
    renderedTooltip = tooltip
  end
end

function update()
  local path = resolvePath()
  if not path then
    hide()
    return
  end

  -- A missing file is the ordinary pre-start state: netwatch writes it on its
  -- first probe, and replaces it by rename on every change after that.
  local contents = noctalia.readFile(path)
  if not contents then
    hide()
    return
  end

  local status = noctalia.json.decode(contents)
  if type(status) ~= "table" then
    hide()
    return
  end

  local text = status.text
  if type(text) ~= "string" or text == "" then
    hide()
    return
  end

  local color = status.textColor
  if type(color) ~= "string" or color == "" then
    color = FALLBACK_COLOR
  end

  local tooltip = status.tooltip
  if type(tooltip) ~= "string" or tooltip == "" then
    tooltip = nil
  end

  show(text, tooltip, color)
end

local function applyInterval()
  local seconds = noctalia.getConfig("poll_seconds")
  if type(seconds) ~= "number" or seconds <= 0 then
    seconds = DEFAULT_POLL_SECONDS
  end
  noctalia.setUpdateInterval(seconds * 1000)
end

function onConfigChanged()
  applyInterval()
  -- Re-read at once so a corrected path does not wait out the poll interval.
  update()
end

applyInterval()
update()
