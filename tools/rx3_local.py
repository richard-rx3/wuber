#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Validate the exact local runtime, run the offline suites and build a reproducible private test ZIP."""
import argparse
import hashlib
from pathlib import Path
import re
import shlex
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DIR = ROOT / 'Wuber'
VERSION = '4.7.0'
MODULES = ('Core/Registry Theme/Tokens RX3/Labels RX3/Places RX3/Travel RX3/Studio RX3/Motion '
           'RX3/Discovery RX3/Local RX3/Services RX3/PickupData RX3/PickupScene RX3/Phone RX3/Window RX3/Practice '
           'RX3/Interface RX3/Art RX3/Pages RX3/Request RX3/Live RX3/Readiness RX3/Wire RX3/Network '
           'RX3/Ride RX3/Drive RX3/Extras RX3/Looks RX3/Launch').split()
SKINS = ('arcane_plasma colorblind_safe daylight_deluxe fel_fire frost liquid_gold '
         'midnight_neon molten shadow').split()
CASES = ['discovery', 'services', 'simulation_world', 'live_world', 'practice', 'screens', 'travel', 'upgrade',
         'readiness', 'wire', 'network', 'board', 'request', 'motion', 'film', 'covered', 'pictures', 'forms', 'navigate', 'layouts', 'drive', 'looks']
STATIC = {'Wuber.toc', 'Bindings.xml', 'LICENSE', 'NOTICE.txt', 'RX3-GUIDE.txt',
          'Media/fonts/Inter-Medium.ttf', 'Media/fonts/Inter-Regular.ttf',
          'Media/fonts/Inter-Bold.ttf', 'Media/fonts/OFL.txt',
          'Media/icon.tga', 'Media/pin.tga', 'Media/portal_still.tga', 'Media/circle.tga'}
STATIC.update('Media/skins/layer_' + s + '_1.tga' for s in SKINS)
PICKUP = {"Media/Pickup/" + name + ".tga" for name in ("map", "sheet1", "sheet2", "sheet3", "sheet4", "sheet5")}
STATIC.update(PICKUP)
# 4.7.0: the two layouts, the imp, the seal and clock, the tray, tab pictures and headings.
NEXT = ('arc_gap arc_thick arc_thin hand hand_light hand_small imp_acts imp_jump imp_point look_phone look_window parts ripple runes seal '
        'portal_tint spin_food spin_water star tabs_glow tabs_tint tray turn_gear turn_question').split()
STATIC.update('Media/RX3Next/' + name + '.tga' for name in NEXT)
STATIC.update({'Media/RX3Next/Texturina-Bold.ttf','Media/RX3Next/Texturina-OFL.txt',
               'Media/rx3_tabs.tga','Media/rx3_tabs_anim.tga','Media/eats_gnome.tga'})
STATIC.update({'Media/fold.tga','Media/icons.tga','Media/eats_sign.tga','Media/v3/glyph.tga','Media/v3/corner.tga'})
EXPECTED = STATIC | {name + '.lua' for name in MODULES}
# Defence in depth. The exact list, module tests and simulator are separate controls.
DENY = re.compile(r'\b(?:C_ChatInfo|C_PartyInfo|C_TradeInfo|C_Club|C_Mail|C_LFGList|ChatFrameUtil|'
                  r'Send(?:Chat|Addon)Message\w*|RegisterAddonMessagePrefix|'
                  r'GetChannelName|Join\w*Channel\w*|LeaveChannelByName|SetChannelPassword|CHAT_MSG_\w+|'
                  r'UnitGUID|UnitName|UnitFullName|IsInGroup|IsInRaid|GetNumGroupMembers|GetNumSubgroupMembers|'
                  r'GROUP_ROSTER_UPDATE|GetRaidRosterInfo|GetPlayerInfoByGUID|'
                  r'ChatFrame_\w+|InviteUnit|AcceptGroup|DeclineGroup|LeaveParty|'
                  r'UninviteUnit|PromoteToLeader|ConvertToRaid|FollowUnit|TargetUnit|'
                  r'AcceptTrade|ClickTradeButton|InitiateTrade|CancelTrade|SetTradeMoney|'
                  r'PickupContainerItem|PickupItem|UseContainerItem|UseItemByName|'
                  r'CastSpell\w*|ConfirmSummon|CancelSummon|SendMail|'
                  r'SetOverrideBinding\w*|SecureActionButtonTemplate|macrotext\w*|'
                  r'RegisterStateDriver|UnregisterStateDriver|SetAttribute|'
                  r'RunScript|RunMacro\w*|loadstring|setfenv|getfenv|dofile|loadfile|'
                  r'IsFounder|IsCreator|IsVig|VIG_REVOKED|AdvertPlan|AdvertText|'
                  r'PRICE_SETTLE|MIN_PRICE|WuberNet|WUBERT|autoInvite|autoTrade|'
                  r'autoReply|autoPublic|autoAccept|autoLeave|groupShare|watchPublic)\b')

# Only Wire may use an addon data transport. Live and Request own the remaining chat controls.
# Pin exact occurrences. In particular, no file may call SendChatMessage.
ALLOWED = {
    'RX3/Wire.lua': {'C_ChatInfo': 1, 'SendAddonMessage': 2, 'RegisterAddonMessagePrefix': 2, 'CHAT_MSG_ADDON': 1,
                     'GetChannelName': 2, 'JoinTemporaryChannel': 2},
    'RX3/Live.lua': {'CHAT_MSG_CHANNEL': 1, 'CHAT_MSG_WHISPER': 1, 'CHAT_MSG_WHISPER_INFORM': 1, 'UnitName': 1,
                     'ChatFrame_AddMessageEventFilter': 1, 'ChatFrame_RemoveMessageEventFilter': 1, 'ChatFrameUtil': 1},
    'RX3/Request.lua': {'ChatFrame_OpenChat': 1, 'ChatFrameUtil': 2,
                        'RegisterStateDriver': 2, 'UnregisterStateDriver': 2,
                        'SetAttribute': 5, 'SecureActionButtonTemplate': 1, 'macrotext1': 2},
}

def require(value, msg):
    if not value:
        raise SystemExit(msg)

def check():
    paths = list(DIR.rglob('*'))
    require(not any(p.is_symlink() for p in paths), 'No symlinks permitted')
    actual = {p.relative_to(DIR).as_posix() for p in paths if p.is_file()}
    require(actual == EXPECTED, 'Unexpected or missing files: ' + repr(sorted(actual ^ EXPECTED)))
    for path in PICKUP:
        data = (DIR/path).read_bytes()
        require(len(data) == 18+1024*1024*4 and data[:3] == bytes([0,0,2]) and
                data[12:18] == bytes([0,4,0,4,32,8]), "Invalid pickup texture: "+path)
    toc = (DIR/'Wuber.toc').read_text(encoding='utf-8').splitlines()
    require('## Version: ' + VERSION in toc and '## X-RX3-Stage: Private' in toc, 'Wrong version')
    require('## X-Wuber-Test-Build: 1' in toc, 'Candidate marker missing')
    require([s for s in toc if s.startswith('## SavedVariables')] == ['## SavedVariables: WuberDB'],
            'Unexpected saved variable')
    require([s.replace('\\','/') for s in toc if s and not s.startswith('#')] ==
            [s+'.lua' for s in MODULES], 'Load order changed')
    binding = ET.parse(DIR/'Bindings.xml').getroot()
    require(len(binding)==1 and binding[0].get('name')=='WUBER_TOGGLE' and
            (binding[0].text or '').strip()=='if SlashCmdList and SlashCmdList["WUBER"] then SlashCmdList["WUBER"]("") end',
            'Only the window toggle is allowed')
    for path in sorted(actual):
        if path.endswith(('.lua','.xml','.toc')):
            body=(DIR/path).read_text(encoding='utf-8')
            tokens=DENY.findall(body)
            uses={t:tokens.count(t) for t in set(tokens)}
            require(uses==ALLOWED.get(path,{}), path+' capability change '+repr(uses))
            if path=='RX3/Request.lua':
                require(body.count('"/w "')==1 and 'local msg="/w "..name.." "..line' in body,
                        'Review the private request template')
                require('b:SetAttribute("macrotext1",msg)' in body and
                        'b:RegisterForClicks("LeftButtonUp")' in body, 'Review action bindings')
            if path=='RX3/Wire.lua':
                require('pcall(JoinTemporaryChannel,ROOM)' in body and 'ROOM,PREFIX,EVENT="WuberRX3PvE","RX3PV460","CHAT_MSG_ADDON"' in body,
                        'Review channel change')
                require('send(query,"CHANNEL",slot)' in body and 'send(payload,"WHISPER",sender)' in body,
                        'Review discovery transport')
            if path=='RX3/Live.lua':
                require('UnitName("player")' in body, 'Only self identification allowed')
            require('\0' not in body and not body.startswith('\x1bLua'), 'Binary code in '+path)
    print('PASS local package boundary,',len(actual),'files and',len(MODULES),'modules',flush=True)

def run(argv):
    subprocess.run(argv, cwd=ROOT, check=True)

def build(destination):
    destination.parent.mkdir(parents=True,exist_ok=True)
    require(not destination.exists(), 'Output already exists. Choose a new path.')
    with zipfile.ZipFile(destination,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as f:
        for rel in sorted(EXPECTED):
            blob=zipfile.ZipInfo('Wuber/'+rel, (2026,12,31,0,0,0))
            blob.create_system=3
            blob.external_attr=0o100644 << 16
            f.writestr(blob,(DIR/rel).read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
    with zipfile.ZipFile(destination) as f:
        require(f.testzip() is None and len(f.infolist())==len(EXPECTED), 'Damaged archive')
        for rel in EXPECTED:
            require(f.read('Wuber/'+rel)==(DIR/rel).read_bytes(), rel+' changed')
    print('SHA-256',hashlib.sha256(destination.read_bytes()).hexdigest(),destination.name)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--lua',default='lua5.1',help='Command for a Lua 5.1 interpreter')
    parser.add_argument('--zip',type=Path,help='New output ZIP. Omit for checks only.')
    args=parser.parse_args()
    check()
    lua=shlex.split(args.lua)
    run(lua+['tools/check.lua','--warn'])
    for subdir in ['Wuber','tests/local']:
        run([sys.executable,'scrub-check.py',subdir,'--patterns','scrub-patterns.public.txt'])
    for name in CASES:
        run(lua+['tests/local/'+name+'.lua'])
    check()
    if args.zip:
        build(args.zip.resolve())

if __name__=='__main__':
    main()
