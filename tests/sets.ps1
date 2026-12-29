# Which test groups belong to which kind of change. set.ps1 runs one or more of them; check.ps1 still runs everything.
# A pattern stands for every group whose whole name it matches. Keep a group in the set of what it is really about.
$sets = [ordered]@{
    combat  = 'rules', 'sim', 'melee', 'moves', 'signature', 'immunity', 'hexes', 'weapons', 'tempo', 'alerts'   # formulas, skills, spells
    enemies = 'folk', 'ranks_\w+', 'field_(bruiser|operator|breaker|drone)', 'paths_\w+'                          # what monsters are like, rank by rank
    bosses  = 'boss_\w+'
    keeper  = 'threshold', 'lastlab', 'keeper_\w+'
    dims    = 'surge', 'surge_ranks', 'surge_far', 'surge_two', 'after_surge_\w+', 'surge_(bruiser|operator|breaker)_(2|4|5|6|7|9|10)'
    dims2   = 'surge_(bruiser|operator|breaker)_(11|12|13|14|15|16)'                                                    # Captain to Major General
    dims3   = 'surge_(bruiser|operator|breaker|saboteur)_(17|18|19|20|21|22|23|24)'                                         # Lieutenant General and up: later, with buffing drugs and good equipment (see the backlog)
    drone   = 'drone', 'split_drone', 'field_drone', 'ranks_drone\w*'
    gear    = 'gear', 'ghosts', 'trade', 'finds', 'loom', 'glowcaps', 'exchange'
    quests  = 'quests', 'errands', 'places', 'later', 'notes', 'explore', 'secret', 'meek', 'errands_\w+'
    city    = 'town', 'zones', 'maps', 'land', 'road', 'strikes', 'contracts', 'vaults', 'tricks'
    sites   = 'cleanroom', 'showroom', 'payroll', 'coldsite', 'entrances', 'site\d+_\w+', 'minute'                                                    # Cold Sites
    dungeons = 'den', 'den_\w+', 'academy\w*', 'heist', 'heist_\w+', 'grow', 'grow_\w+', 'cornices', 'spincycle', 'sealedlot', 'unbuilt', 'exchange_\w+', 'delve_\w+', 'descent', 'shaft', 'shaft_\w+', 'out_\w+'
    growing = 'promotion', 'paragon', 'shrines', 'templar', 'journey_\w+', 'full_\w+'                                        # levels, classes, a whole playthrough
    coop    = 'group', 'world', 'together', 'save'
}
# What a change usually needs.
$changes = [ordered]@{
    balance = 'combat', 'enemies', 'dims'   # monster numbers and skills
    skills  = 'combat', 'coop'
    items   = 'gear', 'coop'
    content = 'quests', 'city'
    windows = @()                           # nothing headless looks at the screen: -Play
}