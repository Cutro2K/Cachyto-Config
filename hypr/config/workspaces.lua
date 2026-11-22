-- Workspace rules wiki https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- Only workspace 1 is default on boot; no persistent empty workspaces so Waybar only shows active/occupied ones.
hl.workspace_rule({ workspace = "1", monitor = PRIMARY_MONITOR, default = true })
