-- SPDX-License-Identifier: GPL-3.0-only
-- From the repository root run lua5.1 tests/local/services.lua
-- These modules have no chat, group or frame APIs. Only synthetic event data enters.
local hidden=setmetatable({},{
    __tostring=function() error("private value formatted") end,
    __index=function() error("private value inspected") end,
})
local W={}
assert(loadfile("Wuber/Core/Registry.lua"))("Wuber",W)
local env={ipairs=ipairs,pairs=pairs,table=table,type=type,tonumber=tonumber,tostring=tostring,
    math=math,pcall=pcall,select=select,string=string,issecretvalue=function(v) return rawequal(v,hidden) end}
for _,file in ipairs({"Theme/Tokens","RX3/Places","RX3/Travel","RX3/Studio","RX3/Local","RX3/Services"}) do
    local chunk=assert(loadfile("Wuber/"..file..".lua"))
    setfenv(chunk,env)("Wuber",W)
end
W.CheckModules()
local S,T=W.Services,W.Travel
local place=T.Find("SM")
local offer="WTS summons to SM, whisper me"
local function feed(now,who,line,channel,zone,slot)
    -- Synthetic positive zone channel ID, not a fixed client slot or required ID.
    return S.Feed(now,false,line,who,"","6. Services","","",zone or 42,slot or 6,channel or "Services")
end
local a,b="Ash Ember","Rune Hollow"
assert(S.Name(a)=="Ash-Ember" and S.Name("Ash-Ember")=="Ash-Ember")
assert(S.Name("Brûn Grâce")=="Brûn-Grâce")
for _,example in ipairs({a,b,"Ash-Ember","Brûn Grâce","Shadowfang Spellbound"}) do
    assert(S.Name(S.Name(example))==S.Name(example))
end
for _,bad in ipairs({"",hidden,123,{}," Name","Ash","Ash  Ember","A-B-C","Ash E-mber","A/ B",
        "/w Ash","Ash Ember\n/logout","A\0s B","Ash \194\160bad", "Ash |rEmber","@everyone","Ash--Ember",
        string.rep("a",70).." Ember"}) do assert(not S.Name(bad)) end
assert(not S.Route() and not S.Listening())
assert(not S.Start({name=place.name}) and not S.Start(nil))
assert(not S.InboxOn(true) and not feed(0,a,offer) and #S.List(0)==0)
assert(S.Start(place) and S.Route()==place and not S.Listening())
assert(S.Line(place)=="Hi, still summoning to Scarlet Monastery?" and not S.Line({name="made up"}))
assert(not S.Feed(0,true,offer,a,"","6. Services","","",42,6,"Services"))
assert(not S.Feed(0,hidden,offer,a,"","6. Services","","",42,6,"Services"))
for _,ch in ipairs({"Trade","General","LocalDefense","LookingForGroup","Services2","MyServices",
        "Trade (Services) sellers","World","",hidden}) do assert(not feed(0,a,offer,ch)) end
for _,id in ipairs({0,1,2,22,23,26,-1,22.3,math.huge,hidden}) do
    assert(not feed(0,a,offer,"Services",id))
end
assert(not feed(0,a,offer,"Services",42,0))
assert(not feed(0,a,offer,"Services",42,hidden))
assert(not feed(0,hidden,offer) and not feed(hidden,a,offer))
for _,bad in ipairs({hidden,false,{},42,"","Summons?","Looking for summons to SM","WTB SM summons 1g",
        "WTB SM summons pst","WTS portal to SM","LF SM summons paying 2g","LF2M SM summons available",
        "LFG SM summons available","WTS SM boosts, summons available","Need SM summons /w me",
        "Who sells SM summons?","No more summons to SM pst","WTS summons to SM http://example",
        "WTS summons to SM |Hplayer:Example|h[Example]|h","WTS summons to SM\n/run nope",
        "WTS summons to SM discord.gg/example","WTS summons to SM @everyone","WTS SMITH summons",
        "WTS summons to Ratchet","WTS summons to SM and Ratchet","WTS summons to SM?",
        "Summon me to SM 2g","Will tip 2g for summons to SM","Summons to SM unavailable",
        "Will pay 5g for SM summons","Willing to pay 1g for summons SM","SM summons done for now 1g",
        "Requesting a summon to SM 1g","I would like a summon to SM for 2g",
        "WTS summons to SM, sold out","SM summons cancelled, sorry 2g","SM summons never available",
        "Stop whisper spam for SM summons", "I paid 2g for SM summons", "They said WTS SM summons",
        "SM summons spam pst","SM summons for 5g why","WTS summons to SM for cash","Free summon SM /run nope","WTS summons to SM, join a queue at wow.test"}) do
    assert(not feed(0,a,bad),type(bad)=="string" and bad or "restricted input")
    assert(#S.List(0)==0)
end
assert(feed(0,a,offer) and feed(0,b,offer))
assert(not feed(.1,a,"Ratchet summons closed") and #S.List(.1)==2)
assert(not feed(.2,a,"SM summons closed for the night") and #S.List(.2)==1)
assert(S.List(.2)[1].name=="Rune-Hollow")
assert(not S.PrivateOffer(.3,"SM summons sold out",b) and #S.List(.3)==0)
for _,line in ipairs({offer,"Summons to SM, whisper me","WTS [Scarlet Monastery] summons 2g",
        "Summoning SM now!","SM SUMMONS 2g","Free summons to SM /w me","WTS SM Cath summons",
        "Summons available SM","WTS summons to SM","WTS summons to Scarlet Monastery",
        "SM summons ready, whisper me if interested"}) do
    S.Start(place)
    assert(feed(1,a,line),line)
end
assert(feed(2,b,offer,"Trade (Services) - City"))
assert(not feed(10,"Ash-Ember",offer))
local rows=S.List(10)
assert(#rows==2 and rows[1].at==10 and rows[1].place==place and rows[1].name=="Ash-Ember")
assert(rows[2].name=="Rune-Hollow" and rows[2].at==2)
rows[1].at,rows[1].name=99,"corrupt"
assert(S.List(10)[1].name=="Ash-Ember" and S.List(10)[1].at==10)
assert(#S.List(91.999)==2 and #S.List(92)==1 and #S.List(100)==0)
assert(feed(100,a,offer,"Trade (Services)"))
assert(not feed(100,b,offer,"Services - City",0))
assert(feed(100,b,offer,"Services - City",42))
for _,alias in ipairs({"Dire Maul","The Deadmines"}) do
    S.Start(T.Find(alias))
    assert(not feed(0,a,"WTS summons to DM"))
end
S.Start(T.Find("Stormwind"))
assert(not feed(0,a,"WTS summons to Stormwind Stockade"))
S.Start(T.Find("Ironforge"))
assert(feed(0,a,"WTS summons to IF"))
assert(not feed(0,b,"WTS summons if interested"))
for _,p in ipairs(T.places) do
    assert(S.Start(p) and #S.List(0)==0)
    assert(feed(0,a,"WTS summons to "..p.name),p.name)
    assert(S.Line(p):find(p.name,1,true))
    assert(not S.Incoming(0,false,S.Line(p),b))
    assert(S.InboxOn(true) and S.Listening())
    assert(S.Incoming(0,false,S.Line(p),b))
    local rider=S.Inbox(1)[1]
    assert(rider.name=="Rune-Hollow" and not rider.replied and S.CanReply(rider,1))
    assert(not S.Incoming(2,false,S.Line(p),b) and #S.Inbox(2)==1)
    assert(not S.NoteReply(rider,3,S.Reply(p),a))
    assert(not S.NoteReply(rider,3,S.Reply(p).." edited",b))
    assert(not S.NoteReply(rider,3,hidden,b) and not S.NoteReply(rider,3,S.Reply(p),hidden))
    assert(S.CanReply(rider,3) and S.NoteReply(rider,3,S.Reply(p),b))
    assert(S.Inbox(3)[1].replied and not S.CanReply(rider,3))
    assert(not S.Incoming(4,false,S.Line(p),b) and S.Inbox(4)[1].replied)
    assert(S.Dismiss(rider,5) and #S.Inbox(5)==0)
end
S.Start(place)
S.InboxOn(true)
local q=S.Line(place)
assert(not S.Incoming(0,false,S.Line(T.Find("Ratchet")),b))
assert(not S.Incoming(0,true,q,b) and not S.Incoming(0,false,q,hidden))
assert(not S.Incoming(0,false,hidden,b) and not S.Incoming(0,false,q.." please",b))
assert(S.Incoming(1,false,q,a))
local old=S.Inbox(1)[1]
assert(S.CanReply(old,90.999) and not S.NoteReply(old,91,S.Reply(place),a) and #S.Inbox(91)==0)
assert(S.Incoming(93,false,q,a))
assert(not S.CanReply(old,93) and not S.NoteReply(old,93,S.Reply(place),a))
assert(not S.Dismiss(old,93) and not S.Inbox(93)[1].replied)
S.InboxOn(false)
assert(not S.Listening() and #S.Inbox(94)==0)
S.InboxOn(true)
for i=1,30 do
    local sender="Example A"..string.char(65+math.floor((i-1)/26))..string.char(65+(i-1)%26)
    feed(i+94,sender,offer)
    S.Incoming(i+94,false,q,sender)
end
assert(#S.List(125)==20 and #S.Inbox(125)==20)
S.Stop()
assert(not S.Route() and #S.List(125)==0 and #S.Inbox(125)==0 and not S.Listening())
assert(not S.Incoming(126,false,q,b) and not feed(126,a,offer))
print("PASS Services filtering, 139 canonical destinations, exact inbox requests, opt-in, expiry and state isolation")
-- The optional chat filter accepts only an explicit public English ad for a
-- known destination and a nonzero event ID. No active route is required.
local function ad(text,source,zone,channel,id)
    return S.AdKey(text,source,zone,2,channel,id)
end
assert(ad(offer,a,42,"Services",123))
assert(ad(offer,b,2,"Trade - City",123))
assert(ad("Summons to SM, whisper me",a,26,"LookingForGroup",123))
assert(ad("SM summons 1g each /w me",a,26,"LookingForGroup",123))
assert(ad("Summons to SM, whisper me if interested",a,2,"Trade",123))
for _,p in ipairs(T.places) do
    assert(ad("WTS summons to "..p.name,a,2,"Trade",123),p.name)
end
assert(not ad(offer,b,2,"General",123))
assert(not ad(offer,b,0,"Trade",123))
assert(not ad(offer,b,42,"LookingForGroup",123))
assert(not ad(offer,b,2,"Trade",0))
assert(not ad(offer,b,2,"Trade",hidden))
assert(not ad(offer,hidden,42,"Services",123))
assert(not ad(hidden,a,42,"Services",123))
assert(not ad(offer,a,hidden,"Services",123))
assert(not ad(offer,a,42,hidden,123))
for _,s in ipairs({"Summoning to SM now","Need summon to SM","WTB SM summons","WTS summons to DM",
        "WTS summons SM and Ratchet","Who is selling SM summons?","WTS summons to SM: closed",
        "Meet at SM for summons","WTS SM summons |Hbad|h","SM summons cost 5g last night",
        "SM summons were 1g last year","WTS summons to SM is all I see in Trade",
        "Summons to SM should be 1g","Summons to SM from that guy were 5g"}) do
    assert(not ad(s,a,42,"Services",123),s)
end
assert(not S.Route() and not S.Listening() and #S.List(10)==0 and #S.Inbox(10)==0)
-- The only persistent-in-session hide list is controlled explicitly.
assert(S.Start(place) and feed(20,a,offer) and S.Ignore("Ash-Ember"))
assert(not S.Ignore("ASH EMBER") and S.IsIgnored("ash ember"))
assert(#S.List(21)==0 and not S.PrivateOffer(22,offer,"ASH EMBER"))
assert(not feed(23,a,offer) and feed(23,b,offer))
local ignored=S.Ignored()
ignored[1]="abc"
S.Stop()
assert(S.IsIgnored(a) and not S.IsIgnored(b) and not S.Ignore(hidden))
assert(S.Start(place) and S.InboxOn(true))
assert(not S.Incoming(10,false,q,a))
assert(S.Unignore("ASH-EMBER") and not S.Unignore(a) and #S.Ignored()==0)
assert(S.Incoming(11,false,q,a) and S.Ignore(a) and #S.Inbox(11)==0)
assert(S.Unignore(a))
for i=1,50 do assert(S.Ignore("User A"..string.char(65+math.floor((i-1)/26))..string.char(65+(i-1)%26))) end
assert(not S.Ignore(a) and #S.Ignored()==50)
S.Stop()
print("PASS bounded local ignore list, opt-in ad classification and restricted values")
