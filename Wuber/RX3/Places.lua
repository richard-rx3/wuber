-- SPDX-License-Identifier: GPL-3.0-only
-- Destination and flight data adapted from Wuber 4.3.0 Core/Places and Core/Flights.
-- Map points are approximate. Keep this order fixed across locales and factions.
-- Append new destinations at the end, never renumber an existing destination.
local _, W = ...
local T = W.Module("RX3.Places", {})
W.Travel = T

local function P(name, kind, mapID, x, y, zone, side, aliases, areas)
    return {name=name, kind=kind, mapID=mapID, x=x, y=y, zone=zone, side=side,
            aliases=aliases, areas=areas}
end

T.places = {
    P("Undercity", "city", 1458, 0.5, 0.5, "Tirisfal Glades", "H", "the undercity;u c;uc;ucity;under city;undercit;undercty;undrcity", "1497"),
    P("Orgrimmar", "city", 1454, 0.5, 0.5, "Durotar", "H", "og;org;orgimmar;orgri;orgrim;orgrimar;orgrimmer", "1637"),
    P("Thunder Bluff", "city", 1456, 0.5, 0.5, "Mulgore", "H", "tb;thunder bluf;thunderbluff", "1638"),
    P("Stormwind", "city", 1453, 0.5, 0.5, "Elwynn Forest", "A", "storm wind;stormwind city;sw", "1519"),
    P("Ironforge", "city", 1455, 0.5, 0.5, "Dun Morogh", "A", "if;iron forge", "1537"),
    P("Darnassus", "city", 1457, 0.5, 0.5, "Teldrassil", "A", "darn;darna", "1657"),
    P("Ratchet", "town", 1413, 0.627, 0.37, "The Barrens", nil, "rachet;rachett;ratch;ratchet docks;ratchett;ratchit", "392"),
    P("Crossroads", "town", 1413, 0.517, 0.3, "The Barrens", "H", "cross roads;the crossroads;xr;xroads", "380"),
    P("Gadgetzan", "town", 1446, 0.515, 0.285, "Tanaris", nil, "gadget;gadgetsan;gadgetzen;gz", "976"),
    P("Everlook", "town", 1452, 0.615, 0.385, "Winterspring", nil, "ever look", "2255"),
    P("Cenarion Hold", "town", 1451, 0.505, 0.345, "Silithus", nil, "cenarion;ch", "3425"),
    P("Camp Mojache", "town", 1444, 0.745, 0.43, "Feralas", "H", "mojache", "1099"),
    P("Feathermoon Stronghold", "town", 1444, 0.31, 0.43, "Feralas", "A", "feathermoon", "1116"),
    P("Brackenwall Village", "town", 1445, 0.36, 0.31, "Dustwallow Marsh", "H", "bracken wall;brackenwall", "496"),
    P("Theramore", "town", 1445, 0.665, 0.49, "Dustwallow Marsh", "A", "theramore isle", "513"),
    P("Splintertree Post", "town", 1440, 0.735, 0.61, "Ashenvale", "H", "splinter tree;splintertree", "431"),
    P("Sun Rock Retreat", "town", 1442, 0.475, 0.615, "Stonetalon Mountains", "H", "sun rock;sunrock", "460"),
    P("Shadowprey Village", "town", 1443, 0.255, 0.715, "Desolace", "H", "shadowprey", "2408"),
    P("Freewind Post", "town", 1441, 0.455, 0.505, "Thousand Needles", "H", "freewind", "484"),
    P("Marshal's Refuge", "town", 1449, 0.435, 0.08, "Un'Goro Crater", nil, "marshal refuge;marshals", "541"),
    P("Nighthaven", "town", 1450, 0.52, 0.4, "Moonglade", nil, "mg;moonglade", "2361 493"),
    P("Valormok", "town", 1447, 0.22, 0.51, "Azshara", "H", "", "1237"),
    P("Auberdine", "town", 1439, 0.37, 0.44, "Darkshore", "A", "", "442"),
    P("Booty Bay", "town", 1434, 0.27, 0.77, "Stranglethorn Vale", nil, "bb;booty;bootybay", "35"),
    P("Grom'gol", "town", 1434, 0.325, 0.29, "Stranglethorn Vale", "H", "grom;grom gol;gromgol base camp", "117"),
    P("Tarren Mill", "town", 1424, 0.62, 0.2, "Hillsbrad Foothills", "H", "tarrenmill;tm", "272"),
    P("Southshore", "town", 1424, 0.505, 0.57, "Hillsbrad Foothills", "A", "south shore", "271"),
    P("Light's Hope Chapel", "town", 1423, 0.711, 0.486, "Eastern Plaguelands", nil, "lh;lhc;light hope;lights hope", "2268"),
    P("Kargath", "town", 1418, 0.04, 0.47, "Badlands", "H", "", "340"),
    P("Stonard", "town", 1435, 0.46, 0.55, "Swamp of Sorrows", "H", "", "75"),
    P("Hammerfall", "town", 1417, 0.735, 0.33, "Arathi Highlands", "H", "", "321"),
    P("Revantusk Village", "town", 1425, 0.78, 0.81, "The Hinterlands", "H", "revantusk", "3317"),
    P("Thorium Point", "town", 1427, 0.38, 0.27, "Searing Gorge", nil, "thorium", "1446"),
    P("Menethil Harbor", "town", 1437, 0.1, 0.6, "Wetlands", "A", "menethil;menethil harbour", "150"),
    P("Blackrock Mountain", "dungeon", 1428, 0.3, 0.3, "Burning Steppes", nil, "arena run;black rock;blackrock;blackrock depths;blackrock spire;blackwing lair;brd;brm;brs;brt;bwl;emp;emperor;jail;jed;lbrs;mc;molten;molten core;rend;ubrs", "25 254 1445 1584 1583 2717 2677"),
    P("Zul'Farrak", "dungeon", 1446, 0.39, 0.2, "Tanaris", nil, "farrak;zf;zul farrak;zulfa;zulfarrak entrance", "978 1176"),
    P("Dire Maul", "dungeon", 1444, 0.59, 0.45, "Feralas", nil, "diremaul;dm;dm east;dm north;dm west;dme;dmn;dmt;dmw;tribut;tribute", "2557 2577"),
    P("Maraudon", "dungeon", 1443, 0.29, 0.62, "Desolace", nil, "mara;princess run", "2100"),
    P("Scarlet Monastery", "dungeon", 1420, 0.825, 0.33, "Tirisfal Glades", nil, "arm;armory;armoury;cath;cathedral;graveyard;gy;herod;kloster;lib;library;monastery;scarlet;sm;sm arm;sm cath;sm gy;sm lib;sma;smarm;smc;smcath;smg;smgy;sml;smlib", "796"),
    P("Razorfen Kraul", "dungeon", 1413, 0.42, 0.9, "The Barrens", nil, "kral;kraul;rfk", "491 1717"),
    P("Razorfen Downs", "dungeon", 1413, 0.49, 0.94, "The Barrens", nil, "downs;rfd", "722 1316"),
    P("Wailing Caverns", "dungeon", 1413, 0.46, 0.36, "The Barrens", nil, "hdw;wailing;wc", "718"),
    P("Stratholme", "dungeon", 1423, 0.266, 0.105, "Eastern Plaguelands", nil, "baron;baron run;live;living;main gate;service entrance;service gate;strat;strath;ud;undead", "2017 2279 5916 5917"),
    P("Scholomance", "dungeon", 1422, 0.69, 0.73, "Western Plaguelands", nil, "scholo;sholo", "2057"),
    P("Uldaman", "dungeon", 1418, 0.44, 0.12, "Badlands", nil, "uld;ulda", "1337 1517"),
    P("Sunken Temple", "dungeon", 1435, 0.7, 0.54, "Swamp of Sorrows", nil, "atal;st;sunken;sunken city;tempel;temple;temple of atalhakkar", "1477 1417"),
    P("Shadowfang Keep", "dungeon", 1421, 0.45, 0.68, "Silverpine Forest", nil, "bsf;ombrecroc;schattenfang;sfk;shadowfang", "209 236"),
    P("Gnomeregan", "dungeon", 1426, 0.24, 0.39, "Dun Morogh", nil, "gno;gnome;gnomer", "721 133"),
    P("Blackfathom Deeps", "dungeon", 1440, 0.14, 0.14, "Ashenvale", nil, "bfd;bft;blackfathom;brassenoire;fathom;tsg", "719 2797"),
    P("Zul'Gurub", "dungeon", 1434, 0.53, 0.17, "Stranglethorn Vale", nil, "gurub;zg;zul gurub", "1977"),
    P("Onyxia's Lair", "dungeon", 1445, 0.52, 0.76, "Dustwallow Marsh", nil, "ony;onyxia", "2159"),
    P("Ahn'Qiraj", "dungeon", 1451, 0.29, 0.92, "Silithus", nil, "ahn qiraj;ahnqiraj temple;aq;aq20;aq40;ruins of ahnqiraj;temple of ahnqiraj", "3428 3429 3454"),
    P("The Barrens", "zone", 1413, 0.5, 0.5, nil, nil, "barrens", "17"),
    P("Tanaris", "zone", 1446, 0.5, 0.5, nil, nil, "tana", "440"),
    P("Winterspring", "zone", 1452, 0.5, 0.5, nil, nil, "ws;wspring", "618"),
    P("Silithus", "zone", 1451, 0.5, 0.5, nil, nil, "sili", "1377"),
    P("Feralas", "zone", 1444, 0.5, 0.5, nil, nil, "", "357"),
    P("Desolace", "zone", 1443, 0.5, 0.5, nil, nil, "deso", "405"),
    P("Dustwallow Marsh", "zone", 1445, 0.5, 0.5, nil, nil, "dustwallow;dwm", "15"),
    P("Thousand Needles", "zone", 1441, 0.5, 0.5, nil, nil, "1k needles;1kn;needles", "400"),
    P("Stonetalon Mountains", "zone", 1442, 0.5, 0.5, nil, nil, "stonetalon", "406"),
    P("Ashenvale", "zone", 1440, 0.5, 0.5, nil, nil, "", "331"),
    P("Un'Goro Crater", "zone", 1449, 0.5, 0.5, nil, nil, "un goro;ungoro", "490"),
    P("Felwood", "zone", 1448, 0.5, 0.5, nil, nil, "", "361"),
    P("Azshara", "zone", 1447, 0.5, 0.5, nil, nil, "", "16"),
    P("Stranglethorn Vale", "zone", 1434, 0.5, 0.5, nil, nil, "stranglethorn;stv", "33"),
    P("Hillsbrad Foothills", "zone", 1424, 0.5, 0.5, nil, nil, "hb;hillsbrad", "267"),
    P("Eastern Plaguelands", "zone", 1423, 0.5, 0.5, nil, nil, "eastern plague;epl;nax;naxx;naxxramas", "139"),
    P("Western Plaguelands", "zone", 1422, 0.5, 0.5, nil, nil, "western plague;wpl", "28"),
    P("Burning Steppes", "zone", 1428, 0.5, 0.5, nil, nil, "steppes", "46"),
    P("Searing Gorge", "zone", 1427, 0.5, 0.5, nil, nil, "", "51"),
    P("Badlands", "zone", 1418, 0.5, 0.5, nil, nil, "", "3"),
    P("Swamp of Sorrows", "zone", 1435, 0.5, 0.5, nil, nil, "sos", "8"),
    P("Blasted Lands", "zone", 1419, 0.5, 0.5, nil, nil, "dark portal;the dark portal", "4"),
    P("Arathi Highlands", "zone", 1417, 0.5, 0.5, nil, nil, "arathi", "45"),
    P("The Hinterlands", "zone", 1425, 0.5, 0.5, nil, nil, "hinterlands", "47"),
    P("Tirisfal Glades", "zone", 1420, 0.5, 0.5, nil, nil, "brill;tiris;tirisfal", "85"),
    P("Silverpine Forest", "zone", 1421, 0.5, 0.5, nil, nil, "silverpine", "130"),
    P("Mount Hyjal", "zone", 2482, 0.5, 0.5, nil, nil, "hyjal;mt hyjal", "616"),
    P("Sentinel Hill", "town", 1436, 0.566, 0.527, "Westfall", "A", "", "108"),
    P("Lakeshire", "town", 1433, 0.253, 0.59, "Redridge Mountains", "A", "", "69"),
    P("Thelsamar", "town", 1432, 0.339, 0.508, "Loch Modan", "A", "", "144"),
    P("The Sepulcher", "town", 1421, 0.456, 0.424, "Silverpine Forest", "H", "sepulcher", "228"),
    P("Darkshire", "town", 1431, 0.776, 0.444, "Duskwood", "A", "", "42"),
    P("Refuge Pointe", "town", 1417, 0.458, 0.461, "Arathi Highlands", "A", "refuge point", "320"),
    P("Aerie Peak", "town", 1425, 0.111, 0.461, "The Hinterlands", "A", "aerie", "348"),
    P("Nethergarde Keep", "town", 1419, 0.655, 0.244, "Blasted Lands", "A", "nethergarde", "1438"),
    P("Chillwind Camp", "town", 1422, 0.429, 0.85, "Western Plaguelands", "A", "chillwind", "3197"),
    P("Flame Crest", "town", 1428, 0.656, 0.242, "Burning Steppes", "H", "flamecrest", "251"),
    P("Morgan's Vigil", "town", 1428, 0.844, 0.683, "Burning Steppes", "A", "morgan vigil;morgans", "2418"),
    P("Rog'mar", "town", 2548, 0.596, 0.451, "The Riverglades", "H", "rog mar", "16743"),
    P("Tidegear Coast", "town", nil, nil, nil, nil, "A", "tidegear", ""),
    P("Powderfuse Port", "town", 2548, 0.779, 0.526, "The Riverglades", nil, "powderfuse", "16727"),
    P("Farholde Keep", "town", 2548, 0.606, 0.816, nil, "A", "farholde", "16724"),
    P("Rut'theran Village", "town", 1438, 0.584, 0.939, "Teldrassil", "A", "rut theran;ruttheran", "702"),
    P("Astranaar", "town", 1440, 0.345, 0.48, "Ashenvale", "A", "astranar", "415"),
    P("Thalanaar", "town", 1444, 0.895, 0.459, "Feralas", "A", "", "489"),
    P("Stonetalon Peak", "town", 1442, 0.365, 0.072, "Stonetalon Mountains", "A", "", "467"),
    P("Nijel's Point", "town", 1443, 0.647, 0.104, "Desolace", "A", "nijel;nijels", "608"),
    P("Bloodvenom Post", "town", 1448, 0.344, 0.539, "Felwood", "H", "bloodvenom", "1997"),
    P("Zoram'gar Outpost", "town", 1440, 0.122, 0.338, "Ashenvale", "H", "zoram gar;zoramgar", "2897"),
    P("Talrendis Point", "town", 1447, 0.119, 0.775, "Azshara", "A", "talrendis", "3137"),
    P("Talonbranch Glade", "town", 1448, 0.625, 0.242, "Felwood", "A", "talonbranch", "1998"),
    P("Camp Taurajo", "town", 1413, 0.445, 0.591, "The Barrens", "H", "taurajo", "378"),
    P("Summit of Eternity", "town", 2482, 0.686, 0.441, "Mount Hyjal", nil, "", "16849"),
    P("Tainted Foothills", "town", 2482, 0.551, 0.825, "Mount Hyjal", nil, "", "16853"),
    P("City of Dalaran", "dungeon", 1416, 0.088, 0.596, "Alterac Mountains", nil, "dal;dala;dalaran;dalaran city", "16544"),
    P("Alcaz Prison", "dungeon", 1445, 0.754, 0.139, "Dustwallow Marsh", nil, "alcaz;alcaz island;ap", "2079"),
    P("Blackmaw Hold", "dungeon", 1447, 0.386, 0.332, "Azshara", nil, "blackmaw;bmh", ""),
    P("Excavation Site: Wetlands", "dungeon", 1437, 0.507, 0.611, "Wetlands", nil, "es;excavation;excavation site", "16732"),
    P("Krol'dok Stronghold", "dungeon", 2548, 0.375, 0.382, "The Riverglades", nil, "krol;krol dok;kroldok;ks", ""),
    P("Ruins of Lordaeron", "dungeon", 1420, 0.632, 0.675, "Tirisfal Glades", nil, "lorda;lordaeron;rol", "16611 153"),
    P("The Drowned City", "dungeon", 1434, 0.216, 0.277, "Stranglethorn Vale", nil, "dc;drowned;drowned city;sunken city;tdc", ""),
    P("The Hall of Thanes", "dungeon", 1455, 0.283, 0.476, "Ironforge", nil, "hot;thanes", "16919"),
    P("The Shaper's Terrace", "dungeon", 1449, 0.482, 0.055, "Un'Goro Crater", nil, "shapers;terrace", ""),
    P("Ragefire Chasm", "dungeon", 1454, 0.526, 0.49, "Orgrimmar", nil, "ragefeu;ragefire;rfa;rfc", "2437"),
    P("Stormwind Stockade", "dungeon", 1453, 0.508, 0.67, "Stormwind", nil, "stockade;stockades;stocks;stormwind stockades;verlies", "717"),
    P("The Deadmines", "dungeon", 1436, 0.419, 0.728, "Westfall", nil, "dead mines;deadmine;dm;mines;mortemines;todesminen;van cleef;vancleef;vc", "1581"),
    P("Valanaar", "town", 2521, 0.622, 0.726, "Zephras Isle", nil, "", "16638"),
    P("Alterac Mountains", "zone", 1416, 0.5, 0.5, nil, nil, "alterac", "36"),
    P("Loch Modan", "zone", 1432, 0.5, 0.5, nil, nil, "", "38"),
    P("Duskwood", "zone", 1431, 0.5, 0.5, nil, nil, "", "10"),
    P("Westfall", "zone", 1436, 0.5, 0.5, nil, nil, "", "40"),
    P("Redridge Mountains", "zone", 1433, 0.5, 0.5, nil, nil, "redridge", "44"),
    P("Wetlands", "zone", 1437, 0.5, 0.5, nil, nil, "", "11"),
    P("Deadwind Pass", "zone", 1430, 0.5, 0.5, nil, nil, "deadwind", "41"),
    P("The Riverglades", "zone", 2548, 0.5, 0.5, nil, nil, "", "16591"),
    P("Shen'dralas", "zone", 2652, 0.5, 0.5, nil, nil, "shen dralas", "16651"),
    P("Durotar", "zone", 1411, 0.5, 0.5, nil, nil, "razor hill;razorhill;senjin;senjin village", "14"),
    P("Mulgore", "zone", 1412, 0.5, 0.5, nil, nil, "bloodhoof;bloodhoof village", "215"),
    P("Dun Morogh", "zone", 1426, 0.5, 0.5, nil, nil, "", "1"),
    P("Elwynn Forest", "zone", 1429, 0.5, 0.5, nil, nil, "elwynn;goldshire", "12"),
    P("Teldrassil", "zone", 1438, 0.5, 0.5, nil, nil, "dolanaar", "141"),
    P("Darkshore", "zone", 1439, 0.5, 0.5, nil, nil, "", "148"),
    P("Zephras Isle", "zone", 2521, 0.5, 0.5, nil, nil, "zephras", "16593"),
    P("The Barrow Deeps", "dungeon", 2482, 0.689, 0.625, "Mount Hyjal", nil, "barrow;barrow deeps;bd", ""),
    P("Barrow Deeps: Winterspring", "dungeon", 1452, 0.498, 0.472, "Winterspring", nil, "", ""),
    P("Hyjal Summit", "dungeon", 2482, 0.898, 0.327, "Mount Hyjal", nil, "hs", ""),
    -- Approximate inn landmark. Keep the authored village flight separate
    -- from a request for anywhere in Dun Morogh.
    P("Kharanos", "town", 1426, 0.474, 0.525, "Dun Morogh", "A", "", ""),
}

-- Additional entrances. Values are destination index, x, y, map width and radius in yards.
T.doors = {
    [1416] = {
        {107, 0.088, 0.596, 2800, 250},  -- City of Dalaran
    },
    [1418] = {
        {45, 0.665, 0.44, 2487, 150},  -- Uldaman
        {45, 0.352, 0.11, 2487, 150},  -- Uldaman
    },
    [1420] = {
        {112, 0.632, 0.675, 4519, 40},  -- Ruins of Lordaeron
    },
    [1421] = {
        {107, 0.694, 0.457, 4200, 250},  -- City of Dalaran
    },
    [1423] = {
        {43, 0.416, 0.165, 4302, 250},  -- Stratholme
    },
    [1427] = {
        {35, 0.348, 0.853, 2231, 160},  -- Blackrock Mountain
        {35, 0.321, 0.947, 2231, 160},  -- Blackrock Mountain
        {35, 0.268, 0.726, 2231, 80},  -- Blackrock Mountain
        {35, 0.408, 0.956, 2231, 160},  -- Blackrock Mountain
    },
    [1428] = {
        {35, 0.294, 0.383, 2929, 250},  -- Blackrock Mountain
        {35, 0.284, 0.173, 2929, 150},  -- Blackrock Mountain
        {35, 0.223, 0.076, 2929, 150},  -- Blackrock Mountain
    },
    [1434] = {
        {113, 0.216, 0.277, 6381, 150},  -- The Drowned City
    },
    [1436] = {
        {118, 0.419, 0.728, 3500, 200},  -- The Deadmines
    },
    [1437] = {
        {110, 0.507, 0.611, 4135, 200},  -- Excavation Site: Wetlands
    },
    [1444] = {
        {37, 0.648, 0.301, 6950, 250},  -- Dire Maul
        {37, 0.603, 0.301, 6950, 250},  -- Dire Maul
        {37, 0.626, 0.249, 6950, 250},  -- Dire Maul
    },
    [1445] = {
        {108, 0.754, 0.139, 5250, 150},  -- Alcaz Prison
    },
    [1447] = {
        {109, 0.386, 0.332, 5071, 200},  -- Blackmaw Hold
        {109, 0.35, 0.235, 5071, 200},  -- Blackmaw Hold
    },
    [1449] = {
        {115, 0.482, 0.055, 3700, 60},  -- The Shaper's Terrace
    },
    [1452] = {
        {137, 0.498, 0.472, 7100, 200},  -- Barrow Deeps: Winterspring
    },
    [1453] = {
        {117, 0.508, 0.67, 1738, 25},  -- Stormwind Stockade
        {117, 0.524, 0.7, 1738, 25},  -- Stormwind Stockade
    },
    [1454] = {
        {116, 0.526, 0.49, 1403, 25},  -- Ragefire Chasm
    },
    [1455] = {
        {114, 0.283, 0.476, 791, 25},  -- The Hall of Thanes
    },
    [1458] = {
        {112, 0.725, 0.115, 959, 40},  -- Ruins of Lordaeron
    },
    [2482] = {
        {136, 0.689, 0.625, 3473, 200},  -- The Barrow Deeps
        {138, 0.898, 0.327, 3473, 200},  -- Hyjal Summit
    },
    [2521] = {
        {119, 0.622, 0.726, 5562, 250},  -- Valanaar
    },
    [2548] = {
        {111, 0.375, 0.382, 4850, 150},  -- Krol'dok Stronghold
    },
}
T.instances = {
	[33] = "Shadowfang Keep", [43] = "Wailing Caverns", [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps",
	[70] = "Uldaman", [90] = "Gnomeregan", [109] = "Sunken Temple", [129] = "Razorfen Downs",
	[189] = "Scarlet Monastery", [209] = "Zul'Farrak", [229] = "Blackrock Mountain", [230] = "Blackrock Mountain",
	[249] = "Onyxia's Lair", [289] = "Scholomance", [309] = "Zul'Gurub", [329] = "Stratholme", [349] = "Maraudon",
	[409] = "Blackrock Mountain", [429] = "Dire Maul", [469] = "Blackrock Mountain", [509] = "Ahn'Qiraj", [531] = "Ahn'Qiraj",
	-- (2.9.9)
	[34] = "Stormwind Stockade", [36] = "The Deadmines", [389] = "Ragefire Chasm", [2959] = "City of Dalaran",
	[2970] = "The Drowned City", [2974] = "Blackmaw Hold", [2994] = "Alcaz Prison", [2998] = "Excavation Site: Wetlands",
	[2999] = "Ruins of Lordaeron", [3001] = "The Shaper's Terrace", [3039] = "Krol'dok Stronghold", [3065] = "The Hall of Thanes",
	[2981] = "Hyjal Summit", [3052] = "The Barrow Deeps", -- (3.0.0)
}

-- WoW Forever 1.60.1 taxi table. Node ID -> {destination index, faction}.
-- Isolated flight masters remain searchable without invented routes.
T.nodes = {
    [2] = {4, "A"},  -- Stormwind
    [4] = {80, "A"},  -- Sentinel Hill
    [5] = {81, "A"},  -- Lakeshire
    [6] = {5, "A"},  -- Ironforge
    [7] = {34, "A"},  -- Menethil Harbor
    [8] = {82, "A"},  -- Thelsamar
    [10] = {83, "H"},  -- The Sepulcher
    [11] = {1, "H"},  -- Undercity
    [12] = {84, "A"},  -- Darkshire
    [13] = {26, "H"},  -- Tarren Mill
    [14] = {27, "A"},  -- Southshore
    [16] = {85, "A"},  -- Refuge Pointe
    [17] = {31, "H"},  -- Hammerfall
    [18] = {24, "H"},  -- Booty Bay
    [19] = {24, "A"},  -- Booty Bay
    [20] = {25, "H"},  -- Grom'gol
    [21] = {29, "H"},  -- Kargath
    [22] = {3, "H"},  -- Thunder Bluff
    [23] = {2, "H"},  -- Orgrimmar
    [25] = {8, "H"},  -- Crossroads
    [26] = {23, "A"},  -- Auberdine
    [27] = {95, "A"},  -- Rut'theran Village
    [28] = {96, "A"},  -- Astranaar
    [29] = {17, "H"},  -- Sun Rock Retreat
    [30] = {19, "H"},  -- Freewind Post
    [31] = {97, "A"},  -- Thalanaar
    [32] = {15, "A"},  -- Theramore
    [33] = {98, "A"},  -- Stonetalon Peak
    [37] = {99, "A"},  -- Nijel's Point
    [38] = {18, "H"},  -- Shadowprey Village
    [39] = {9, "A"},  -- Gadgetzan
    [40] = {9, "H"},  -- Gadgetzan
    [41] = {13, "A"},  -- Feathermoon Stronghold
    [42] = {12, "H"},  -- Camp Mojache
    [43] = {86, "A"},  -- Aerie Peak
    [44] = {22, "H"},  -- Valormok
    [45] = {87, "A"},  -- Nethergarde Keep
    [48] = {100, "H"},  -- Bloodvenom Post
    [49] = {21, "A"},  -- Nighthaven
    [52] = {10, "A"},  -- Everlook
    [53] = {10, "H"},  -- Everlook
    [55] = {14, "H"},  -- Brackenwall Village
    [56] = {30, "H"},  -- Stonard
    [58] = {101, "H"},  -- Zoram'gar Outpost
    [61] = {16, "H"},  -- Splintertree Post
    [64] = {102, "A"},  -- Talrendis Point
    [65] = {103, "A"},  -- Talonbranch Glade
    [66] = {88, "A"},  -- Chillwind Camp
    [67] = {28, "A"},  -- Light's Hope Chapel
    [68] = {28, "H"},  -- Light's Hope Chapel
    [69] = {21, "H"},  -- Nighthaven
    [70] = {89, "H"},  -- Flame Crest
    [71] = {90, "A"},  -- Morgan's Vigil
    [72] = {11, "H"},  -- Cenarion Hold
    [73] = {11, "A"},  -- Cenarion Hold
    [74] = {33, "A"},  -- Thorium Point
    [75] = {33, "H"},  -- Thorium Point
    [76] = {32, "H"},  -- Revantusk Village
    [77] = {104, "H"},  -- Camp Taurajo
    [79] = {20, "HA"},  -- Marshal's Refuge
    [80] = {7, "HA"},  -- Ratchet
    [559] = {105, "HA"},  -- Summit of Eternity
    [3203] = {91, "H"},  -- Rog'mar
    [3205] = {92, "A"},  -- Tidegear Coast
    [3242] = {106, "HA"},  -- Tainted Foothills
    [3274] = {93, "H"},  -- Powderfuse Port
    [3275] = {93, "A"},  -- Powderfuse Port
    [3276] = {94, "A"},  -- Farholde Keep
}

-- Crossings. Legs are traversable in either direction by the specified faction.
T.boats = {
    {23, 11, "H", "Zeppelin"},
    {23, 20, "H", "Zeppelin"},
    {11, 20, "H", "Zeppelin"},
    {80, 18, "H", "Boat"},
    {80, 19, "A", "Boat"},
    {7, 32, "A", "Boat"},
    {7, 26, "A", "Boat"},
    {26, 27, "A", "Boat"},
}

-- Directed taxi legs, as destination node and estimated seconds at 30 yards/second.
T.legs = {
    [2] = {4, 78, 5, 113, 6, 259, 12, 116, 19, 244, 45, 176, 71, 157},
    [4] = {2, 81, 5, 130, 12, 97, 19, 185},
    [5] = {2, 112, 4, 133, 12, 60, 71, 61, 3276, 132},
    [6] = {2, 210, 7, 129, 8, 101, 14, 265, 16, 253, 43, 298, 66, 294, 67, 348, 74, 86},
    [7] = {6, 89, 8, 163, 14, 107, 16, 113},
    [8] = {6, 109, 7, 152, 16, 163, 3276, 184},
    [10] = {11, 112, 13, 96},
    [11] = {10, 106, 13, 141, 17, 300, 21, 495, 68, 262, 76, 284},
    [12] = {2, 88, 4, 93, 5, 60, 19, 171, 45, 97},
    [13] = {10, 100, 11, 139, 17, 118, 76, 195},
    [14] = {6, 206, 7, 110, 16, 74, 43, 71, 66, 81},
    [16] = {6, 270, 7, 126, 8, 170, 14, 87, 43, 72},
    [17] = {11, 259, 13, 116, 21, 259, 76, 90, 3203, 326},
    [18] = {20, 102, 21, 406, 56, 266},
    [19] = {2, 220, 4, 181, 12, 175},
    [20] = {18, 81, 21, 327, 56, 205},
    [21] = {11, 497, 17, 263, 18, 416, 20, 313, 56, 281, 70, 86, 75, 56, 3203, 127},
    [22] = {23, 207, 25, 158, 29, 181, 30, 204, 38, 158, 40, 290, 42, 252, 44, 269, 55, 238, 77, 87},
    [23] = {22, 225, 25, 110, 40, 417, 44, 99, 48, 252, 53, 319, 55, 228, 61, 89},
    [25] = {22, 182, 23, 142, 29, 150, 30, 184, 40, 303, 42, 252, 44, 168, 48, 253, 55, 163, 58, 230, 61, 162, 77, 90, 80, 52},
    [26] = {27, 84, 28, 176, 32, 674, 33, 181, 37, 291, 41, 472, 49, 151, 64, 299, 65, 189},
    [27] = {26, 85},
    [28] = {26, 148, 33, 153, 64, 148},
    [29] = {22, 174, 25, 149, 38, 143},
    [30] = {22, 225, 25, 194, 40, 93, 42, 123, 77, 137},
    [31] = {32, 159, 39, 171, 41, 178},
    [32] = {26, 621, 31, 163, 37, 334, 39, 156, 64, 235, 80, 115},
    [33] = {26, 177, 28, 154, 37, 127},
    [37] = {26, 282, 32, 307, 33, 119, 41, 232},
    [38] = {22, 178, 29, 199, 42, 196},
    [39] = {31, 177, 32, 154, 73, 197, 79, 104},
    [40] = {22, 304, 23, 350, 25, 300, 30, 87, 42, 199, 55, 222, 72, 233, 79, 107},
    [41] = {26, 467, 31, 154, 37, 227, 73, 159},
    [42] = {22, 259, 25, 264, 30, 107, 38, 201, 40, 201, 72, 130},
    [43] = {6, 255, 14, 68, 16, 76, 66, 53, 67, 164},
    [44] = {22, 257, 23, 121, 25, 172, 48, 232, 53, 130, 61, 93},
    [45] = {2, 189, 12, 92, 71, 208},
    [48] = {23, 258, 25, 241, 44, 241, 53, 190, 69, 165},
    [49] = {26, 142, 52, 130, 65, 61},
    [52] = {49, 121, 64, 176, 65, 122, 3242, 135},
    [53] = {23, 304, 44, 136, 48, 195, 69, 134, 3242, 136},
    [55] = {22, 224, 23, 217, 25, 162, 40, 222},
    [56] = {18, 260, 20, 188, 21, 285, 70, 197, 3203, 170},
    [58] = {25, 228, 61, 167},
    [61] = {23, 96, 25, 160, 44, 96, 58, 166},
    [64] = {26, 301, 28, 153, 32, 241, 52, 178, 65, 283, 80, 135},
    [65] = {26, 187, 49, 67, 52, 120, 64, 282},
    [66] = {6, 259, 14, 85, 43, 65, 67, 146},
    [67] = {6, 367, 43, 162, 66, 149},
    [68] = {11, 261, 76, 141},
    [69] = {48, 157, 53, 142},
    [70] = {21, 100, 56, 213, 75, 72, 3203, 137},
    [71] = {2, 151, 5, 63, 45, 210, 74, 103, 3276, 131},
    [72] = {40, 241, 42, 130, 79, 97},
    [73] = {39, 188, 41, 175, 79, 92},
    [74] = {6, 93, 71, 96},
    [75] = {21, 70, 70, 77},
    [76] = {11, 285, 13, 159, 17, 93, 68, 139},
    [77] = {22, 114, 25, 79, 30, 125},
    [79] = {39, 103, 40, 113, 72, 100, 73, 94},
    [80] = {25, 68, 32, 105, 64, 132},
    [559] = {3242, 62},
    [3203] = {17, 328, 21, 120, 56, 154, 70, 133},
    [3242] = {52, 125, 53, 132, 559, 62},
    [3276] = {5, 131, 8, 173, 71, 123},
}
