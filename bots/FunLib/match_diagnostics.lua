-- Read-only baseline diagnostics 0.0.1. No gameplay orders or random calls.
local M={}
local nextSample={}
local function read(o,m,...)
    if o==nil then return nil end
    local ok,v=pcall(function(o,m,...) return o[m](o,...) end,o,m,...)
    if ok then return v end
end
local function clean(v)
    if v==nil then return "-" end
    return (tostring(v):gsub("[|\r\n]","_"))
end
local function record(bot,mode,value,reason)
    bot.ohaDiagScores=bot.ohaDiagScores or {}
    local row=bot.ohaDiagScores[mode]
    if not row then row={}; bot.ohaDiagScores[mode]=row end
    row.value=value
    row.reason=reason
end
function M.Score(bot,mode,value,reason)
    pcall(record,bot,mode,value,reason)
    return value
end
local function sample(bot,roleFn,t)
    local loc=read(bot,"GetLocation")
    local items,ults,scores={},{},{}
    for slot=0,8 do
        local item=read(bot,"GetItemInSlot",slot)
        if item then items[#items+1]=clean(read(item,"GetName")) end
    end
    for slot=0,23 do
        local ab=read(bot,"GetAbilityInSlot",slot)
        if ab and read(ab,"IsUltimate")==true then
            ults[#ults+1]=clean(read(ab,"GetName"))..":"..clean(read(ab,"GetCooldownTimeRemaining"))
        end
    end
    for k,v in pairs(bot.ohaDiagScores or {}) do
        scores[#scores+1]=k..":"..clean(v.value)..":"..clean(v.reason)
    end
    table.sort(scores)
    local target=read(bot,"GetTarget")
    local allies=read(bot,"GetNearbyHeroes",1600,false,BOT_MODE_NONE)
    local enemies=read(bot,"GetNearbyHeroes",1600,true,BOT_MODE_NONE)
    local row={"OHA_DIAG","0.0.1","BOT",clean(math.floor(t)),clean(read(bot,"GetTeam")),
        clean(read(bot,"GetPlayerID")),clean(read(bot,"GetUnitName")),clean(roleFn(bot)),
        clean(read(bot,"GetActiveMode")),clean(read(bot,"GetActiveModeDesire")),
        clean(read(bot,"GetCurrentActionType")),clean(loc and math.floor(loc.x)),clean(loc and math.floor(loc.y)),
        clean(read(bot,"GetHealth")),clean(read(bot,"GetMaxHealth")),clean(read(bot,"GetMana")),clean(read(bot,"GetMaxMana")),
        clean(read(bot,"GetLevel")),clean(read(bot,"GetNetWorth")),clean(read(bot,"GetLastHits")),clean(read(bot,"GetDenies")),
        clean(read(target,"GetUnitName")),clean(allies and #allies),clean(enemies and #enemies),
        table.concat(items,","),table.concat(ults,","),table.concat(scores,",")}
    print(table.concat(row,"|"))
    bot.ohaDiagScores={}
end
function M.Sample(bot,roleFn)
    local t=DotaTime()
    if t<(nextSample[bot] or -10000) then return end
    nextSample[bot]=t+5
    local ok,err=pcall(sample,bot,roleFn,t)
    if not ok then
        nextSample[bot]=t+30
        print("OHA_DIAG|0.0.1|BOT_ERROR|"..clean(err))
    end
end
return M
