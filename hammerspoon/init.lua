-- Gemini Writing Assistant for Hammerspoon
-- Ctrl+Shift+G -> choose Grammar, Polish, or Translate.
local busy = false
local runningTask
local chooser
local originalApp
local clipboardBefore
local selectedText

local function restoreClipboard()
  -- Only restore clipboard if it still contains our temporary selection/result.
  if hs.pasteboard.getContents() == selectedText or hs.pasteboard.getContents() == nil then
    if clipboardBefore ~= nil then hs.pasteboard.setContents(clipboardBefore)
    else hs.pasteboard.clearContents() end
  end
end

local function finish()
  busy = false
  runningTask = nil
  chooser = nil
end

local function executeAction(action, language)
  if not action then restoreClipboard(); finish(); return end
  local script = os.getenv('HOME') .. '/scripts/fix-grammar.sh'
  local args = {script, action, selectedText}
  local command = '/bin/bash'
  -- Translation language is an environment variable. Use env argv, never shell interpolation.
  if action == 'translate' then
    command = '/usr/bin/env'
    args = {'TARGET_LANGUAGE=' .. language, '/bin/bash', script, action, selectedText}
  end
  hs.alert.show('Gemini: processing ' .. action .. '...', 1)
  local task = hs.task.new(command, function(exitCode, stdout, stderr)
    runningTask = nil
    if exitCode ~= 0 or not stdout or not stdout:match('%S') then
      restoreClipboard(); finish()
      hs.alert.show('Gemini request failed. Check Hammerspoon Console for details.', 4)
      print('Gemini request failed: ' .. (stderr or 'No response'))
      return
    end
    local corrected = stdout:gsub('\n$', '')
    local button, edited = hs.dialog.textPrompt('Gemini preview', 'Review the result before replacing selected text:', corrected, 'Replace', 'Cancel')
    if button ~= 'Replace' or not edited or not edited:match('%S') then
      restoreClipboard(); finish(); return
    end
    if originalApp then originalApp:activate() end
    hs.timer.doAfter(0.35, function()
      hs.pasteboard.setContents(edited)
      hs.eventtap.keyStroke({'cmd'}, 'v')
      hs.timer.doAfter(0.8, function()
        if hs.pasteboard.getContents() == edited then
          if clipboardBefore ~= nil then hs.pasteboard.setContents(clipboardBefore)
          else hs.pasteboard.clearContents() end
        end
        finish()
        hs.alert.show('Text replaced', 1)
      end)
    end)
  end, args)
  if not task or not task:start() then
    restoreClipboard(); finish(); hs.alert.show('Could not start Gemini script', 3)
  else
    runningTask = task
  end
end

local function chooseAction()
  chooser = hs.chooser.new(function(choice)
    if not choice then restoreClipboard(); finish(); return end
    if choice.action == 'translate' then
      local button, language = hs.dialog.textPrompt('Translate', 'Target language:', 'French', 'Translate', 'Cancel')
      if button ~= 'Translate' or not language or not language:match('%S') then
        restoreClipboard(); finish(); return
      end
      executeAction('translate', language)
    else
      executeAction(choice.action)
    end
  end)
  chooser:choices({
    {text='Fix grammar', subText='Correct spelling, grammar and punctuation', action='grammar'},
    {text='Polish', subText='Make the writing clear and professional', action='polish'},
    {text='Translate', subText='Choose a target language', action='translate'}
  })
  chooser:placeholderText('Choose an action (arrow keys + Enter)')
  chooser:show()
end

hs.hotkey.bind({'ctrl', 'shift'}, 'G', function()
  if busy then hs.alert.show('A Gemini request is already in progress'); return end
  busy = true
  originalApp = hs.application.frontmostApplication()
  clipboardBefore = hs.pasteboard.getContents()
  local before = hs.pasteboard.changeCount()
  hs.eventtap.keyStroke({'cmd'}, 'c')
  hs.timer.doAfter(0.4, function()
    selectedText = hs.pasteboard.getContents()
    if hs.pasteboard.changeCount() == before or not selectedText or not selectedText:match('%S') then
      restoreClipboard(); finish(); hs.alert.show('Select some text first', 2); return
    end
    chooseAction()
  end)
end)
