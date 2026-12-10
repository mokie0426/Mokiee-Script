local CREDIT_MAIN = "Mokiee"
local CREDIT_SRC  = "Azura"
local VERSION     = "6.1"

local state = {
    radar_hero  = false,
    drone_on    = false,
    drone_level = 0
}

local DRONE_X_BASE = 1089806008
local DRONE_Y_BASE = -1053839852
local DRONE_Z_BASE = 1089722122
local DRONE_STEP   = 3000000
local drone_addrs  = {}

local function t(m)
    gg.toast(m)
end

local function c()
    gg.clearResults()
end

local function applyEdits(results, newValue, expectedFlag)
    if not results or #results == 0 then
        return 0
    end
    local n = 0
    for _, v in ipairs(results) do
        if v.flags == expectedFlag then
            v.value  = newValue
            v.freeze = true
            n = n + 1
        end
    end
    if n > 0 then
        gg.setValues(results)
        pcall(gg.addListItems, results)
    end
    return n
end

local function restoreByValue(moddedValue, baseValue, flag)
    local list = gg.getListItems()
    if not list or #list == 0 then
        return 0
    end
    local matches = {}
    for _, item in ipairs(list) do
        if item.flags == flag and tostring(item.value) == tostring(moddedValue) then
            table.insert(matches, item)
        end
    end
    if #matches == 0 then
        return 0
    end
    local toSet = {}
    for _, item in ipairs(matches) do
        table.insert(toSet, {
            address = item.address,
            flags   = item.flags,
            value   = baseValue,
            freeze  = false
        })
    end
    gg.setValues(toSet)
    pcall(gg.removeListItems, matches)
    return #matches
end

local function toggleRadarHero()
    if state.radar_hero then
        restoreByValue("98784247817", "98784247822", gg.TYPE_QWORD)
        state.radar_hero = false
        t("🔴 Radar HERO OFF")
        return
    end
    gg.setRanges(gg.REGION_ANONYMOUS)
    c()
    gg.searchNumber("98784247822", gg.TYPE_QWORD, false, gg.SIGN_EQUAL, 0, -1)
    local n = applyEdits(gg.getResults(100), "98784247817", gg.TYPE_QWORD)
    c()
    if n > 0 then
        state.radar_hero = true
        t("🟢 Radar HERO ON")
    else
        t("⚠️ Radar HERO: no results")
    end
end

local function getDroneValues(level)
    local d = DRONE_STEP * level
    return DRONE_X_BASE + d, DRONE_Y_BASE + d, DRONE_Z_BASE + d
end

local function applyDrone(level)
    if level == 0 then
        return 0
    end
    local x, y, z = getDroneValues(level)

    gg.setRanges(gg.REGION_C_BSS | gg.REGION_ANONYMOUS)
    c()
    gg.searchNumber("1089806008;-1053839852;1089722122", gg.TYPE_DWORD)
    local results = gg.getResults(100)
    if not results or #results == 0 then
        return 0
    end

    local edits = {}
    drone_addrs = {}

    for i = 1, #results, 3 do
        if results[i] and results[i + 1] and results[i + 2] then
            local addrX = results[i].address
            local addrY = results[i + 1].address
            local addrZ = results[i + 2].address

            table.insert(edits, {address = addrX, flags = gg.TYPE_DWORD, value = tostring(x), freeze = true})
            table.insert(edits, {address = addrY, flags = gg.TYPE_DWORD, value = tostring(y), freeze = true})
            table.insert(edits, {address = addrZ, flags = gg.TYPE_DWORD, value = tostring(z), freeze = true})

            table.insert(drone_addrs, {x = addrX, y = addrY, z = addrZ})
        end
    end

    if #edits > 0 then
        gg.setValues(edits)
        pcall(gg.addListItems, edits)
        return #drone_addrs
    end
    return 0
end

local function restoreDrone()
    if #drone_addrs == 0 then
        return
    end
    local toSet = {}
    local list = gg.getListItems() or {}
    local toRemove = {}

    for _, addr in ipairs(drone_addrs) do
        table.insert(toSet, {address = addr.x, flags = gg.TYPE_DWORD, value = tostring(DRONE_X_BASE), freeze = false})
        table.insert(toSet, {address = addr.y, flags = gg.TYPE_DWORD, value = tostring(DRONE_Y_BASE), freeze = false})
        table.insert(toSet, {address = addr.z, flags = gg.TYPE_DWORD, value = tostring(DRONE_Z_BASE), freeze = false})
    end
    gg.setValues(toSet)

    for _, item in ipairs(list) do
        for _, addr in ipairs(drone_addrs) do
            if item.address == addr.x or item.address == addr.y or item.address == addr.z then
                table.insert(toRemove, item)
            end
        end
    end
    if #toRemove > 0 then
        pcall(gg.removeListItems, toRemove)
    end
    drone_addrs = {}
end

local function toggleDrone()
    if state.drone_on then
        restoreDrone()
        state.drone_on = false
        t("🔴 Drone View OFF")
    else
        if state.drone_level == 0 then
            t("⚠️ Set a level on the slider first!")
            return
        end
        local n = applyDrone(state.drone_level)
        if n > 0 then
            state.drone_on = true
            t("🟢 Drone View ON (Level " .. state.drone_level .. ")")
        else
            t("⚠️ Drone: no results")
        end
    end
end

local function droneSlider()
    local items = {"0  ·  Default (OFF)"}
    for i = 1, 10 do
        local mark = (i == state.drone_level) and "  ✓" or ""
        table.insert(items, string.format("%2d  ·  Level %d%s", i, i, mark))
    end

    local ch = gg.choice(items, nil, "🎯 Drone Slider (0-10)\nLevel 1 is your base max\nLevel 10 is extreme")
    if not ch then
        return
    end

    local newLevel = ch - 1

    if state.drone_on then
        restoreDrone()
    end

    state.drone_level = newLevel

    if state.drone_on then
        if newLevel == 0 then
            state.drone_on = false
            t("🎯 Drone Level 0 (Turned OFF)")
        else
            local n = applyDrone(newLevel)
            if n > 0 then
                t("🎯 Drone adjusted to Level " .. newLevel)
            else
                state.drone_on = false
                t("⚠️ Failed to apply level " .. newLevel)
            end
        end
    else
        t("🎯 Saved: Level " .. newLevel .. " (Turn Drone ON)")
    end
end

local function safeMode()
    t("🛡️ Clearing Cache...")
    os.rename("/storage/emulated/0/Android/data/com.mobile.legends/cache", "/storage/emulated/0/Android/data/com.mobile.legends/anonymous")
    os.rename("/sdcard/Android/data/com.mobile.legends/cache", "/sdcard/Android/data/com.mobile.legends/anonymous")
    os.rename("/storage/emulated/0/Android/data/com.mobile.legends/files/UnityCache", "/storage/emulated/0/Android/data/com.mobile.legends/files/anonymous")
    os.rename("/sdcard/Android/data/com.mobile.legends/files/UnityCache", "/sdcard/Android/data/com.mobile.legends/files/anonymous")
    os.rename("/storage/emulated/0/Android/data/com.mobile.legends/files/dragon/BattleRecord", "/storage/emulated/0/Android/data/com.mobile.legends/files/dragon/anonymous")
    os.rename("/sdcard/Android/data/com.mobile.legends/files/dragon/BattleRecord", "/sdcard/Android/data/com.mobile.legends/files/dragon/anonymous")
    t("🛡️ Safe Mode Applied")
end

local function cleanupAll()
    local did = false
    if state.radar_hero then
        toggleRadarHero()
        did = true
    end
    if state.drone_on then
        restoreDrone()
        state.drone_on = false
        did = true
    end
    c()
    t(did and "🧹 Cleanup complete" or "🧹 Nothing to clean")
end

local function row(label, on)
    return (on and "🟢  " or "🔴  ") .. string.format("%-14s", label) .. (on and "ON " or "OFF")
end

local function menuRadar()
    while true do
        local items = {
            row("Radar HERO", state.radar_hero),
            "──────────",
            "⬅️  Back to Main Menu"
        }
        local ch = gg.choice(items, nil, "📡 Radar Features")
        if not ch or ch == 3 then
            return
        end
        if ch == 1 then
            toggleRadarHero()
        end
        gg.sleep(250)
    end
end

local function menuDrone()
    while true do
        local items = {
            row("Drone View", state.drone_on),
            "🎯  Drone Slider  : " .. state.drone_level .. "/10",
            "──────────",
            "⬅️  Back to Main Menu"
        }
        local ch = gg.choice(items, nil, "🛰️ Drone & Camera")
        if not ch or ch == 4 then
            return
        end
        if ch == 1 then
            toggleDrone()
        elseif ch == 2 then
            droneSlider()
        end
        gg.sleep(250)
    end
end

local function menuSafety()
    while true do
        local items = {
            "🛡️  Safe Mode (Clear Cache)",
            "🧹  Cleanup All (Turn off everything)",
            "──────────",
            "⬅️  Back to Main Menu"
        }
        local ch = gg.choice(items, nil, "🛡️ Safety & Utility")
        if not ch or ch == 4 then
            return
        end
        if ch == 1 then
            safeMode()
        elseif ch == 2 then
            cleanupAll()
        end
        gg.sleep(250)
    end
end

local function mainMenu()
    while true do
        local title = string.format(
            "🎮  MLBB TOOLS  v%s\n      by %s",
            VERSION, CREDIT_MAIN
        )
        local items = {
            "📡  Radar Features",
            "🛰️  Drone & Camera",
            "🛡️  Safety & Utility",
            "──────────",
            "🚪  Exit Script"
        }
        local ch = gg.choice(items, nil, title)
        if not ch then
            return
        end

        if ch == 1 then
            menuRadar()
        elseif ch == 2 then
            menuDrone()
        elseif ch == 3 then
            menuSafety()
        elseif ch == 5 then
            cleanupAll()
            t("👋 Bye!")
            os.exit()
        end
        gg.sleep(250)
    end
end

gg.alert(
    "🎮  MLBB TOOLS  v" .. VERSION .. "\n\n" ..
    "UI & Layout: " .. CREDIT_MAIN .. "\n" ..
    "Scaled Drone Slider Added!\n\n" ..
    "Tap GG's floating icon to open the menu."
)

t("🎮 MLBB Tools loaded · by " .. CREDIT_MAIN)
gg.setVisible(false)

while true do
    if gg.isVisible(true) then
        gg.setVisible(false)
        mainMenu()
    end
    gg.sleep(100)
end
