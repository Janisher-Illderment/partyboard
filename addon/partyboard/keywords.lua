-- Words that classify free-form yells. Patterns are lower case and match whole words. No Ashita dependencies.
local keywords = {}

-- { pattern, name shown on the board or false, category }. The one that comes first in the yell wins.
keywords.contents = {
    { 'exp', false, 'XP' }, { 'xp', false, 'XP' }, { 'experience', false, 'XP' },
    { 'sync', false, 'XP' }, { 'burn', false, 'XP' }, { 'merits?', 'Merit points', 'XP' },
    { 'dunes', 'Valkurm Dunes', 'XP' }, { 'valkurm', 'Valkurm Dunes', 'XP' }, { 'qufim', 'Qufim', 'XP' },
    { 'yhoator', 'Yhoator Jungle', 'XP' }, { 'yuhtunga', 'Yuhtunga Jungle', 'XP' }, { 'jungles?', 'Jungle', 'XP' },
    { 'garlaige', 'Garlaige Citadel', 'XP' }, { 'crawlers?', "Crawlers' Nest", 'XP' }, { 'eldieme', 'Eldieme Necropolis', 'XP' },
    { 'korroloka', 'Korroloka Tunnel', 'XP' }, { 'gustav', 'Gustav Tunnel', 'XP' }, { 'kuftal', 'Kuftal Tunnel', 'XP' },
    { 'teriggan', 'Cape Teriggan', 'XP' }, { 'boyahda', 'Boyahda Tree', 'XP' }, { 'bostaunieux', 'Bostaunieux Oubliette', 'XP' },
    { 'bibiki', 'Bibiki Bay', 'XP' }, { 'attohwa', 'Attohwa Chasm', 'XP' }, { 'zhayolm', 'Mount Zhayolm', 'XP' },
    { 'wajaom', 'Wajaom Woodlands', 'XP' }, { 'bhaflau', 'Bhaflau Thickets', 'XP' }, { 'caedarva', 'Caedarva Mire', 'XP' },
    { 'aydeewa', 'Aydeewa Subterrane', 'XP' }, { 'halvung', 'Halvung', 'XP' }, { 'arrapago', 'Arrapago Reef', 'XP' },

    { 'missions?', 'Mission', 'Missions' }, { 'rank %d+', 'Rank mission', 'Missions' }, { 'cop', 'Chains of Promathia', 'Missions' },
    { 'promathia', 'Chains of Promathia', 'Missions' }, { 'promy%a*', 'Promyvion', 'Missions' }, { 'zilart', 'Rise of the Zilart', 'Missions' },
    { 'zm ?%d*', 'Rise of the Zilart', 'Missions' }, { 'toau', 'Treasures of Aht Urhgan', 'Missions' }, { 'khimaira', 'Khimaira', 'Missions' },
    { 'shadow lord', 'Shadow Lord', 'Missions' }, { 'ouryu', 'Ouryu', 'Missions' }, { 'snoll', 'Snoll Tsar', 'Missions' },
    { 'tenzen', 'Tenzen', 'Missions' }, { 'diabolos', 'Diabolos', 'Missions' }, { 'airship fight', 'Airship fight', 'Missions' },

    { 'bcnm ?%d*k?', 'BCNM', 'BCNM' }, { 'ksnm ?%d*k?', 'KSNM', 'BCNM' }, { 'ks ?%d%d', 'KSNM', 'BCNM' }, { 'kcnm', 'KCNM', 'BCNM' }, { 'isnm ?%d*k?', 'ISNM', 'BCNM' },
    { 'enms?', 'ENM', 'BCNM' }, { 'uig', 'Uninvited Guests', 'BCNM' }, { 'uninvited guests', 'Uninvited Guests', 'BCNM' },
    { 'under observation', 'Under Observation', 'BCNM' }, { 'royal jelly', 'Royal Jelly', 'BCNM' },
    { 'up in arms', 'Up in Arms', 'BCNM' }, { 'maat', 'Maat', 'BCNM' }, { 'divine might', 'Divine Might', 'BCNM' },

    { 'dynamis', 'Dynamis', 'Endgame' }, { 'dyna', 'Dynamis', 'Endgame' }, { 'limbus', 'Limbus', 'Endgame' },
    { 'apollyon', 'Limbus', 'Endgame' }, { 'temenos', 'Limbus', 'Endgame' }, { 'sky', 'Sky', 'Endgame' }, { 'kirin', 'Kirin', 'Endgame' },
    { 'byakko', 'Byakko', 'Endgame' }, { 'seiryu', 'Seiryu', 'Endgame' }, { 'genbu', 'Genbu', 'Endgame' }, { 'suzaku', 'Suzaku', 'Endgame' },
    { 'hnms?', 'HNM', 'Endgame' }, { 'fafnir', 'Fafnir', 'Endgame' }, { 'nidhogg', 'Nidhogg', 'Endgame' },
    { 'behemoth', 'Behemoth', 'Endgame' }, { 'tiamat', 'Tiamat', 'Endgame' }, { 'jormungand', 'Jormungand', 'Endgame' },
    { 'vrtra', 'Vrtra', 'Endgame' }, { 'einherjar', 'Einherjar', 'Endgame' }, { 'salvage', 'Salvage', 'Endgame' },
    { 'znms?', 'ZNM', 'Endgame' }, { 'besieged', 'Besieged', 'Endgame' }, { 'nyzul', 'Nyzul Isle', 'Endgame' },
    { 'assaults?', 'Assault', 'Endgame' }, { 'leujaoam', 'Leujaoam Sanctum', 'Endgame' }, { 'mamool ja', 'Mamool Ja', 'Endgame' },
    { 'lebros', 'Lebros Cavern', 'Endgame' }, { 'periqia', 'Periqia', 'Endgame' }, { 'ilrusi', 'Ilrusi Atoll', 'Endgame' },

    { 'hw', 'Highwind', 'Other' }, { 'highwind', 'Highwind', 'Other' }, { 'eco', 'Eco-Warrior', 'Other' },
    { 'garrison', 'Garrison', 'Other' }, { 'expeditionary force', 'Expeditionary Force', 'Other' }, { 'coffers?', 'Coffer keys', 'Other' },
    { 'skill ?ups?', 'Skill up', 'Other' }, { 'quests?', 'Quest', 'Other' }, { 'nms?', 'NM', 'Other' },
}

-- No closing boundary: players write "WTSFuma" too.
keywords.trade = { 'wt[sbt]', 'selling', 'buying', '[sbt]>', 'want to buy', 'want to sell', 'wanna buy', 'wanna sell' }
-- A group can mention them too, so they do not count next to a known content and a group word.
keywords.teleport = { 'teleport', 'tele%-' }

keywords.player = { 'lfg', 'lfp', 'lfpt', 'lfxp' }
keywords.wanted = {
    more = true, mage = true, support = true, members = true, member = true, puller = true, nuker = true, melee = true, refresh = true,
    heal = true, one = true, two = true,
}
keywords.members = { 'lf%d*m', 'looking for members', 'looking for group members' }
keywords.group = { 'pt', 'party' }
keywords.negated = { 'no longer need', 'no longer looking for', 'not looking for', 'were looking for', 'no need', "don'?t need" }
keywords.full = { 'pt full', 'pt is full', 'party full', 'party is full' }

-- They only make a group next to a known content.
keywords.request = {
    'any%a* want%a*', 'any%a* wanna', 'any%a* up for', 'any%a* down for', 'who wants', 'recruiting', 'all welcome', 'spots? open',
    'any%a* for', 'need', 'interest%a*', 'can i have it', 'please assist', 'team up', 'help', 'lf', 'join',
}

-- Thanks and questions, only at the start: "ty for pt", "how do I join a party?".
keywords.chatter = { 'ty', 'thanks?', 'thank you', 'gz', 'grats', 'congrats', 'how', 'what', 'where', 'when', 'anyone know' }

keywords.jobs = {
    war = 'WAR', mnk = 'MNK', whm = 'WHM', blm = 'BLM', rdm = 'RDM', thf = 'THF', pld = 'PLD', drk = 'DRK', bst = 'BST', brd = 'BRD',
    rng = 'RNG', sam = 'SAM', nin = 'NIN', drg = 'DRG', smn = 'SMN', blu = 'BLU', cor = 'COR', pup = 'PUP', dnc = 'DNC', sch = 'SCH',
    warrior = 'WAR', monk = 'MNK', thief = 'THF', paladin = 'PLD', beastmaster = 'BST', bard = 'BRD', ranger = 'RNG', samurai = 'SAM',
    ninja = 'NIN', dragoon = 'DRG', summoner = 'SMN', corsair = 'COR', puppetmaster = 'PUP', dancer = 'DNC', scholar = 'SCH',
    tank = 'TANK', healer = 'HEALER', heals = 'HEALER', dd = 'DD', dps = 'DD',
}
-- Changed before anything else is read. Eco-Warrior is a quest, not a job.
keywords.phrases = {
    ['white mage'] = 'whm', ['black mage'] = 'blm', ['red mage'] = 'rdm', ['blue mage'] = 'blu', ['dark knight'] = 'drk',
    ['eco[ %-]warriors?'] = 'eco', ['%f[%a]lfmerit'] = 'lf merit', ['%f[%a]lfexp'] = 'lf exp',
}
-- The numbers after these words are not levels, and the ones before these others are times.
keywords.numbered = { 'missions?', 'toau', 'cop', 'zm', 'rank' }
keywords.clock = { ':%d%d', '[ap]m%f[%W]', '[ecmp][sd]t%f[%W]', 'gmt%f[%W]', 'utc%f[%W]', 'jst%f[%W]' }

return keywords
