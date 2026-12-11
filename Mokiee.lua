--[[
  MLBB Tools v6.4  ·  Anti-Cheat & Radar Edition
  Main Developer: Mokiee
  Source Features: Azura
  Requires: GameGuardian (Lua API)
  Educational use only.
--]]

local CREDIT_MAIN = "Mokiee"
local CREDIT_SRC  = "Azura"
local VERSION     = "6.4"

local state = {
    radar_hero = false,
    ac_alert   = false
}

local function t(m)
    gg.toast(m)
end

local function c()
    gg.clearResults()
end

local function safeRename(srcPath, dstPath)
    local ok, err = os.rename(srcPath, dstPath)
    return ok and true or false, err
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

-- ═══════════════════════════════════════════════════════════
--  ANTI-CHEAT DETECTION MODULE
-- ═══════════════════════════════════════════════════════════
local function detectSpeedHack()
    local ok, speed = pcall(gg.getSpeed)
    if ok and type(speed) == "number" and speed ~= 1.0 then
        return true, "GG Speedhack detected (" .. tostring(speed) .. "x)"
    end
    return false, nil
end

local function detectTargetProcess()
    local ok, info = pcall(gg.getTargetInfo)
    if not ok or type(info) ~= "table" then
        return true, "Unable to read target process info (possible hook/sandbox)"
    end
    if info.x64 == nil and info.processName == nil then
        return true, "Incomplete target process metadata"
    end
    return false, nil
end

local function detectDebuggerOrHook()
    if type(debug) == "table" and type(debug.gethook) == "function" then
        local hookFn = pcall(debug.gethook) and debug.gethook() or nil
        if hookFn ~= nil then
            return true, "Active Lua debug hook detected"
        end
    end
    return false, nil
end

local function detectSuspiciousPaths()
    local paths = {
        "/data/local/tmp",
        "/system/xbin/su",
        "/system/bin/su",
        "/sbin/su"
    }
    local found = {}
    for _, p in ipairs(paths) do
        local f = io.open(p, "r")
        if f then
            f:close()
            table.insert(found, p)
        end
    end
    if #found > 0 then
        return true, "Suspicious path accessible: " .. table.concat(found, ", ")
    end
    return false, nil
end

local function runAntiCheatScan(showPopup)
    local findings = {}

    local checks = {
        detectSpeedHack,
        detectTargetProcess,
        detectDebuggerOrHook,
        detectSuspiciousPaths
    }

    for _, fn in ipairs(checks) do
        local flagged, reason = fn()
        if flagged and reason then
            table.insert(findings, "• " .. reason)
        end
    end

    state.ac_alert = (#findings > 0)

    if #findings > 0 then
        t("🚨 Anti-Cheat Alert: " .. #findings .. " issue(s) found")
        if showPopup then
            gg.alert(
                "🚨 ANTI-CHEAT DETECTION REPORT\n\n" ..
                "Status: WARNING (" .. #findings .. " detected)\n\n" ..
                table.concat(findings, "\n") .. "\n\n" ..
                "Tip: Disable speedhack/hooks or turn off active mods before continuing."
            )
        end
    else
        t("✅ Anti-Cheat Check: Clean")
        if showPopup then
            gg.alert(
                "✅ ANTI-CHEAT DETECTION REPORT\n\n" ..
                "Status: CLEAR\n" ..
                "No speedhack, active debug hook, or basic anomalies detected."
            )
        end
    end

    return #findings > 0, findings
end

-- ═══════════════════════════════════════════════════════════
--  UTILITY & SAFETY
-- ═══════════════════════════════════════════════════════════
local function safeMode()
    t("🛡️ Applying Safe Mode...")
    local pairsToRename = {
        {
            "/storage/emulated/0/Android/data/com.mobile.legends/cache",
            "/storage/emulated/0/Android/data/com.mobile.legends/anonymous"
        },
        {
            "/sdcard/Android/data/com.mobile.legends/cache",
            "/sdcard/Android/data/com.mobile.legends/anonymous"
        },
        {
            "/storage/emulated/0/Android/data/com.mobile.legends/files/UnityCache",
            "/storage/emulated/0/Android/data/com.mobile.legends/files/anonymous"
        },
        {
            "/sdcard/Android/data/com.mobile.legends/files/UnityCache",
            "/sdcard/Android/data/com.mobile.legends/files/anonymous"
        },
        {
            "/storage/emulated/0/Android/data/com.mobile.legends/files/dragon/BattleRecord",
            "/storage/emulated/0/Android/data/com.mobile.legends/files/dragon/anonymous"
        },
        {
            "/sdcard/Android/data/com.mobile.legends/files/dragon/BattleRecord",
            "/sdcard/Android/data/com.mobile.legends/files/dragon/anonymous"
        }
    }

    local moved = 0
    for _, pair in ipairs(pairsToRename) do
        local ok = safeRename(pair[1], pair[2])
        if ok then
            moved = moved + 1
        end
    end
    t("🛡️ Safe Mode done (" .. moved .. " path(s) moved)")
end

local function cleanupAll()
    local did = false
    if state.radar_hero then
        toggleRadarHero()
        did = true
    end
    state.ac_alert = false
    c()
    t(did and "🧹 Cleanup complete" or "🧹 Nothing to clean")
end

-- ═══════════════════════════════════════════════════════════
--  MENU UI
-- ═══════════════════════════════════════════════════════════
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

local function menuAntiCheat()
    while true do
        local statusLabel = state.ac_alert and "🚨 Alert Detected" or "✅ Clean / Unchecked"
        local items = {
            "🔍  Run Full Detection Scan",
            "⚡  Quick Toast Check",
            "📊  Status: " .. statusLabel,
            "──────────",
            "⬅️  Back to Main Menu"
        }
        local ch = gg.choice(items, nil, "🕵️ Anti-Cheat Detection")

        if not ch or ch == 5 then
            return
        end
        if ch == 1 then
            runAntiCheatScan(true)
        elseif ch == 2 then
            runAntiCheatScan(false)
        elseif ch == 3 then
            t("Status: " .. statusLabel)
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
            "🕵️  Anti-Cheat Detection",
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
            menuAntiCheat()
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

-- ═══════════════════════════════════════════════════════════
--  STARTUP
-- ═══════════════════════════════════════════════════════════
gg.alert(
    "🎮  MLBB TOOLS  v" .. VERSION .. "\n\n" ..
    "UI & Layout: " .. CREDIT_MAIN .. "\n" ..
    "Radar Map & Drone removed;\nAnti-Cheat checks added.\n\n" ..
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
