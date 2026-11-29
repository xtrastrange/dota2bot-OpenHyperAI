-- Read-only FretBots match telemetry. No gameplay actions or random calls.
local M = {}
local started, stopped = false, false
local damage = {}
local function read(o,m,...)
    if o == nil then return nil end
    local ok,v=pcall(function(o,m,...) return o[m](o,...) end,o,m,...)
    if ok then return v end
end
local function clean(v)
    if v==nil then return "-" end
    return (tostring(v):gsub("[|\r\n]","_"))
end
local function emit(kind,...)
    local row={"OHA_DIAG","0.0.1",kind,clean(math.floor(GameRules:GetDOTATime(false,false)))}
    for i=1,select("#",...) do row[#row+1]=clean(select(i,...)) end
    Debug:DiagnosticPrint(table.concat(row,"|"))
end
local function guarded(fn,...)
    local ok,err=pcall(fn,...)
    if not ok then Debug:DiagnosticPrint("OHA_DIAG|0.0.1|SERVER_ERROR|"..clean(err)) end
end
local function snapshot()
    emit("SETTINGS",Settings.difficulty,Settings.difficultyScale,Settings.allyScale,Settings.allyScaleTeam)
    for _,u in pairs(AllUnits or {}) do
        if not read(u,"IsNull") and u.stats then
            local id=u.stats.id
            local p=read(u,"GetAbsOrigin")
            emit("HERO",id,u.stats.team,u.stats.role,u.stats.isBot,u.stats.internalName,
                read(u,"IsAlive"),read(u,"GetLevel"),read(u,"GetHealth"),read(u,"GetMaxHealth"),
                p and math.floor(p.x),p and math.floor(p.y),
                read(PlayerResource,"GetNetWorth",id),read(PlayerResource,"GetGoldPerMin",id),
                read(PlayerResource,"GetXPPerMin",id),read(PlayerResource,"GetKills",id),
                read(PlayerResource,"GetDeaths",id),read(PlayerResource,"GetAssists",id),
                read(PlayerResource,"GetLastHits",id),read(PlayerResource,"GetDenies",id))
        end
    end
    for k,v in pairs(damage) do emit("HERO_DAMAGE",k,math.floor(v)) end
    damage={}
end
function M.Damage(victim,attacker,amount)
    if not started or stopped or not victim or not attacker or not victim.stats or not attacker.stats or type(amount)~="number" then return end
    local a,b=attacker.stats,victim.stats
    if a.id==nil or b.id==nil or a.team==b.team then return end
    local k=tostring(a.id)..">"..tostring(b.id)
    damage[k]=(damage[k] or 0)+amount
end
local function killed(event)
    if stopped or not event.entindex_killed then return end
    local v=EntIndexToHScript(event.entindex_killed)
    local a=event.entindex_attacker and EntIndexToHScript(event.entindex_attacker)
    if not v then return end
    local name=read(v,"GetUnitName")
    local class=read(v,"GetClassname")
    local hero=read(v,"IsRealHero")==true and read(v,"IsIllusion")~=true and read(v,"IsClone")~=true
    local building=read(v,"IsBuilding")==true or read(v,"IsTower")==true or class=="npc_dota_fort"
    local objective=name and (name=="npc_dota_roshan" or string.find(name,"miniboss",1,true) or string.find(name,"tormentor",1,true))
    if not hero and not building and not objective then return end
    emit("KILL",name or class,read(v,"GetTeamNumber"),v.stats and v.stats.id,
        read(a,"GetUnitName"),read(a,"GetTeamNumber"),a and a.stats and a.stats.id,
        hero,building,objective and true or false)
    if class=="npc_dota_fort" then
        guarded(snapshot)
        emit("END",read(v,"GetTeamNumber"))
        stopped=true
    end
end
function M.Start()
    if started then return end
    started=true
    emit("START","baseline",Settings.difficulty,Settings.allyScale)
    ListenToGameEvent("entity_killed",function(event) guarded(killed,event) end,nil)
    Timers:CreateTimer("OHA_DIAG_BASELINE",{endTime=1,callback=function()
        if stopped then return nil end
        guarded(snapshot)
        if GameRules:State_Get()>=DOTA_GAMERULES_STATE_POST_GAME then
            guarded(emit,"POST_GAME")
            stopped=true
            return nil
        end
        return 10
    end})
end
return M
