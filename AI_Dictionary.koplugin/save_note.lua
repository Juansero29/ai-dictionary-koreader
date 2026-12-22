local _ = require("plugin_i18n")

local SaveNote = {}

local function copy_value(value)
  if type(value) ~= "table" then return value end
  local copy = {}
  for key, item in pairs(value) do
    copy[key] = copy_value(item)
  end
  return copy
end

function SaveNote.copy_anchor(selected_text)
  if type(selected_text) ~= "table" or not selected_text.pos0 or not selected_text.pos1 then
    return nil
  end
  return {
    text = selected_text.text,
    pos0 = copy_value(selected_text.pos0),
    pos1 = copy_value(selected_text.pos1),
    pboxes = copy_value(selected_text.pboxes),
    sboxes = copy_value(selected_text.sboxes),
  }
end

function SaveNote.plain_text(text)
  text = tostring(text or "")
  text = text:gsub("\u{FFF1}", ""):gsub("\u{FFF2}", ""):gsub("\u{FFF3}", "")
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

function SaveNote.note_text(header, body)
  local parts = {}
  local clean_header = SaveNote.plain_text(header)
  local clean_body = SaveNote.plain_text(body)
  if clean_header ~= "" then parts[#parts + 1] = clean_header end
  if clean_body ~= "" then parts[#parts + 1] = clean_body end
  return table.concat(parts, "\n\n")
end

local function same_pos(left, right)
  if left == right then return true end
  if type(left) ~= "table" or type(right) ~= "table" then return false end
  return left.page == right.page and left.x == right.x and left.y == right.y
end

local function find_highlight(annotations, anchor)
  for index, item in ipairs(annotations or {}) do
    if item.drawer and same_pos(item.pos0, anchor.pos0) and same_pos(item.pos1, anchor.pos1) then
      return index, item
    end
  end
end

local function notify(text)
  local UIManager = require("ui/uimanager")
  local Notification = require("ui/widget/notification")
  UIManager:show(Notification:new { text = text })
end

local function save_note(plugin, anchor, note)
  local ui = plugin and plugin.ui
  local highlight = ui and ui.highlight
  local annotations = ui and ui.annotation and ui.annotation.annotations
  if note == "" or not anchor or not highlight or type(annotations) ~= "table" then
    return false
  end

  local _, item = find_highlight(annotations, anchor)
  if item then
    if type(item.note) == "string" and item.note ~= "" then
      item.note = item.note .. "\n\n" .. note
    else
      item.note = note
    end
    item.datetime_updated = os.date("%Y-%m-%d %H:%M:%S")
    if type(highlight.applyHighlightChanges) == "function" then
      highlight:applyHighlightChanges(item)
    end
    return true
  end

  if type(highlight.saveHighlight) ~= "function" then
    return false
  end

  highlight.selected_text = SaveNote.copy_anchor(anchor)
  highlight.selected_text.note = note
  local index = highlight:saveHighlight()
  if type(highlight.clear) == "function" then highlight:clear() end
  -- KOReader clears the temporary selection only while a hold is active.
  highlight.hold_pos = nil
  highlight.selected_text = nil
  return index ~= nil
end

function SaveNote.save(plugin, anchor, note)
  note = SaveNote.plain_text(note)
  local ok, saved = pcall(save_note, plugin, anchor, note)
  if not ok or not saved then
    notify(_("Could not save the note."))
    return false
  end
  notify(_("Note saved."))
  return true
end

return SaveNote
