fx_version "cerulean"
games { "gta5", "rdr3" }
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."

name "cue"
description "Case's UI Elements built for CFX platforms."
version "0.2.0"
author "CaseIRL"

lua54 "yes"

ui_page "cue/ui/index.html"

files { "cue/ui/**/*" }

shared_scripts {
    "cue/init.lua",
    "cue/shared/*.lua"
}

-- remove if not needed
client_scripts {
    "examples/*.lua",
}

escrow_ignore {
    "**"
}