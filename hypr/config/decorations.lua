-- Look and feel configuration (powered by Matugen COLORS table)

hl.config({
    general = {
        gaps_in = 10,
        gaps_out = 15,
        border_size = 0,
        extend_border_grab_area = 10,
        resize_on_border = true,
        col = {
            active_border = {
                colors = { COLORS.primary, COLORS.tertiary },
                angle = 45,
            },
            inactive_border = COLORS.outline_variant,
        },
    },
    group = {
        col = {
            border_active = COLORS.primary,
            border_inactive = COLORS.outline_variant,
            border_locked_active = COLORS.tertiary,
            border_locked_inactive = COLORS.outline_variant,
        },
        groupbar = {
            col = {
                active = COLORS.primary,
                inactive = COLORS.surface_container,
                locked_active = COLORS.tertiary,
                locked_inactive = COLORS.surface_container,
            },
        },
    },
    decoration = {
        dim_special = 0.3,
        rounding = 12,
        active_opacity = 0.96,
        inactive_opacity = 0.88,
        fullscreen_opacity = 1,
        blur = {
            size = 6,
            passes = 3,
            special = true,
        },
    },
})
