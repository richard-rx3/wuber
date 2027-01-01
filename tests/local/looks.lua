-- SPDX-License-Identifier: GPL-3.0-only
-- Theme Studio never changes more than it says, and the practice order never
-- leaves the page. Runs in both layouts.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local function open(layout)
    local w=H.NewWorld({frameStep=.05})
    local r=w:addClient("Emil Rider",{class="ROGUE",spot="Ratchet",faction="Horde",money=12345})
    r.W.db.layout=layout
    w:advance(4)
    local function click(id)
        local b=assert(r.W.UI.controls[id],id.." on "..tostring(r.W.UI.sheet or r.W.UI.tab))
        assert(r:clickOn(b)==b,id)
        assert(#w.errors==0,table.concat(w.errors,"\n"))
        return b
    end
    return w,r,r.W,click
end
local function flat(t)
    if type(t)~="table" then return tostring(t) end
    local out={}
    for k,v in pairs(t) do out[#out+1]=tostring(k).."="..flat(v) end
    table.sort(out)
    return table.concat(out,";")
end
for _,layout in ipairs({"phone","window"}) do
    do
        local w,r,W,click=open(layout)
        local V,S=W.view,W.Studio
        W.db.theme.motion="off"
        -- Preview and Cancel change nothing at all.
        r:slash("/wuber studio")
        local before,shown=flat(W.db),W.palette
        for i=1,11 do click("theme"..i) end
        click("tryOn")
        assert(W.palette~=shown and W.palette.name=="Colourblind-Safe" and flat(W.db)==before)
        click("cancel")
        assert(flat(W.db)==before and W.palette.name=="Classic" and not V.draft)
        -- Trying a look on ends with the page, not with the session.
        click("theme2") click("tryOn")
        assert(W.palette.name=="RX3")
        click(layout=="phone" and "goBack" or "Ride")
        assert(W.palette.name=="Classic" and flat(W.db)==before)
        -- Apply changes colours only. Motion and layout are the player's.
        r:slash("/wuber studio")
        click("theme3") click("apply")
        assert(W.db.theme.accent=="66D1FF" and W.db.theme.motion=="off" and W.db.layout==layout,"A preset changed more than colours")
        -- Slots: a full one asks first. Changing your mind, slot or theme drops the question.
        click("tab-slots") click("slot4") click("store")
        assert(W.db.slots[4].value.accent=="66D1FF")
        click("tab-themes") click("theme7") click("apply")
        click("tab-slots") click("store")
        assert(#r:findText("This replaces Frost in slot 4")==1 and W.db.slots[4].value.accent=="66D1FF")
        click("load") -- Keep it
        assert(W.db.slots[4].value.accent=="66D1FF" and not V.studio.over)
        click("store") click("slot5")
        assert(not V.studio.over and W.db.slots[4].value.accent=="66D1FF")
        click("slot4") click("store") click("tab-themes") click("tab-slots")
        assert(not V.studio.over)
        click("store") click("store")
        assert(W.db.slots[4].value.accent=="FF7A3D")
        click("slot4") click("load") -- already on
        assert(not V.draft)
        -- Codes: a bad one is refused, a good one is only a preview.
        click("tab-colours")
        r:type(W.UI.controls.code,"RX3:1:nope",false)
        click("import")
        assert(not V.draft and W.db.theme.accent=="FF7A3D")
        r:type(W.UI.controls.code,"RX3:1:A6FF00:080C0B:full:none:48:normal:14:15:55",false)
        click("import")
        assert(V.draft.accent=="A6FF00" and W.db.theme.accent=="FF7A3D")
        click("apply")
        assert(W.db.theme.accent=="A6FF00" and W.db.theme.motion=="off" and W.db.layout==layout)
        -- Typing a colour previews it once it's whole. Half a colour does nothing.
        r:type(W.UI.controls.accent,"FF5",false)
        w:advance(.5)
        assert(not V.draft and W.UI.controls.accent:GetText()=="FF5")
        r:type(W.UI.controls.accent,"FF5C8A",false)
        w:advance(.5)
        assert(V.draft.accent=="FF5C8A" and W.db.theme.accent=="A6FF00")
        click("reset")
        assert(W.db.theme.accent=="A974F5" and W.db.theme.motion=="off" and W.db.scale==1 and W.db.layout==layout)
        click("tab-looks")
        for i=1,4 do click("scaleMore") end
        assert(W.db.scale==1.2)
        click("motion")
        assert(not W.ReduceMotion())
        -- Every preset stays readable.
        for i,t in ipairs(S.presets) do assert(S.Palette(S.Preset(i)).worst>=4.5,t[1].." is hard to read") end
        for _,d in ipairs({{"111111","000000"},{"FFFFFF","FFFFFF"},{"808080","808080"},{"00FF00","FF00FF"}}) do
            local theme=S.Preset(1)
            theme.accent,theme.base=d[1],d[2]
            assert(S.Palette(theme).worst>=4.5,"A custom colour came out unreadable")
        end
        assert(#w.whispers==0 and #w.addonLog==0)
    end
    -- Eats. One water, then food + + + - -, is two stacks and 30 silver.
    do
        local w,r,W,click=open(layout)
        local E=function() return W.view.eats end
        local db=flat(W.db)
        r:slash("/wuber eats")
        click("mage")
        for _,id in ipairs({"foodMore","foodMore","foodMore","foodLess","foodLess"}) do click(id) end
        w:advance(.6)
        assert(E().water==1 and E().food==1)
        -- The phone's button has a coin and a rolling number, the window's has words.
        if layout=="phone" then assert(#r:findText("^30$")==2)
        else assert(W.UI.controls.order.caption:GetText()=="Order, 30 silver") end
        for i=1,9 do click("waterMore") end
        assert(E().water==6,"The tray holds six of each")
        click("clear")
        assert(E().water==0 and E().food==0)
        click("order") -- an empty tray can't be ordered
        assert(E().page=="order")
        click("foodMore") click("order")
        assert(#r:findText("Nothing was sent or spent.")==1 and #r:findText("Conjured Crystal Water")==0)
        click("finish")
        assert(E().page=="eats" and E().water==1 and E().food==0)
        -- The bag checklist keeps its own count.
        click("bagopen") click("wantMore") click("wantMore")
        assert(W.view.stacks==3 and E().water==1)
        assert(#W.journal==0 and flat(W.db)==db and #w.whispers==0 and #w.addonLog==0 and w.trades==0 and r.player.money==12345)
    end
end
print("PASS Theme Studio preview, apply, slots, codes, contrast and a practice order that stays on its page")
