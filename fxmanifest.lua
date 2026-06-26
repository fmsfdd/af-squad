fx_version "cerulean"

lua54 'yes'

games {
  "gta5",
}

dependencies {
  "ox_lib",
}

ui_page 'web/build/index.html'

shared_scripts {
  "@ox_lib/init.lua",
  "config.lua",
  "bridge/init.lua",
  
}

client_scripts {
  "bridge/**/client.lua",
  "client/**/*"
}

server_scripts {
  "@oxmysql/lib/MySQL.lua",
  "bridge/**/server.lua",
  "server/**/*"
}

files {
	'web/build/index.html',
	'web/build/**/*',
}

escrow_ignore {
  "config.lua",
  'bridge/**/client.lua',
  'bridge/**/server.lua',
  'bridge/*.lua',
}