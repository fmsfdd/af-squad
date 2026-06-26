local function toggleNuiFrame(shouldShow)
  SetNuiFocus(shouldShow, shouldShow)
  SendReactMessage('setVisible', shouldShow)
end

-- RegisterCommand('show-nui', function()
--   toggleNuiFrame(true)
--   debugPrint('Show NUI frame')
-- end)

RegisterCommand('squad', function()
  toggleNuiFrame(true)
  debugPrint('Show squad menu')
end)

RegisterNUICallback('hideFrame', function(_, cb)
  toggleNuiFrame(false)
  debugPrint('Hide NUI frame')
  cb({})
end)

