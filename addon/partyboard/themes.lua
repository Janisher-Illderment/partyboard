-- Colours and fonts the player can choose. No Ashita dependencies.
local themes = {}

themes.names = { 'Classic blue', "San d'Oria red", 'Bastok steel', 'Windurst green', 'Jeuno night', 'Parchment' }

-- panel: window; field: inputs; bar: title and tabs; button, selected, active: from calm to bright;
-- edge: borders; accent: headers; text and faded: a new listing and the oldest one.
themes.palettes = {
    ['Classic blue'] = {
        panel = { 0.04, 0.06, 0.18, 1 }, field = { 0.02, 0.03, 0.10, 0.9 }, bar = { 0.08, 0.11, 0.30, 1 },
        button = { 0.14, 0.20, 0.46, 1 }, selected = { 0.26, 0.36, 0.70, 1 }, active = { 0.32, 0.43, 0.78, 1 },
        edge = { 0.70, 0.74, 0.88, 1 }, accent = { 0.96, 0.88, 0.62, 1 },
        text = { 1, 1, 1, 1 }, faded = { 0.50, 0.50, 0.50, 1 },
    },
    ["San d'Oria red"] = {
        panel = { 0.13, 0.04, 0.05, 1 }, field = { 0.07, 0.02, 0.02, 0.9 }, bar = { 0.25, 0.06, 0.08, 1 },
        button = { 0.40, 0.10, 0.12, 1 }, selected = { 0.58, 0.17, 0.18, 1 }, active = { 0.72, 0.26, 0.25, 1 },
        edge = { 0.85, 0.72, 0.52, 1 }, accent = { 0.97, 0.86, 0.58, 1 },
        text = { 1, 0.98, 0.95, 1 }, faded = { 0.56, 0.51, 0.49, 1 },
    },
    ['Bastok steel'] = {
        panel = { 0.09, 0.10, 0.12, 1 }, field = { 0.04, 0.05, 0.06, 0.9 }, bar = { 0.15, 0.17, 0.20, 1 },
        button = { 0.23, 0.27, 0.32, 1 }, selected = { 0.33, 0.40, 0.48, 1 }, active = { 0.37, 0.46, 0.55, 1 },
        edge = { 0.62, 0.67, 0.73, 1 }, accent = { 0.98, 0.76, 0.45, 1 },
        text = { 1, 1, 1, 1 }, faded = { 0.54, 0.54, 0.54, 1 },
    },
    ['Windurst green'] = {
        panel = { 0.04, 0.11, 0.07, 1 }, field = { 0.02, 0.06, 0.04, 0.9 }, bar = { 0.06, 0.19, 0.12, 1 },
        button = { 0.10, 0.31, 0.20, 1 }, selected = { 0.15, 0.43, 0.28, 1 }, active = { 0.20, 0.50, 0.33, 1 },
        edge = { 0.68, 0.82, 0.62, 1 }, accent = { 0.95, 0.90, 0.60, 1 },
        text = { 1, 1, 0.97, 1 }, faded = { 0.52, 0.54, 0.51, 1 },
    },
    ['Jeuno night'] = {
        panel = { 0.08, 0.05, 0.14, 1 }, field = { 0.04, 0.02, 0.08, 0.9 }, bar = { 0.15, 0.09, 0.26, 1 },
        button = { 0.26, 0.16, 0.42, 1 }, selected = { 0.39, 0.26, 0.60, 1 }, active = { 0.52, 0.37, 0.76, 1 },
        edge = { 0.75, 0.68, 0.90, 1 }, accent = { 0.62, 0.90, 0.95, 1 },
        text = { 1, 1, 1, 1 }, faded = { 0.52, 0.51, 0.55, 1 },
    },
    ['Parchment'] = {
        panel = { 0.93, 0.87, 0.74, 1 }, field = { 0.98, 0.95, 0.87, 0.9 }, bar = { 0.80, 0.69, 0.50, 1 },
        button = { 0.85, 0.75, 0.57, 1 }, selected = { 0.77, 0.64, 0.43, 1 }, active = { 0.70, 0.56, 0.35, 1 },
        edge = { 0.42, 0.30, 0.17, 1 }, accent = { 0.36, 0.13, 0.08, 1 },
        text = { 0.13, 0.09, 0.05, 1 }, faded = { 0.41, 0.37, 0.32, 1 },
    },
}

-- Files that every Windows installation has. 'Default' keeps the font Ashita is using.
themes.font_names = { 'Default', 'Tahoma', 'Verdana', 'Trebuchet MS', 'Georgia', 'Palatino', 'Consolas' }
themes.font_files = {
    Tahoma = 'tahoma.ttf', Verdana = 'verdana.ttf', ['Trebuchet MS'] = 'trebuc.ttf',
    Georgia = 'georgia.ttf', Palatino = 'pala.ttf', Consolas = 'consola.ttf',
}

return themes
