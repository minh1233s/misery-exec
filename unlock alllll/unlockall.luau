
local ef = table.insert
local ch = table.concat
local y = {}
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local k = Players.LocalPlayer
local m = k.Name
local al = k.PlayerScripts.Assets.ViewModels
local f = "AybrixConfig"
local e = f .. "/default.json"
local ai = {
["AutoLoadConfig"] = true,
["LastLoadedConfig"] = "default",
["ActiveSkins"] = {},
["CurrentMaterial"] = "SmoothPlastic",
["MaterialEnabled"] = false,
["Transparency"] = 0
}
-- star executor file bridge.
-- writefile/readfile/isfile/makefolder are served by engine/server.py and stay
-- inside <install>/workspace, so the config survives rejoins and executor
-- restarts. Every call is optional: if an API is missing (plain executor) or
-- the local server is not up yet, the settings stay in getgenv() for the
-- session instead of erroring out of the unlock pass. The same code still runs
-- under dtc/phobia, where the workspace lives in ~/.PhantomHook.
local SCV = {}
do
SCV.legacy = {"AbyrixConfig/default.json", "AbyrixConfig/settings/default.json"}
SCV.memkey = "__star_skin_config"
SCV.sig = nil
function SCV.api(name)
local ok, env = pcall(function() return getgenv() end)
if ok and type(env) == "table" and type(env[name]) == "function" then return env[name] end
if type(_G[name]) == "function" then return _G[name] end
return nil
end
function SCV.call(name, ...)
local fn = SCV.api(name)
if not fn then return false end
return pcall(fn, ...)
end
function SCV.isfile(path)
local ok, exists = SCV.call("isfile", path)
return ok and exists == true
end
function SCV.read(path)
if not SCV.isfile(path) then return nil end
local ok, body = SCV.call("readfile", path)
if ok and type(body) == "string" and body ~= "" then return body end
return nil
end
function SCV.write(path, text)
SCV.call("makefolder", f)
local ok = SCV.call("writefile", path, text)
return ok
end
function SCV.encode(value)
local ok, text = pcall(HttpService.JSONEncode, HttpService, value)
if ok and type(text) == "string" and text ~= "" then return text end
return nil
end
function SCV.decode(text)
local ok, value = pcall(HttpService.JSONDecode, HttpService, text)
if ok and type(value) == "table" then return value end
return nil
end
function SCV.memory(value)
local ok, env = pcall(function() return getgenv() end)
if not ok or type(env) ~= "table" then return nil end
if value ~= nil then env[SCV.memkey] = value end
return env[SCV.memkey]
end
function SCV.snapshot()
return {
ActiveSkins = ai.ActiveSkins,
CurrentMaterial = ai.CurrentMaterial,
MaterialEnabled = ai.MaterialEnabled,
Transparency = ai.Transparency,
Charms = ai.Charms,
Wraps = ai.Wraps,
Finishers = ai.Finishers,
}
end
function SCV.signature()
local parts = {tostring(ai.CurrentMaterial), tostring(ai.MaterialEnabled), tostring(ai.Transparency)}
local function add(tbl, tag)
if type(tbl) ~= "table" then return end
local keys = {}
for key, value in pairs(tbl) do
if type(key) == "string" and type(value) == "string" then keys[#keys + 1] = key .. "=" .. value end
end
table.sort(keys)
for _, item in ipairs(keys) do parts[#parts + 1] = tag .. ":" .. item end
end
add(ai.ActiveSkins, "skin")
add(ai.Charms, "charm")
add(ai.Wraps, "wrap")
add(ai.Finishers, "finisher")
return table.concat(parts, "|")
end
function SCV.apply(state)
if type(state) ~= "table" then return end
if type(state.ActiveSkins) == "table" then ai.ActiveSkins = state.ActiveSkins end
if type(state.CurrentMaterial) == "string" then ai.CurrentMaterial = state.CurrentMaterial end
if type(state.MaterialEnabled) == "boolean" then ai.MaterialEnabled = state.MaterialEnabled end
if type(state.Transparency) == "number" then ai.Transparency = state.Transparency end
if type(state.Charms) == "table" then ai.Charms = state.Charms end
if type(state.Wraps) == "table" then ai.Wraps = state.Wraps end
if type(state.Finishers) == "table" then ai.Finishers = state.Finishers end
end
end
local function da()
SCV.call("makefolder", f)
end
local function go()
local state = SCV.snapshot()
local text = SCV.encode(state)
local saved = false
if text then
saved = SCV.write(e, text)
end
SCV.memory(state)
if saved then SCV.sig = SCV.signature() end
return saved
end
local function eo()
local text = SCV.read(e)
if not text then
for _, path in ipairs(SCV.legacy) do
text = SCV.read(path)
if text then
SCV.write(e, text)
break
end
end
end
if text then
SCV.apply(SCV.decode(text))
else
SCV.apply(SCV.memory())
end
SCV.sig = SCV.signature()
end
eo()
local ao = {
["Assault Rifle"] = {"10B Visits", "AK-47", "AKEY-47", "Augmented Rifle", "Boneclaw Rifle", "Drum Gun", "Gingerbread Augmented Rifle", "Glorious Assault Rifle", "Pearl Rifle", "Phoenix Rifle"},
["Battle Axe"] = {"Balloon Axe", "Ban Axe", "Cerulean Axe", "Glorious Battle Axe", "Keyttle Axe", "Mimic Axe", "Nordic Axe", "Street Sign", "The Shred", "Tiki Axe"},
["Bow"] = {"Balloon Bow", "Bat Bow", "Beloved Bow", "Compound Bow", "Dream Bow", "Frostbite Bow", "Glorious Bow", "Key Bow", "Palm Bow", "Raven Bow"},
["Burst Rifle"] = {"Aqua Burst", "Bullpup Burst", "Electro Rifle", "Glorious Burst Rifle", "Keyst Rifle", "Pine Burst", "Pixel Burst", "Sand Bullpup Burst", "Spectral Burst"},
["Chainsaw"] = {"Blobsaw", "Buzzsaw", "Festive Buzzsaw", "Glorious Chainsaw", "Handsaws", "Mega Drill", "Sharksaw"},
["Crossbow"] = {"Arch Crossbow", "Campfire Crossbow", "Crossbone", "Frostbite Crossbow", "Glorious Crossbow", "Harpoon Crossbow", "Pixel Crossbow", "Spider Crossbow", "Violin Crossbow"},
["Daggers"] = {"Aces", "Bat Daggers", "Broken Hearts", "Cookies", "Crystal Daggers", "Cursed Daggers", "Glorious Daggers", "Keynais", "Paper Planes", "Shurikens", "Starfish", "Toaster"},
["Distortion"] = {"Bubble Distortion", "Cyber Distortion", "Electropunk Distortion", "Experiment D15", "Glorious Distortion", "Magma Distortion", "Plasma Distortion", "Sleighstortion"},
["Energy Pistols"] = {"Apex Pistols", "Enerkey Pistols", "Glorious Energy Pistols", "Hacker Pistols", "Hydro Pistols", "Hyperlaser Guns", "New Year Energy Pistols", "Sol Pistols", "Soul Pistols", "Void Pistols"},
["Energy Rifle"] = {"Apex Rifle", "Enerkey Rifle", "Glorious Energy Rifle", "Hacker Rifle", "Hydro Rifle", "New Year Energy Rifle", "Sol Rifle", "Soul Rifle", "Void Rifle"},
["Exogun"] = {"Exogourd", "Glorious Exogun", "Midnight Festive Exogun", "Pearl Exogun", "Ray Gun", "Repulsor", "Singularity", "Wondergun"},
["Fists"] = {"Boxing Gloves", "Brass Knuckles", "Crab Claws", "Festive Fists", "Fist", "Fists of Hurt", "Glorious Fists", "Pirate Hook", "Pumpkin Claws", "Spy Gloves", "Towerstone Fists"},
["Flamethrower"] = {"Bubblethrower", "Extinguisher", "Glitterthrower", "Glorious Flamethrower", "Jack O'Thrower", "Keythrower", "Lamethrower", "Pixel Flamethrower", "Rainbowthrower", "Snowblower"},
["Flare Gun"] = {"Banana Flare", "Dynamite Gun", "Firework Gun", "Glorious Flare Gun", "Pocket Volcano", "Vexed Flare Gun", "Wrapped Flare Gun"},
["Flashbang"] = {"Camera", "Disco Ball", "Glorious Flashbang", "Lightbulb", "Pixel Flashbang", "Shining Star", "Skullbang", "Sol"},
["Freeze Ray"] = {"Bubble Ray", "Cooler", "Glorious Freeze Ray", "Gum Ray", "Spider Ray", "Temporal Ray", "Wrapped Freeze Ray"},
["Grappler"] = {"Arcade Claw", "Fishing Rod", "Genie Lamp", "Glorious Grappler", "Lasso", "Lifeguard Grappler", "Web Shooters"},
["Grenade"] = {"Batnade", "Cuddle Bomb", "Dynamite", "Fizz Bomb", "Frozen Grenade", "Glorious Grenade", "Jingle Grenade", "Keynade", "Soul Grenade", "Water Balloon", "Whoopee Cushion"},
["Grenade Launcher"] = {"Balloon Launcher", "Coconut Launcher", "Gearnade Launcher", "Glorious Grenade Launcher", "Skull Launcher", "Snowball Launcher", "Swashbuckler", "Uranium Launcher"},
["Gunblade"] = {"Batblade", "Boneblade", "Crude Gunblade", "Elf's Gunblade", "Glorious Gunblade", "Gunsaw", "Hyper Gunblade", "Keyblade", "Sharkbite"},
["Handgun"] = {"Blaster", "Gingerbread Handgun", "Glorious Handgun", "Gumball Handgun", "Hand Gun", "Pixel Handgun", "Pumpkin Handgun", "Sandgun", "Stealth Handgun", "Towerstone Handgun", "Warp Handgun"},
["Jump Pad"] = {"Bounce House", "Flamingo Floatie", "Glorious Jump Pad", "Jolly Man", "Shady Chicken Sandwich", "Spider Web", "Trampoline"},
["Katana"] = {"Arch Katana", "Crystal Katana", "Cutlass", "Evil Trident", "Glorious Katana", "Keytana", "Lightning Bolt", "Linked Sword", "New Year Katana", "Pixel Katana", "Riptide Katana", "Saber", "Stellar Katana", "Swordfish"},
["Knife"] = {"Armature.001", "Balisong", "Birthday Candle", "Caladbolg", "Candy Cane", "Chancla", "Glorious Knife", "Karambat", "Karambit", "Keylisong", "Keyrambit", "Machete", "Pencil", "Shark Tooth", "Trophy Knife"},
["Maul"] = {"Ban Hammer", "Clown Hammer", "Excalibur", "Giant Popsicle", "Glorious Maul", "Ice Maul", "Jeremiah", "Sleigh Maul", "Starforge Maul"},
["Medkit"] = {"Box of Chocolates", "Briefcase", "Bucket of Candy", "Glorious Medkit", "Ice Cream", "Laptop", "Medkitty", "Milk & Cookies", "Sandwich"},
["Minigun"] = {"Fighter Jet", "Glorious Minigun", "Lasergun 3000", "Pixel Minigun", "Pumpkin Minigun", "Shark Minigun", "Wrapped Minigun"},
["Molotov"] = {"Arch Molotov", "Campfire Stick", "Coffee", "Glorious Molotov", "Hot Coals", "Lava Lamp", "Ship In A Bottle", "Torch", "Vexed Candle"},
["Paintball Gun"] = {"Boba Gun", "Brain Gun", "Glorious Paintball Gun", "Ketchup Gun", "Lemonade Gun", "Paintballoon Gun", "Slime Gun", "Snowball Gun"},
["Permafrost"] = {"Glorious Permafrost", "Ice Permafrost", "Permafrost.rbxm", "Permasand", "Snowman Permafrost", "Starforge Permafrost", "Temporal Permafrost", "Xenofrost"},
["RPG"] = {"Cupcake Launcher", "Firework Launcher", "Glorious RPG", "Nuke Launcher", "Pencil Launcher", "Pumpkin Launcher", "RPKEY", "Rocket Launcher", "Spaceship Launcher", "Squid Launcher", "Sundae Launcher"},
["Revolver"] = {"Boneclaw Revolver", "Cruise Revolver", "Desert Eagle", "Glorious Revolver", "Keyvolver", "Peppergun", "Peppermint Sheriff", "Sheriff"},
["Riot Shield"] = {"Broken Surfboard", "Door", "Energy Shield", "Glorious Riot Shield", "Masterpiece", "Sled", "Tombstone Shield"},
["Satchel"] = {"Advanced Satchel", "Bag o' Money", "Glorious Satchel", "Lifeguard Satchel", "Notebook Satchel", "Pizza Box", "Potion Satchel", "Suspicious Gift"},
["Scythe"] = {"Anchor", "Bat Scythe", "Bug Net", "Cryo Scythe", "Crystal Scythe", "Glorious Scythe", "Keythe", "Palm Scythe", "Plastic Flamingo", "Sakura Scythe", "Scythe of Death"},
["Shorty"] = {"Balloon Shorty", "Bubble Shorty", "Cannon Shorty", "Demon Shorty", "Glorious Shorty", "Lovely Shorty", "Not So Shorty", "Too Shorty", "Wrapped Shorty"},
["Shotgun"] = {"Balloon Shotgun", "Broomstick", "Cactus Shotgun", "Glorious Shotgun", "Hyper Shotgun", "Shark Shotgun", "Shotkey", "Wrapped Shotgun"},
["Slingshot"] = {"Boneshot", "Glorious Slingshot", "Goalpost", "Harp", "Keyshot", "Lucky Horseshoe", "Palmshot", "Reindeer Slingshot", "Slingshotula", "Stick"},
["Smoke Grenade"] = {"Balance", "Beach Ball", "Emoji Cloud", "Eyeball", "Glorious Smoke Grenade", "Hourglass", "Snowglobe"},
["Sniper"] = {"Campfire Sniper", "Event Horizon", "Eyething Sniper", "Gingerbread Sniper", "Glorious Sniper", "Hyper Sniper", "Keyper", "Kraken Sniper", "Light Fifty", "Pixel Sniper"},
["Spear"] = {"Chark Kebab", "Fork", "Giant Pencil", "Glorious Spear", "Gravelight", "Plunger", "Studio Light", "Thunderpike"},
["Spray"] = {"Boneclaw Spray", "Campfire Spray", "Glorious Spray", "Key Spray", "Lovely Spray", "Nail Gun", "Pine Spray", "Spray Bottle"},
["Subspace Tripmine"] = {"DIY Tripmine", "Dev-in-the-Box", "Don't Press", "Glorious Subspace Tripmine", "Hazard Sign", "Pot o' Keys", "Spring", "Trick or Treat"},
["Trowel"] = {"Garden Shovel", "Glorious Trowel", "Paintbrush", "Plastic Shovel", "Pumpkin Carver", "Scooper", "Snow Shovel"},
["Uzi"] = {"Arch Uzi", "Demon Uzi", "Ducky Uzi", "Electro Uzi", "Glorious Uzi", "Keyzi", "Money Gun", "Pine Uzi", "Water Uzi"},
["War Horn"] = {"Air Horn", "Boneclaw Horn", "Glorious War Horn", "Lifeguard Whistle", "Mammoth Horn", "Megaphone", "Trumpet"},
["Warper"] = {"Arcane Warper", "Bubbler", "Electropunk Warper", "Experiment W4", "Frost Warper", "Glitter Warper", "Glorious Warper", "Hotel Bell"},
["Warpstone"] = {"Cyber Warpstone", "Electropunk Warpstone", "Glorious Warpstone", "Teleport Disc", "Unstable Warpstone", "Warp Juice", "Warpbone", "Warpeye", "Warpstar"},
["Wildcat"] = {"Glorious Wildcat", "Mimic Wildcat", "Plasma Wildcat", "Shadow Wildcat", "Towerstone Wildcat"},
}
local l = {"Plastic", "SmoothPlastic", "Neon", "Metal", "Wood", "WoodPlanks", "Marble", "Slate", "Concrete", "Granite", "Brick", "Pebble", "Cobblestone", "CorrodedMetal", "DiamondPlate", "Foil", "Glass", "Grass", "Ice", "Sand", "Fabric", "ForceField"}
local af = {
["10B Visits"] = "rbxassetid://122165086598560",
["AK-47"] = "rbxassetid://17691132793",
["AKEY-47"] = "rbxassetid://80017496220683",
["Augmented Rifle"] = "rbxassetid://18770192853",
["Aces"] = "rbxassetid://139089881483398",
["Advanced Satchel"] = "rbxassetid://113860326910548",
["Air Horn"] = "rbxassetid://111168146142976",
["Anchor"] = "rbxassetid://18766866743",
["Apex Pistols"] = "rbxassetid://136156057859453",
["Apex Rifle"] = "rbxassetid://88144772234151",
["Aqua Burst"] = "rbxassetid://18837670807",
["Arcane Warper"] = "rbxassetid://83632373572638",
["Arch Crossbow"] = "rbxassetid://94981733362451",
["Arch Katana"] = "rbxassetid://94679283541658",
["Arch Molotov"] = "rbxassetid://96589300342777",
["Arch Uzi"] = "rbxassetid://139852585731073",
["Armature.001"] = "rbxassetid://104026327618871",
["Assault Rifle"] = "rbxassetid://17160682738",
["Bag o' Money"] = "rbxassetid://129192426700659",
["Balance"] = "rbxassetid://18766866168",
["Balisong"] = "rbxassetid://93303458333011",
["Balloon Axe"] = "rbxassetid://102429983628211",
["Balloon Bow"] = "rbxassetid://128957010941029",
["Balloon Launcher"] = "rbxassetid://137862701599991",
["Balloon Shorty"] = "rbxassetid://75590262133322",
["Balloon Shotgun"] = "rbxassetid://17821234823",
["Ban Axe"] = "rbxassetid://111046431576859",
["Ban Hammer"] = "rbxassetid://126491383967029",
["Banana Flare"] = "rbxassetid://123589213761955",
["Bat Bow"] = "rbxassetid://108984987378619",
["Bat Daggers"] = "rbxassetid://92001964015225",
["Bat Scythe"] = "rbxassetid://131711174838548",
["Battle Axe"] = "rbxassetid://93390542043222",
["Beach Ball"] = "rbxassetid://98068366944697",
["Beloved Bow"] = "rbxassetid://110219131386799",
["Birthday Candle"] = "rbxassetid://74148583096733",
["Blaster"] = "rbxassetid://17821234554",
["Blobsaw"] = "rbxassetid://17825963589",
["Boba Gun"] = "rbxassetid://18768830660",
["Boneblade"] = "rbxassetid://126327381608481",
["Boneclaw Horn"] = "rbxassetid://138360812591331",
["Boneclaw Revolver"] = "rbxassetid://119174697609264",
["Boneclaw Rifle"] = "rbxassetid://100015754284323",
["Boneclaw Spray"] = "rbxassetid://114078818081911",
["Boneshot"] = "rbxassetid://86606957688341",
["Bounce House"] = "rbxassetid://71226436012588",
["Bow"] = "rbxassetid://17160802080",
["Box of Chocolates"] = "rbxassetid://132421415091712",
["Boxing Gloves"] = "rbxassetid://17672060486",
["Brain Gun"] = "rbxassetid://85970592668118",
["Brass Knuckles"] = "rbxassetid://106879679389340",
["Briefcase"] = "rbxassetid://18142172067",
["Broken Hearts"] = "rbxassetid://74156924296351",
["Broken Surfboard"] = "rbxassetid://114987869792187",
["Broomstick"] = "rbxassetid://118061559757082",
["Bubble Distortion"] = "rbxassetid://73319804282513",
["Bubble Ray"] = "rbxassetid://18766865819",
["Bubble Shorty"] = "rbxassetid://111294137896866",
["Bubbler"] = "rbxassetid://106002684466857",
["Bubblethrower"] = "rbxassetid://76812523297712",
["Bucket of Candy"] = "rbxassetid://93791981490691",
["Bug Net"] = "rbxassetid://115620701626004",
["Burst Rifle"] = "rbxassetid://17160801983",
["Buzzsaw"] = "rbxassetid://74057448201836",
["Cactus Shotgun"] = "rbxassetid://131606483507460",
["Caladbolg"] = "rbxassetid://101180142582964",
["Camera"] = "rbxassetid://18766865640",
["Campfire Crossbow"] = "rbxassetid://76911697867059",
["Campfire Sniper"] = "rbxassetid://127790438907599",
["Campfire Spray"] = "rbxassetid://129294699009828",
["Campfire Stick"] = "rbxassetid://83823494489693",
["Candy Cane"] = "rbxassetid://124021545052910",
["Cannon Shorty"] = "rbxassetid://137616738436928",
["Cerulean Axe"] = "rbxassetid://76353832683350",
["Chainsaw"] = "rbxassetid://17160801873",
["Chancla"] = "rbxassetid://17672060795",
["Chark Kebab"] = "rbxassetid://74005839754537",
["Coconut Launcher"] = "rbxassetid://77621998397460",
["Coffee"] = "rbxassetid://17672061538",
["Compound Bow"] = "rbxassetid://17672234242",
["Cookies"] = "rbxassetid://114482325531769",
["Cooler"] = "rbxassetid://117258208589940",
["Crab Claws"] = "rbxassetid://127492118111080",
["Crossbone"] = "rbxassetid://103469183638638",
["Crossbow"] = "rbxassetid://140211832612284",
["Crude Gunblade"] = "rbxassetid://126996645502136",
["Cruise Revolver"] = "rbxassetid://72223124823807",
["Cryo Scythe"] = "rbxassetid://119930754357379",
["Crystal Daggers"] = "rbxassetid://126221748659600",
["Crystal Katana"] = "rbxassetid://88872493010693",
["Crystal Scythe"] = "rbxassetid://73971549402646",
["Cuddle Bomb"] = "rbxassetid://116801887274189",
["Cupcake Launcher"] = "rbxassetid://100541838356180",
["Cutlass"] = "rbxassetid://77773371747122",
["Cyber Distortion"] = "rbxassetid://88995062151276",
["Cyber Warpstone"] = "rbxassetid://133002984228937",
["DIY Tripmine"] = "rbxassetid://85747991601740",
["Daggers"] = "rbxassetid://91885384580845",
["Demon Shorty"] = "rbxassetid://116443498278384",
["Demon Uzi"] = "rbxassetid://132973040482576",
["Desert Eagle"] = "rbxassetid://17821234372",
["Dev-in-the-Box"] = "rbxassetid://125056115146240",
["Disco Ball"] = "rbxassetid://17672061796",
["Distortion"] = "rbxassetid://115712150398379",
["Don't Press"] = "rbxassetid://17821233203",
["Door"] = "rbxassetid://79242603995428",
["Dream Bow"] = "rbxassetid://101089313144218",
["Ducky Uzi"] = "rbxassetid://133780419950894",
["Dynamite"] = "rbxassetid://119066463640901",
["Dynamite Gun"] = "rbxassetid://18766865384",
["Electro Rifle"] = "rbxassetid://132227459821018",
["Electro Uzi"] = "rbxassetid://96806694653207",
["Electropunk Distortion"] = "rbxassetid://109544539643046",
["Electropunk Warper"] = "rbxassetid://75386728379756",
["Electropunk Warpstone"] = "rbxassetid://75299042976369",
["Elf's Gunblade"] = "rbxassetid://114103306647123",
["Elixir"] = "rbxassetid://123677194704684",
["Emoji Cloud"] = "rbxassetid://17821234077",
["Energy Pistols"] = "rbxassetid://79471670126710",
["Energy Rifle"] = "rbxassetid://110259279810005",
["Energy Shield"] = "rbxassetid://90215439337413",
["Event Horizon"] = "rbxassetid://80749667426815",
["Evil Trident"] = "rbxassetid://101234805269080",
["Exogourd"] = "rbxassetid://137140750597688",
["Exogun"] = "rbxassetid://17344796376",
["Experiment D15"] = "rbxassetid://103446773933340",
["Experiment W4"] = "rbxassetid://126884960764998",
["Extinguisher"] = "rbxassetid://95815875434568",
["Eyeball"] = "rbxassetid://135911399763146",
["Eyething Sniper"] = "rbxassetid://103915302076013",
["Bullpup Burst"] = "rbxassetid://74974560606812",
["Festive Buzzsaw"] = "rbxassetid://80811854818775",
["Festive Fists"] = "rbxassetid://102757458529795",
["Fighter Jet"] = "rbxassetid://70780739230558",
["Firework Gun"] = "rbxassetid://17691132917",
["Firework Launcher"] = "rbxassetid://75233372670156",
["Fist"] = "rbxassetid://109585706680035",
["Fists"] = "rbxassetid://17160801745",
["Fists of Hurt"] = "rbxassetid://140103672289959",
["Fizz Bomb"] = "rbxassetid://123256093694497",
["Flamethrower"] = "rbxassetid://89455038280473",
["Flamingo Floatie"] = "rbxassetid://127511599700842",
["Flare Gun"] = "rbxassetid://17160801627",
["Flashbang"] = "rbxassetid://17160801529",
["Freeze Ray"] = "rbxassetid://18429552328",
["Frost Warper"] = "rbxassetid://70539216094396",
["Frostbite Bow"] = "rbxassetid://121895626623160",
["Frostbite Crossbow"] = "rbxassetid://101536997945363",
["Frozen Grenade"] = "rbxassetid://96120996159611",
["Garden Shovel"] = "rbxassetid://18766864873",
["Gearnade Launcher"] = "rbxassetid://133756750612042",
["Giant Pencil"] = "rbxassetid://107812045486260",
["Giant Popsicle"] = "rbxassetid://91916939347642",
["Gingerbread Augmented Rifle"] = "rbxassetid://85584922619813",
["Gingerbread Handgun"] = "rbxassetid://95881238590412",
["Gingerbread Sniper"] = "rbxassetid://99943841952995",
["Glass Cannon"] = "rbxassetid://138882843694218",
["Glast Shard"] = "rbxassetid://102980815872652",
["Glitter Warper"] = "rbxassetid://94607497565715",
["Glitterthrower"] = "rbxassetid://88920581735649",
["Glorious Assault Rifle"] = "rbxassetid://130669996688265",
["Glorious Battle Axe"] = "rbxassetid://87227212476138",
["Glorious Bow"] = "rbxassetid://84201415206621",
["Glorious Burst Rifle"] = "rbxassetid://78517330608597",
["Glorious Chainsaw"] = "rbxassetid://122622447397834",
["Glorious Crossbow"] = "rbxassetid://70875146419725",
["Glorious Daggers"] = "rbxassetid://76023189104485",
["Glorious Distortion"] = "rbxassetid://134722661973710",
["Glorious Energy Pistols"] = "rbxassetid://114418789647547",
["Glorious Energy Rifle"] = "rbxassetid://72632815443247",
["Glorious Exogun"] = "rbxassetid://129125201034206",
["Glorious Fists"] = "rbxassetid://112839297231399",
["Glorious Flamethrower"] = "rbxassetid://71676635953177",
["Glorious Flare Gun"] = "rbxassetid://115324763672074",
["Glorious Flashbang"] = "rbxassetid://96760506528185",
["Glorious Freeze Ray"] = "rbxassetid://120211873831101",
["Glorious Grappler"] = "rbxassetid://113576961532090",
["Glorious Grenade"] = "rbxassetid://103034870490455",
["Glorious Grenade Launcher"] = "rbxassetid://134130354519919",
["Glorious Gunblade"] = "rbxassetid://88003799126136",
["Glorious Handgun"] = "rbxassetid://85129427786041",
["Glorious Jump Pad"] = "rbxassetid://71803398862947",
["Glorious Katana"] = "rbxassetid://75588958786035",
["Glorious Knife"] = "rbxassetid://77448895595314",
["Glorious Maul"] = "rbxassetid://125917253783002",
["Glorious Medkit"] = "rbxassetid://73358160718523",
["Glorious Minigun"] = "rbxassetid://84246894288637",
["Glorious Molotov"] = "rbxassetid://108930340066987",
["Glorious Paintball Gun"] = "rbxassetid://86297318955856",
["Glorious Permafrost"] = "rbxassetid://119977291442329",
["Glorious RPG"] = "rbxassetid://130506879885802",
["Glorious Revolver"] = "rbxassetid://118135542031794",
["Glorious Riot Shield"] = "rbxassetid://132866851386509",
["Glorious Satchel"] = "rbxassetid://100521994805910",
["Glorious Scythe"] = "rbxassetid://115811939422419",
["Glorious Shorty"] = "rbxassetid://105834197552222",
["Glorious Shotgun"] = "rbxassetid://71704618059601",
["Glorious Slingshot"] = "rbxassetid://101195664167288",
["Glorious Smoke Grenade"] = "rbxassetid://139714146508398",
["Glorious Sniper"] = "rbxassetid://118012090175286",
["Glorious Spear"] = "rbxassetid://98259628954838",
["Glorious Spray"] = "rbxassetid://138246745001490",
["Glorious Subspace Tripmine"] = "rbxassetid://112555928142930",
["Glorious Trowel"] = "rbxassetid://100888500368219",
["Glorious Uzi"] = "rbxassetid://120045334159124",
["Glorious War Horn"] = "rbxassetid://96293355496772",
["Glorious Warper"] = "rbxassetid://95823647035211",
["Glorious Warpstone"] = "rbxassetid://137583560042806",
["Goalpost"] = "rbxassetid://17672063165",
["Grappler"] = "rbxassetid://103255844976245",
["Grenade"] = "rbxassetid://17160801411",
["Grenade Launcher"] = "rbxassetid://17250453814",
["Gum Ray"] = "rbxassetid://121504417727123",
["Gumball Handgun"] = "rbxassetid://106890990556815",
["Gunblade"] = "rbxassetid://131231034374465",
["Gunsaw"] = "rbxassetid://102700915422689",
["Hacker Pistols"] = "rbxassetid://140621407555872",
["Hacker Rifle"] = "rbxassetid://122816271917525",
["Hand Gun"] = "rbxassetid://18837670624",
["Handgun"] = "rbxassetid://17160801282",
["Handsaws"] = "rbxassetid://18766864583",
["Harp"] = "rbxassetid://80850043664453",
["Harpoon Crossbow"] = "rbxassetid://107460405492001",
["Hazard Sign"] = "rbxassetid://73264353773454",
["Hot Coals"] = "rbxassetid://110423024723304",
["Hotel Bell"] = "rbxassetid://117742703173821",
["Hourglass"] = "rbxassetid://108311418974073",
["Hydro Pistols"] = "rbxassetid://115281889984097",
["Hydro Rifle"] = "rbxassetid://73690448730060",
["Hyper Gunblade"] = "rbxassetid://134415898983004",
["Hyper Shotgun"] = "rbxassetid://18768968419",
["Hyper Sniper"] = "rbxassetid://18766864081",
["Hyperlaser Guns"] = "rbxassetid://106947526362970",
["Ice Cream"] = "rbxassetid://131246559128209",
["Ice Maul"] = "rbxassetid://100001888078290",
["Ice Permafrost"] = "rbxassetid://83722160119335",
["Jack O'Thrower"] = "rbxassetid://140280020818514",
["Jingle Grenade"] = "rbxassetid://97646859596860",
["Jolly Man"] = "rbxassetid://97375473537804",
["Jump Pad"] = "rbxassetid://79459600453621",
["Karambit"] = "rbxassetid://18766863586",
["Katana"] = "rbxassetid://17160801158",
["Ketchup Gun"] = "rbxassetid://76083615050939",
["Key Bow"] = "rbxassetid://122525140091212",
["Key Spray"] = "rbxassetid://94061940442700",
["Keyblade"] = "rbxassetid://117153249348040",
["Keylisong"] = "rbxassetid://100084654831857",
["Keynade"] = "rbxassetid://102785971311114",
["Keynais"] = "rbxassetid://84562761142610",
["Keyper"] = "rbxassetid://85472935605264",
["Keyrambit"] = "rbxassetid://108512337101248",
["Keyshot"] = "rbxassetid://74006265601388",
["Keyst Rifle"] = "rbxassetid://78377522426003",
["Keytana"] = "rbxassetid://118899310989170",
["Keythe"] = "rbxassetid://114560926055433",
["Keythrower"] = "rbxassetid://130308634220965",
["Keyttle Axe"] = "rbxassetid://122117068984402",
["Keyvolver"] = "rbxassetid://87974031410344",
["Keyzi"] = "rbxassetid://100392703246534",
["Knife"] = "rbxassetid://17160800983",
["Kraken Sniper"] = "rbxassetid://95011666797584",
["Lamethrower"] = "rbxassetid://18766862822",
["Laptop"] = "rbxassetid://18770164868",
["Lasergun 3000"] = "rbxassetid://103437974285778",
["Lasso"] = "rbxassetid://77061966583531",
["Lava Lamp"] = "rbxassetid://79616583726432",
["Lemonade Gun"] = "rbxassetid://119390099120478",
["Lifeguard Grappler"] = "rbxassetid://91214316625102",
["Lifeguard Satchel"] = "rbxassetid://105277357472003",
["Lifeguard Whistle"] = "rbxassetid://93791958663348",
["Lightbulb"] = "rbxassetid://125489177573287",
["Lightning Bolt"] = "rbxassetid://18768968241",
["Linked Sword"] = "rbxassetid://83575725004177",
["Lovely Shorty"] = "rbxassetid://18766862000",
["Lovely Spray"] = "rbxassetid://131203015026683",
["Lucky Horseshoe"] = "rbxassetid://131242126669282",
["Machete"] = "rbxassetid://84364955819899",
["Magma Distortion"] = "rbxassetid://81103807698156",
["Mammoth Horn"] = "rbxassetid://93076834584542",
["Masterpiece"] = "rbxassetid://79914271483818",
["Maul"] = "rbxassetid://81478141693597",
["Medkit"] = "rbxassetid://17160800734",
["Medkitty"] = "rbxassetid://125732280509514",
["Mega Drill"] = "rbxassetid://76663867023998",
["Megaphone"] = "rbxassetid://107074211847347",
["Midnight Festive Exogun"] = "rbxassetid://127612442529810",
["Milk & Cookies"] = "rbxassetid://99156135330432",
["Mimic Axe"] = "rbxassetid://111717370450373",
["Minigun"] = "rbxassetid://17250458611",
["Molotov"] = "rbxassetid://109264750627289",
["Money Gun"] = "rbxassetid://100705725115757",
["Nail Gun"] = "rbxassetid://110577809934251",
["New Year Energy Pistols"] = "rbxassetid://126589959779039",
["New Year Energy Rifle"] = "rbxassetid://111446782522703",
["New Year Katana"] = "rbxassetid://102866488046710",
["Nordic Axe"] = "rbxassetid://80052264197135",
["Not So Shorty"] = "rbxassetid://17672062572",
["Notebook Satchel"] = "rbxassetid://124817464748150",
["Nuke Launcher"] = "rbxassetid://17672061995",
["Paintball Gun"] = "rbxassetid://17160853798",
["Paintballoon Gun"] = "rbxassetid://100129918948246",
["Paintbrush"] = "rbxassetid://84687920829755",
["Palm Bow"] = "rbxassetid://82899577710787",
["Palm Scythe"] = "rbxassetid://97379805071194",
["Palmshot"] = "rbxassetid://109640024736812",
["Paper Planes"] = "rbxassetid://84003122595879",
["Pearl Exogun"] = "rbxassetid://77698515863000",
["Pearl Rifle"] = "rbxassetid://135277426561503",
["Pencil"] = "rbxassetid://131450909376802",
["Pencil Launcher"] = "rbxassetid://106934516693548",
["Peppergun"] = "rbxassetid://124178691056979",
["Peppermint Sheriff"] = "rbxassetid://95859403750768",
["Permafrost"] = "rbxassetid://74353733133888",
["Permasand"] = "rbxassetid://108398272946629",
["Phoenix Rifle"] = "rbxassetid://140228738718621",
["Pine Burst"] = "rbxassetid://132753732294083",
["Pine Spray"] = "rbxassetid://128285758736343",
["Pine Uzi"] = "rbxassetid://82545206964916",
["Pirate Hook"] = "rbxassetid://116717593932616",
["Pixel Burst"] = "rbxassetid://102648809593259",
["Pixel Crossbow"] = "rbxassetid://115931961841903",
["Pixel Flamethrower"] = "rbxassetid://17771752104",
["Pixel Flashbang"] = "rbxassetid://132815625474597",
["Pixel Handgun"] = "rbxassetid://82199841278177",
["Pixel Katana"] = "rbxassetid://127922483074145",
["Pixel Minigun"] = "rbxassetid://18766861798",
["Pixel Sniper"] = "rbxassetid://17676081196",
["Pizza Box"] = "rbxassetid://99166555665247",
["Plasma Distortion"] = "rbxassetid://126813935337091",
["Plastic Flamingo"] = "rbxassetid://112023194890462",
["Plastic Shovel"] = "rbxassetid://17672062201",
["Pocket Volcano"] = "rbxassetid://133260045254190",
["Pot o' Keys"] = "rbxassetid://125355191847719",
["Potion Satchel"] = "rbxassetid://76787046046890",
["Pumpkin Carver"] = "rbxassetid://78827307308671",
["Pumpkin Claws"] = "rbxassetid://90996407819750",
["Pumpkin Handgun"] = "rbxassetid://88495685924653",
["Pumpkin Launcher"] = "rbxassetid://94648176067808",
["Pumpkin Minigun"] = "rbxassetid://77388785880854",
["RNG Dice"] = "rbxassetid://98372867049331",
["RPG"] = "rbxassetid://17160802243",
["RPKEY"] = "rbxassetid://108438721125410",
["Rainbowthrower"] = "rbxassetid://102070206928252",
["Raven Bow"] = "rbxassetid://18766861627",
["Ray Gun"] = "rbxassetid://18766861454",
["Reindeer Slingshot"] = "rbxassetid://121612921203624",
["Repulsor"] = "rbxassetid://109263387714628",
["Revolver"] = "rbxassetid://17160800299",
["Riot Shield"] = "rbxassetid://121172272442833",
["Riptide Katana"] = "rbxassetid://136245206320139",
["Rocket Launcher"] = "rbxassetid://116931956715309",
["Saber"] = "rbxassetid://17672062341",
["Sakura Scythe"] = "rbxassetid://133811689655966",
["Sand Bullpup Burst"] = "rbxassetid://130731663986683",
["Sandgun"] = "rbxassetid://111746039012812",
["Sandwich"] = "rbxassetid://17838232333",
["Satchel"] = "rbxassetid://82237471151891",
["Scepter"] = "rbxassetid://99183402177823",
["Scooper"] = "rbxassetid://100816728062854",
["Scythe"] = "rbxassetid://17160800186",
["Scythe of Death"] = "rbxassetid://17825996537",
["Shady Chicken Sandwich"] = "rbxassetid://86361684164972",
["Shark Minigun"] = "rbxassetid://89295703576175",
["Shark Shotgun"] = "rbxassetid://116415689080224",
["Shark Tooth"] = "rbxassetid://124265657652842",
["Sharkbite"] = "rbxassetid://85479471132931",
["Sharksaw"] = "rbxassetid://136881251000627",
["Sheriff"] = "rbxassetid://18770192507",
["Shining Star"] = "rbxassetid://108392227354212",
["Ship In A Bottle"] = "rbxassetid://125699268308415",
["Shorty"] = "rbxassetid://17160800091",
["Shotgun"] = "rbxassetid://17160800007",
["Shotkey"] = "rbxassetid://93004214983981",
["Shurikens"] = "rbxassetid://135574097643275",
["Singularity"] = "rbxassetid://17676876756",
["Skull Launcher"] = "rbxassetid://103257281022910",
["Skullbang"] = "rbxassetid://73796957224972",
["Sled"] = "rbxassetid://73881731607231",
["Sleigh Maul"] = "rbxassetid://114892026951995",
["Sleighstortion"] = "rbxassetid://111242141481650",
["Slime Gun"] = "rbxassetid://17672062472",
["Slingshot"] = "rbxassetid://17160799888",
["Smoke Grenade"] = "rbxassetid://17160799767",
["Sniper"] = "rbxassetid://17160799574",
["Snow Shovel"] = "rbxassetid://78271338778848",
["Snowball Gun"] = "rbxassetid://113685354916533",
["Snowball Launcher"] = "rbxassetid://112349955391111",
["Snowblower"] = "rbxassetid://128743586418880",
["Snowglobe"] = "rbxassetid://119390465944051",
["Snowman Permafrost"] = "rbxassetid://100890626643184",
["Sol"] = "rbxassetid://124026864365877",
["Sol Pistols"] = "rbxassetid://115012735954576",
["Sol Rifle"] = "rbxassetid://96272849525291",
["Soul Grenade"] = "rbxassetid://85903097459179",
["Soul Pistols"] = "rbxassetid://72213738067158",
["Soul Rifle"] = "rbxassetid://129351366788323",
["Spaceship Launcher"] = "rbxassetid://18766860860",
["Spear"] = "rbxassetid://122801133017271",
["Spectral Burst"] = "rbxassetid://135012309412679",
["Spider Ray"] = "rbxassetid://136838810668332",
["Spider Web"] = "rbxassetid://84204578032332",
["Spray"] = "rbxassetid://92882887485248",
["Spray Bottle"] = "rbxassetid://137955019285700",
["Spring"] = "rbxassetid://18766860615",
["Spy Gloves"] = "rbxassetid://117198095640784",
["Squid Launcher"] = "rbxassetid://130764310743404",
["Starfish"] = "rbxassetid://114567820096083",
["Stealth Handgun"] = "rbxassetid://124919185835138",
["Stellar Katana"] = "rbxassetid://72617738655198",
["Stick"] = "rbxassetid://17672063048",
["Street Sign"] = "rbxassetid://121743888148209",
["Studio Light"] = "rbxassetid://70443632958263",
["Subspace Tripmine"] = "rbxassetid://17160799418",
["Sundae Launcher"] = "rbxassetid://70578055340962",
["Suspicious Gift"] = "rbxassetid://76209303162814",
["Swashbuckler"] = "rbxassetid://17821233828",
["Swordfish"] = "rbxassetid://105748422389590",
["Teleport Disc"] = "rbxassetid://104608154111107",
["Temporal Ray"] = "rbxassetid://18429552503",
["The Shred"] = "rbxassetid://71234381808727",
["Tiki Axe"] = "rbxassetid://87247443182820",
["Toaster"] = "rbxassetid://103344379002564",
["Tombstone Shield"] = "rbxassetid://125895528641243",
["Drum Gun"] = "rbxassetid://111251887761435",
["Too Shorty"] = "rbxassetid://18129531276",
["Torch"] = "rbxassetid://115586189235552",
["Towerstone Handgun"] = "rbxassetid://88654252790032",
["Trampoline"] = "rbxassetid://103567857194140",
["Trick or Treat"] = "rbxassetid://101693036028491",
["Trowel"] = "rbxassetid://17160799172",
["Trumpet"] = "rbxassetid://88975601634708",
["Unstable Warpstone"] = "rbxassetid://110083777654388",
["Uranium Launcher"] = "rbxassetid://18766860114",
["Uzi"] = "rbxassetid://17160798908",
["Vexed Candle"] = "rbxassetid://78128648928195",
["Vexed Flare Gun"] = "rbxassetid://116287930550049",
["Violin Crossbow"] = "rbxassetid://74401302514014",
["Void Pistols"] = "rbxassetid://111278471262300",
["Void Rifle"] = "rbxassetid://95985016411441",
["War Horn"] = "rbxassetid://104600246515190",
["Warp Handgun"] = "rbxassetid://102974911528828",
["Warp Juice"] = "rbxassetid://74381576761026",
["Warpbone"] = "rbxassetid://96452209607150",
["Warper"] = "rbxassetid://88033795039891",
["Warpeye"] = "rbxassetid://127023603234857",
["Warpstar"] = "rbxassetid://102652397897598",
["Warpstone"] = "rbxassetid://94035693279005",
["Water Balloon"] = "rbxassetid://18766859819",
["Water Uzi"] = "rbxassetid://17821233590",
["Whoopee Cushion"] = "rbxassetid://17672062933",
["Wondergun"] = "rbxassetid://17672060360",
["Wrapped Flare Gun"] = "rbxassetid://135638020129378",
["Wrapped Freeze Ray"] = "rbxassetid://76183738050112",
["Wrapped Minigun"] = "rbxassetid://127077702465909",
["Wrapped Shorty"] = "rbxassetid://136522183669611",
["Wrapped Shotgun"] = "rbxassetid://74894345245237",
["Arcade Claw"] = "rbxassetid://81529455948004",
["Clown Hammer"] = "rbxassetid://95487416883384",
["Enerkey Pistols"] = "rbxassetid://116755982646605",
["Enerkey Rifle"] = "rbxassetid://104929541135510",
["Excalibur"] = "rbxassetid://81905348145140",
["Fishing Rod"] = "rbxassetid://86648406311812",
["Fork"] = "rbxassetid://105821360943308",
["Genie Lamp"] = "rbxassetid://118514051859760",
["Glorious Wildcat"] = "rbxassetid://115657943825380",
["Light Fifty"] = "rbxassetid://138029440298487",
["Permafrost.rbxm"] = "rbxassetid://77732280270853",
["Plasma Wildcat"] = "rbxassetid://88584176541333",
["Plunger"] = "rbxassetid://82393330699241",
["Starforge Maul"] = "rbxassetid://113691709735527",
["Starforge Permafrost"] = "rbxassetid://105290041968367",
["Temporal Permafrost"] = "rbxassetid://124975247676715",
["Thunderpike"] = "rbxassetid://137630900832105",
["Trophy Knife"] = "rbxassetid://78822531823097",
["Wildcat"] = "rbxassetid://77401164737509",
["Towerstone Wildcat"] = "rbxassetid://129631144327641",
["Towerstone Fists"] = "rbxassetid://72219935395375",
["Gravelight"] = "rbxassetid://132190257399523",
["Xenofrost"] = "rbxassetid://97111256967007",
["Mimic Wildcat"] = "rbxassetid://122326241760674",
["Karambat"] = "rbxassetid://77250751309827",
["Batnade"] = "rbxassetid://80166736095109",
["Slingshotula"] = "rbxassetid://80781358359670",
["Batblade"] = "rbxassetid://77137375179306",
["Cursed Daggers"] = "rbxassetid://118411124813458",
["Jeremiah"] = "rbxassetid://109379867345162",
["Web Shooters"] = "rbxassetid://96604638344437",
["Spider Crossbow"] = "rbxassetid://127435004964157",
["Shadow Wildcat"] = "rbxassetid://72652070473236",
}
local d = {}
do
for iv, _ in pairs(ao) do
local bn = af[iv]
if bn then
d[bn] = iv
end
end
end
task.defer(function()
local cq
while not cq do
local fr = k:FindFirstChild("PlayerGui")
local es = fr and fr:FindFirstChild("MainGui")
local er = es and es:FindFirstChild("MainFrame")
local fi = er and er:FindFirstChild("Pages")
local fm = fi and fi:FindFirstChild("PickWeapons")
cq = fm and fm:FindFirstChild("ChosenWeapons")
if not cq then task.wait(0.5) end
end
local function iq(ej, bz)
local bu = bz:FindFirstChild("Button")
local fl = bu and bu:FindFirstChild("Picture")
if not fl then
return
end
local function fy()
local ed = tostring(fl.Image)
local fz = tostring(d[fl.Image]) or "N/A"
end
fl:GetPropertyChangedSignal("Image"):Connect(function()
if fl.Image ~= "" then
fy()
end
end)
if fl.Image ~= "" then
fy()
end
end
local ca = cq:GetChildren()
for i, bz in ipairs(ca) do
iq(string.format("[%d]", i), bz)
end
cq.ChildAdded:Connect(function(bz)
local cn = #cq:GetChildren()
iq(string.format("[NEW:%d]", cn), bz)
end)
end)
local function dq()
local fr = k:FindFirstChild("PlayerGui")
if not fr then return end
local es = fr:FindFirstChild("MainGui")
if not es then return end
local er = es:FindFirstChild("MainFrame")
if not er then return end
local fi = er:FindFirstChild("Pages")
if not fi then return end
local ie = fi:FindFirstChild("ViewProfile")
if not ie then return end
local ay = ie:FindFirstChild("Active")
if not ay then return end
local fo = ay:FindFirstChild("Player")
if not fo then return end
local ex = fo:FindFirstChild("MostPlayedWeapons")
if not ex then return end
return ex
end
local function dk()
local fr = k:FindFirstChild("PlayerGui")
if not fr then return end
local es = fr:FindFirstChild("MainGui")
if not es then return end
local er = es:FindFirstChild("MainFrame")
if not er then return end
local fi = er:FindFirstChild("Pages")
if not fi then return end
local fm = fi:FindFirstChild("PickWeapons")
if not fm then return end
return fm:FindFirstChild("ChosenWeapons")
end
local function dm()
local fr = k:FindFirstChild("PlayerGui")
local es = fr and fr:FindFirstChild("MainGui")
local er = es and es:FindFirstChild("MainFrame")
local dd = er and er:FindFirstChild("Equipment")
local cp = dd and dd:FindFirstChild("Customize")
local bt = cp and cp:FindFirstChild("Bottom")
local cm = bt and bt:FindFirstChild("Container")
local en = cm and cm:FindFirstChild("List")
local cl = en and en:FindFirstChild("Container")
return cl
end
local function hw(it, ba)
local ck = dm()
if not ck then return end
for _, hf in ipairs(ck:GetChildren()) do
local bw = hf:FindFirstChild("Button")
if not bw then continue end
local hq = bw:FindFirstChild("Title")
if not hq then continue end
local hg = hq.Text
local ep = bw:FindFirstChild("Locked")
local eb = bw:FindFirstChild("Icon")
local de = bw:FindFirstChild("Equipped")
if hg == "None" then
if de then
de.Visible = (ba == nil)
end
else
if hg ~= ba then continue end
if ep then ep.Visible = false end
if eb then
eb.ImageColor3 = Color3.fromRGB(255, 255, 255)
eb.ImageTransparency = 0
end
if de then de.Visible = true end
end
end
end
local function dn()
local fr = k:FindFirstChild("PlayerGui")
local es = fr and fr:FindFirstChild("MainGui")
local er = es and es:FindFirstChild("MainFrame")
local dd = er and er:FindFirstChild("Equipment")
local em = dd and dd:FindFirstChild("Left")
local en = em and em:FindFirstChild("List")
local ck = en and en:FindFirstChild("Container")
return ck
end
local function bg(ce, it, ec)
for _, bz in ipairs(ce:GetDescendants()) do
if bz.Name == "EquipmentButtonSlot" then
local bw = bz:FindFirstChild("Button")
if not bw then continue end
local hp = bw:FindFirstChild("Title")
if hp and hp.Text == it then
local eb = bw:FindFirstChild("Icon")
if eb then
eb.Image = ec
end
end
end
end
end
local function hx(it, gx)
local ck = dn()
if not ck then return end
local ec = af[gx] or af[it]
if not ec then return end
for _, ce in ipairs(ck:GetChildren()) do
if ce.Name == "EquipmentClassSlot" then
bg(ce, it, ec)
end
end
end
local ir = {}
local hh = {}
local function bf(hf)
local bw = hf:FindFirstChild("Button")
if not bw then return end
local fn = bw:FindFirstChild("Picture")
if not fn then return end
local function bh(iv)
hh[hf] = iv
local gx = ai.ActiveSkins[iv]
local cu = (gx and af[gx]) or af[iv]
if cu and fn.Image ~= cu then
fn.Image = cu
end
end
local function cv()
local iv = d[fn.Image] or hh[hf]
if not iv then return end
bh(iv)
if not ir[hf] then
ir[hf] = true
fn:GetPropertyChangedSignal("Image"):Connect(function()
if fn.Image == "" then return end
local bs = d[fn.Image]
if bs then
bh(bs)
end
end)
end
end
if fn.Image ~= "" then
cv()
else
local cj
cj = fn:GetPropertyChangedSignal("Image"):Connect(function()
if fn.Image ~= "" then
cj:Disconnect()
cv()
end
end)
end
end
local function du(ck)
for _, hf in ipairs(ck:GetChildren()) do
bf(hf)
end
ck.ChildAdded:Connect(function(hf)
task.wait()
bf(hf)
end)
end
local function dp()
local fr = k:FindFirstChild("PlayerGui")
if not fr then return end
local es = fr:FindFirstChild("MainGui")
if not es then return end
local er = es:FindFirstChild("MainFrame")
if not er then return end
local dg = er:FindFirstChild("FighterInterfaces")
if not dg then return end
local fq = dg:FindFirstChild(m)
if not fq then
for _, c in ipairs(dg:GetChildren()) do fq = c break end
end
if not fq then return end
-- the hotbar parent changes with the HUD-position setting; find it by shape
for _, dsc in ipairs(fq:GetDescendants()) do
if dsc.Name == "Hotbar" then return dsc:FindFirstChild("Container") or dsc end
end
local br = fq:FindFirstChild("BottomRight")
local ct = br and br:FindFirstChild("Container")
local ea = ct and ct:FindFirstChild("Hotbar")
if ea then return ea:FindFirstChild("Container") or ea end
end
local function hy(it, gx)
local ec = af[gx] or af[it]
if not ec then return end
local ck = dp()
if not ck then return end
local iw = ck:FindFirstChild(it)
if not iw then return end
local eb = iw:FindFirstChild("Icon")
if not eb then return end
eb.Image = ec
if SC_refreshAllIcons then task.defer(SC_refreshAllIcons) end
end
local function dr()
local fr = k:FindFirstChild("PlayerGui")
if not fr then return end
local es = fr:FindFirstChild("MainGui")
if not es then return end
local er = es:FindFirstChild("MainFrame")
if not er then return end
local fi = er:FindFirstChild("Pages")
if not fi then return end
local fm = fi:FindFirstChild("PickWeapons")
if not fm then return end
local en = fm:FindFirstChild("List")
if not en then return end
return en:FindFirstChild("Container")
end
local function hz(it, gx)
local ec = af[gx] or af[it]
if not ec then return end
local function ht(hf)
local bw = hf:FindFirstChild("Button")
if not bw then return false end
local hp = bw:FindFirstChild("Title")
if not hp or hp.Text ~= it then return false end
local eb = bw:FindFirstChild("Icon")
if not eb then return false end
local fn = eb:FindFirstChild("Picture")
if fn then
fn.Image = ec
end
return true
end
task.spawn(function()
local ck
while not ck do
ck = dr()
if not ck then task.wait(0.5) end
end
local eu = false
for _, hf in ipairs(ck:GetChildren()) do
if ht(hf) then
eu = true
end
end
if not eu then
local cj
cj = ck.ChildAdded:Connect(function(hf)
task.wait()
if ht(hf) then
cj:Disconnect()
end
end)
end
end)
end
local is = {}
local function ip(iv, eb)
local ei = iv .. "_" .. tostring(eb)
if is[ei] then return end
is[ei] = true
if eb.GetPropertyChangedSignal then
eb:GetPropertyChangedSignal("Image"):Connect(function()
local gx = ai.ActiveSkins[iv]
if not gx then return end
local ct = af[gx] or af[iv]
if ct and eb.Image ~= ct then
eb.Image = ct
end
end)
end
end
local function dw(ck)
for _, hf in ipairs(ck:GetChildren()) do
local eb = hf:FindFirstChild("Icon")
if eb then
ip(hf.Name, eb)
end
end
ck.ChildAdded:Connect(function(hf)
task.wait()
local eb = hf:FindFirstChild("Icon")
if eb then
ip(hf.Name, eb)
local gx = ai.ActiveSkins[hf.Name]
if gx then
hy(hf.Name, gx)
end
end
end)
end
local function dy(ck)
local function bm(hf)
local bw = hf:FindFirstChild("Button")
if not bw then return end
local hp = bw:FindFirstChild("Title")
if not hp then return end
local iv = hp.Text
local gx = ai.ActiveSkins[iv]
local ec = af[gx or iv] or af[iv]
if not ec then return end
local eb = bw:FindFirstChild("Icon")
if not eb then return end
local fn = eb:FindFirstChild("Picture")
if fn then
fn.Image = ec
else
eb.Image = ec
end
end
for _, hf in ipairs(ck:GetChildren()) do
bm(hf)
end
ck.ChildAdded:Connect(function(hf)
task.wait()
bm(hf)
end)
end
local function bi(hf)
local bw = hf:FindFirstChild("Button")
if not bw then return end
local hq = bw:FindFirstChild("Title")
if not hq then return end
local iv = hq.Text
if not iv or iv == "" then return end
local gx = ai.ActiveSkins[iv]
local ec = af[gx] or af[iv]
if not ec then return end
local eb = bw:FindFirstChild("Icon")
if not eb then return end
local fn = eb:FindFirstChild("Picture")
if not fn then return end
fn.Image = ec
end
local function dx(ck)
for _, hf in ipairs(ck:GetChildren()) do
bi(hf)
end
ck.ChildAdded:Connect(function(hf)
task.wait()
bi(hf)
end)
end
local SC_iconNodes = setmetatable({}, {__mode = "k"})
local SC_skinImgWeapon = {}
local function SC_iconChainState(node, mf)
-- returns true if watched subtree; Customize/Collection subtrees are excluded (own-cosmetic slots)
local cur = node
local watched = false
while cur and cur ~= mf.Parent do
local nm = cur.Name
if nm == "Customize" or nm == "Collection" then return false end
if nm == "FighterInterfaces" or nm == "Pages" or nm == "Equipment" then watched = true end
if cur == mf then break end
cur = cur.Parent
end
return watched
end
local function SC_iconWeaponFor(img)
local cur = img
for _ = 1, 6 do
if not cur then break end
if ao[cur.Name] then return cur.Name end
local tl = cur:FindFirstChild("Title")
if tl and tl:IsA("TextLabel") and ao[tl.Text] then return tl.Text end
cur = cur.Parent
end
if img.Image ~= "" then
local w = d[img.Image]
if w then return w end
return SC_skinImgWeapon[img.Image]
end
return nil
end
local function SC_applyIcon(img)
if not img.Parent then return end
local w = SC_iconWeaponFor(img)
if not w then return end
local gx = ai.ActiveSkins[w]
local want = (gx and af[gx]) or af[w]
if want and img.Image ~= want then img.Image = want end
end
local function SC_hookIcon(img)
if SC_iconNodes[img] then return end
if not (img:IsA("ImageLabel") or img:IsA("ImageButton")) then return end
if img.Name ~= "Icon" and img.Name ~= "Picture" and not d[img.Image] and not SC_skinImgWeapon[img.Image] then return end
SC_iconNodes[img] = true
SC_applyIcon(img)
img:GetPropertyChangedSignal("Image"):Connect(function() SC_applyIcon(img) end)
local anc = img.Parent
for _ = 1, 4 do
if not anc then break end
local tl = anc:FindFirstChild("Title")
if tl and tl:IsA("TextLabel") then
tl:GetPropertyChangedSignal("Text"):Connect(function() SC_applyIcon(img) end)
break
end
anc = anc.Parent
end
end
function SC_refreshAllIcons()
for img in pairs(SC_iconNodes) do pcall(SC_applyIcon, img) end
end
local function hl()
for weapon, skins in pairs(ao) do
for _, s in ipairs(skins) do
local im = af[s]
if im and not SC_skinImgWeapon[im] then SC_skinImgWeapon[im] = weapon end
end
end
task.spawn(function()
local pg = k:WaitForChild("PlayerGui", 30)
local mg = pg and pg:WaitForChild("MainGui", 30)
local mf = mg and mg:WaitForChild("MainFrame", 30)
if not mf then return end
for _, node in ipairs(mf:GetDescendants()) do
if (node:IsA("ImageLabel") or node:IsA("ImageButton")) and SC_iconChainState(node, mf) then SC_hookIcon(node) end
end
mf.DescendantAdded:Connect(function(node)
if (node:IsA("ImageLabel") or node:IsA("ImageButton")) and SC_iconChainState(node, mf) then SC_hookIcon(node) end
end)
-- HUD rebuilds can swap images without new instances: rescan when gameplay UI appears/resizes
mg:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(SC_refreshAllIcons) end)
SC_refreshAllIcons()
end)
end

local q = Lighting:FindFirstChild("SC_DefaultBackups")
or Instance.new("Folder", Lighting)
q.Name = "SC_DefaultBackups"
local function bp(ey, ew)
if not ew then return end
if q:FindFirstChild(ey) then return end
local bo = Instance.new("Folder")
bo.Name = ey
for _, item in ipairs(ew:GetChildren()) do
local cf = item:Clone()
if cf then
cf.Parent = bo
end
end
bo.Parent = q
end
local function bl(hn, hc)
hn:ClearAllChildren()
-- Clone the ENTIRE skin model in one operation, not child-by-child.
-- Cloning children individually severs any reference (Beam.Attachment0/1, Weld, etc.) that points to an
-- instance in a *different* sibling submodel: Roblox only rebinds references that live inside the same
-- :Clone() call. Crossbows/bows draw their string/wing "lines" with Beams whose endpoints span submodels
-- (e.g. StringCurve.TopBeam.Attachment0 lives in Wings2.Primary; LightningString.Attachment1 = Body.stringMIDDLE),
-- so per-child cloning left those beams with nil attachments and the string vanished. Cloning the whole
-- model preserves every internal cross-reference; reparenting the resulting children keeps them intact.
local whole = hc:Clone()
for _, item in ipairs(whole:GetChildren()) do
item.Parent = hn
end
whole:Destroy()
end
-- Some newer revolver skins (e.g. Keyvolver) ship their cylinder as 12 individual sub-models
-- (Bullets1..Bullets6 / ReloadBullets1..ReloadBullets6) instead of the two grouped models
-- (Bullets / ReloadBullets, each with children "1".."6") that the game's BaseRevolver ViewModel
-- class hard-requires. BaseRevolver._RegisterDefaultAmmoVisuals does ItemModel:WaitForChild("Bullets")
-- / :WaitForChild("ReloadBullets") then :WaitForChild(1..6); with the split layout those never resolve,
-- the ViewModel setup coroutine yields forever and the weapon "breaks".
--
-- IMPORTANT: those 12 split sub-models are NOT redundant duplicates of a grouped container -- the
-- Keyvolver's dedicated reload animations (revolver_keyvolver_reload / _reload_empty) animate each
-- bullet independently via poses named Bullets1Primary..Bullets6Primary / ReloadBullets1Primary..6.
-- The game's _Setup renames each sub-model's Primary to <SubModelName>Primary and gives it its own
-- Motor6D, so those 12 primaries ARE the joints the reload animation drives (bullets sliding into the
-- cylinder one by one). An earlier attempt collapsed the 12 sub-models into 2 grouped containers; that
-- satisfied _RegisterDefaultAmmoVisuals but destroyed the 12 per-bullet joints -> bullets floated and
-- the reload looked scuffed.
--
-- Correct fix: KEEP all 12 split sub-models exactly as authored (so animation is untouched), and merely
-- ADD a lightweight sibling container named "Bullets" / "ReloadBullets" whose sole purpose is to satisfy
-- _RegisterDefaultAmmoVisuals' WaitForChild lookups. Its "1".."6" children are tiny invisible proxy parts
-- (the game only reads them to toggle LocalTransparencyModifier for the ammo count); the real, animated
-- bullets stay inside their own sub-models. _Setup will process this container like the stock revolver's
-- Bullets model (its own ItemVisual["Bullets"] Motor6D, which no Keyvolver animation drives, so it just
-- sits still -- invisible, harmless), while the 12 split sub-models keep their own animated joints.
local function SC_fixRevolverAmmoGroup(model, groupName)
if model:FindFirstChild(groupName) then return end -- already grouped (stock or already fixed)
local subs = {}
local n = 0
for i = 1, 6 do
local s = model:FindFirstChild(groupName .. i)
if s then subs[i] = s; n = n + 1 end
end
if n == 0 then return end -- neither layout present: nothing to do
local first = subs[1] or subs[next(subs)]
local firstPrim = first:FindFirstChild("Primary")
local base = (firstPrim and firstPrim.CFrame) or model:GetPivot()
local container = Instance.new("Model")
container.Name = groupName
local prim = Instance.new("Part")
prim.Name = "Primary"
prim.Size = Vector3.new(0.1, 0.1, 0.1)
prim.Transparency = 1
prim.CanCollide = false; prim.CanQuery = false; prim.CanTouch = false
prim.CastShadow = false; prim.Massless = true; prim.Anchored = true
prim.CFrame = base
prim.Parent = container
-- one invisible proxy per ammo slot; keep it near its real sub-model's primary so it never renders oddly
for i = 1, 6 do
local proxy = Instance.new("Part")
proxy.Name = tostring(i)
proxy.Size = Vector3.new(0.05, 0.05, 0.05)
proxy.Transparency = 1
proxy.CanCollide = false; proxy.CanQuery = false; proxy.CanTouch = false
proxy.CastShadow = false; proxy.Massless = true; proxy.Anchored = true
local s = subs[i]
local sp = s and s:FindFirstChild("Primary")
proxy.CFrame = (sp and sp.CFrame) or base
proxy.Parent = container
end
container.PrimaryPart = prim
container.Parent = model
end
local function SC_fixRevolverAmmo(model)
if not model then return end
SC_fixRevolverAmmoGroup(model, "Bullets")
SC_fixRevolverAmmoGroup(model, "ReloadBullets")
end
-- ---- General "skin breaks the weapon / must rejoin" fix ----------------------------------------------
-- Root cause (same class as the Keyvolver Bullets bug): several base ViewModel classes call
-- ItemModel:WaitForChild("<submodel>") (sometimes then :WaitForChild(1..n)) during :new()/_Setup. When a
-- skin's mesh doesn't contain that submodel, the WaitForChild yields FOREVER inside the setup coroutine and
-- the weapon never finishes building -> either no gun is handed to you, or the client wedges and you must
-- rejoin. The game's stock meshes always have these parts; some skin meshes don't. We inject lightweight,
-- invisible proxy submodels so every base class's lookups resolve. Proxies only drive ammo-count
-- transparency / bullet joints the skin doesn't animate, so they're visually inert.
-- requiredGroups: containerName -> childCount (0 = container only, children are its own BaseParts e.g. Shell)
local SC_submodelReq = {
["Revolver"]   = { Bullets = 6, ReloadBullets = 6 },
["Grenade Launcher"] = { Bullets = 6, ReloadBullets = 6 },
["Flare Gun"]  = { Shell = 0 },
["Slingshot"]  = { Ball = -1 },   -- -1: needs a child specifically named "Sphere"
}
-- Per-weapon-name subclasses (e.g. BaseCrossbow.Crossbow) call _RegisterAmmoVisual/_RegisterBlade/etc on
-- SPECIFIC named parts nested inside a submodel: ItemModel:WaitForChild("<sub>"):WaitForChild("<part>").
-- If a skin's mesh doesn't use those exact names, WaitForChild yields FOREVER inside the setup coroutine and
-- the weapon is never handed to you (Arch Crossbow = no gun; stack traced to BaseCrossbow.Crossbow._Init).
-- These parts are only used to toggle transparency/particles by ammo state, so an invisible proxy with the
-- right name fully satisfies the lookup and is visually inert. Map: weapon -> { submodel = { part, ... } }.
-- We ensure the submodel Model exists too (some skins lack it entirely, e.g. Handsaws has no Body).
local SC_partReq = {
["Crossbow"] = { Arrow = {"Stick","Tip"} },
["Bow"]      = { Arrow = {"Feather","Stick","Tip"} },
["RPG"]      = { Rocket = {"Head","Neck"} },
["Chainsaw"] = { Body = {"Blade","Spikes1","Spikes2"} },
["Daggers"]  = { LeftBody = {"MeshPart1","MeshPart2"}, RightBody = {"MeshPart1","MeshPart2"} },
["Satchel"]  = { Body = {"Beep"} },
}
local function SC_makeProxyPart(name, cframe)
local p = Instance.new("Part")
p.Name = name
p.Size = Vector3.new(0.05, 0.05, 0.05)
p.Transparency = 1
p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
p.CastShadow = false; p.Massless = true; p.Anchored = true
if cframe then p.CFrame = cframe end
return p
end
local function SC_ensureGroup(model, groupName, childCount)
if model:FindFirstChild(groupName) then return end
local base = model:GetPivot()
if childCount == 0 then
-- container is a Model whose direct BasePart children are the ammo shells (Flare Gun "Shell")
local container = Instance.new("Model")
container.Name = groupName
local prim = SC_makeProxyPart("Primary", base)
prim.Parent = container
container.PrimaryPart = prim
-- one inert shell part so :GetChildren() has a BasePart to register (harmless if ammo>0 keeps it hidden)
SC_makeProxyPart("Shell1", base).Parent = container
container.Parent = model
elseif childCount == -1 then
-- container Model that must contain a child named "Sphere" (Slingshot Ball.Sphere)
local container = Instance.new("Model")
container.Name = groupName
local prim = SC_makeProxyPart("Primary", base)
prim.Parent = container
container.PrimaryPart = prim
SC_makeProxyPart("Sphere", base).Parent = container
container.Parent = model
else
-- container Model with numbered children "1".."n" (Bullets/ReloadBullets) - reuse the revolver builder
SC_fixRevolverAmmoGroup(model, groupName)
-- if the split layout wasn't present, SC_fixRevolverAmmoGroup returns early; build a bare proxy instead
if not model:FindFirstChild(groupName) then
local container = Instance.new("Model")
container.Name = groupName
local prim = SC_makeProxyPart("Primary", base)
prim.Parent = container
container.PrimaryPart = prim
for i = 1, childCount do SC_makeProxyPart(tostring(i), base).Parent = container end
container.PrimaryPart = prim
container.Parent = model
end
end
end
-- Guard the generic ClientViewModel._Setup: it does `v.PrimaryPart = v.Primary` for every child Model of the
-- ItemModel. A skin submodel Model with no child named "Primary" makes that assignment error and aborts setup
-- (weapon never appears). Give any such Model a Primary so _Setup survives.
local function SC_fixSubmodels(model, weapon)
if not model then return end
for _, c in ipairs(model:GetChildren()) do
if c:IsA("Model") and c.Name ~= "_fake" then
if not c:FindFirstChild("Primary") then
local prim = SC_makeProxyPart("Primary", c:GetPivot())
-- prefer an existing BasePart as the pivot so the proxy sits with the mesh
local anyPart = c:FindFirstChildWhichIsA("BasePart", true)
if anyPart then prim.CFrame = anyPart.CFrame end
prim.Transparency = 1
prim.Parent = c
end
end
end
local req = weapon and SC_submodelReq[weapon]
if req then
for groupName, childCount in pairs(req) do
pcall(function() SC_ensureGroup(model, groupName, childCount) end)
end
end
-- ensure specific named parts inside named submodels (subclass _Init WaitForChild targets)
local preq = weapon and SC_partReq[weapon]
if preq then
for subName, parts in pairs(preq) do
pcall(function()
local sub = model:FindFirstChild(subName)
if not sub then
-- skin lacks the submodel entirely (e.g. Handsaws has no Body); build an invisible proxy submodel
sub = Instance.new("Model")
sub.Name = subName
local prim = SC_makeProxyPart("Primary", model:GetPivot())
prim.Parent = sub
sub.PrimaryPart = prim
sub.Parent = model
end
local anchor = sub:FindFirstChildWhichIsA("BasePart", true)
local cf = (anchor and anchor.CFrame) or model:GetPivot()
for _, partName in ipairs(parts) do
if not sub:FindFirstChild(partName) then
SC_makeProxyPart(partName, cf).Parent = sub
end
end
end)
end
end
end
local function gb(hn, bq, gp)
local bo = q:FindFirstChild(bq)
if not bo then return end
hn:ClearAllChildren()
for _, item in ipairs(bo:GetChildren()) do
item:Clone().Parent = hn
end
if gp then hn:PivotTo(gp) end
end
local bk
local refreshAnimators = {}
local function bj(it, gx, cy)
if not it then return end
local iu
for _, v in ipairs(al:GetDescendants()) do
if v.Name == it then
iu = v
break
end
end
if not iu then return end
if cy and gx then
local hc
for _, v in ipairs(al:GetDescendants()) do
if v.Name == gx then
hc = v
break
end
end
if not hc then return end
bp(it, iu)
bl(iu, hc)
if it == "Revolver" then SC_fixRevolverAmmo(iu) end
SC_fixSubmodels(iu, it)
local iy = workspace:FindFirstChild(it)
if iy then
bp(it .. "_ws", iy)
local gp = iy:GetPivot()
bl(iy, hc)
if it == "Revolver" then SC_fixRevolverAmmo(iy) end
SC_fixSubmodels(iy, it)
iy:PivotTo(gp)
end
ai.ActiveSkins[it] = gx
hy(it, gx)
hz(it, gx)
hw(it, gx)
hx(it, gx)
local cb = dk()
if cb then
for _, hf in ipairs(cb:GetChildren()) do
bf(hf)
end
end
else
gb(iu, it, nil)
local iy = workspace:FindFirstChild(it)
if iy then
gb(iy, it .. "_ws", iy:GetPivot())
end
ai.ActiveSkins[it] = nil
hy(it, it)
hz(it, it)
hw(it, nil)
hx(it, it)
local cb = dk()
if cb then
for _, hf in ipairs(cb:GetChildren()) do
bf(hf)
end
end
end
go()
bk(it, gx, cy)
SC_applyExtras(it, gx, cy)
if refreshAnimators[it] then refreshAnimators[it]() end
end
local ag = {} -- flat per-skin sound map (phased out: sounds now via SC_soundSeq/SC_seqByRole); kept as empty table so legacy consumers no-op
local ags = {} -- per-anim sound maps (phased out: sounds now via SC_soundSeq/SC_seqByRole); kept as empty table so legacy consumers no-op
local agp = {} -- play-on-anim sounds (phased out: sounds now via SC_soundSeq/SC_seqByRole); kept as empty table so legacy consumers no-op
local agl = {["rbxassetid://122734338191015"]=true,["rbxassetid://126501912769166"]=true,["rbxassetid://13645858587"]=true,["rbxassetid://13646484113"]=true,["rbxassetid://13646484249"]=true,["rbxassetid://14812965418"]=true,["rbxassetid://91973216667023"]=true}
local agm = {
["Armature.001"]={["knife_inspect_rare"]=true},
["Balisong"]={["knife_inspect_rare"]=true},
["Banana Flare"]={["flaregun_inspect_empty"]=true,["flaregun_sprint_empty"]=true},
["Bubble Shorty"]={["shorty_inspect_rare"]=true},
["Caladbolg"]={["knife_inspect_rare"]=true},
["Campfire Spray"]={["spray_shoot_final"]=true},
["Candy Cane"]={["knife_inspect_rare"]=true},
["Fist"]={["fists_attack2"]=true},
["Hot Coals"]={["grenade_inspect"]=true,["grenade_sprint"]=true},
["Karambit"]={["knife_inspect_rare"]=true},
["Keylisong"]={["knife_inspect_rare"]=true},
["Keyrambit"]={["knife_inspect_rare"]=true},
["Keytana"]={["katana_deflect4"]=true,["katana_deflect5"]=true},
["Pencil"]={["knife_inspect_rare"]=true},
["Pocket Volcano"]={["flaregun_inspect_empty"]=true,["flaregun_sprint_empty"]=true},
["Rocket Launcher"]={["rpg_inspect_rare"]=true},
["Shark Shotgun"]={["shotgun_inspect_rare"]=true},
["Shotkey"]={["shotgun_inspect_rare"]=true},
["Toaster"]={["fists_equip"]=true,["fists_idle"]=true},
}
local ah = {}
for ix, he in pairs(ao) do
for _, hb in ipairs(he) do
ah[hb] = ix
end
end
local ar = nil
local at = nil
local as = nil
local az = {}
local ge = {}
local aw = nil
local au = m .. " - "
local av = #au
-- ===== Aybrix extras: scope textures, throwable/projectile models, muzzle flashes, misc effects =====
local SC_assets = k.PlayerScripts:WaitForChild("Assets", 10)
local SC_throwables = SC_assets and SC_assets:FindFirstChild("Throwables")
local SC_projectiles = SC_assets and SC_assets:FindFirstChild("Projectiles")
local SC_misc = SC_assets and SC_assets:FindFirstChild("Misc")
local SC_swaps = {}
local function SC_compact(s) return (s:gsub("[^%w]", "")) end
local function SC_exchangeNames(a, bq)
local an, bn = a.Name, bq.Name
a.Name = "__SC_tmp__"
bq.Name = an
a.Name = bn
end
local function SC_doSwap(it, base, skin)
if not base or not skin or base == skin then return end
SC_swaps[it] = SC_swaps[it] or {}
local rec = {base = base, skin = skin, baseName = base.Name, skinName = skin.Name}
SC_exchangeNames(base, skin)
table.insert(SC_swaps[it], rec)
end
local function SC_doAlias(it, skin, aliasName)
if not skin or skin.Name == aliasName then return end
SC_swaps[it] = SC_swaps[it] or {}
local old = skin.Name
skin.Name = aliasName
table.insert(SC_swaps[it], {skin = skin, oldName = old})
end
local function SC_undoSwaps(it)
local list = SC_swaps[it]
if not list then return end
for i = #list, 1, -1 do
local r = list[i]
pcall(function()
if r.base then r.base.Name = r.baseName; r.skin.Name = r.skinName else r.skin.Name = r.oldName end
end)
end
SC_swaps[it] = nil
end
-- folders under Misc whose entries are named by skin; FreezeEffects uses short names
local SC_effectAlias = {
["Temporal Ray"] = {FreezeEffects = "Temporal"},
["Bubble Ray"] = {FreezeEffects = "Bubble"},
["Spider Ray"] = {FreezeEffects = "Cocoon"},
["Wrapped Freeze Ray"] = {FreezeEffects = "Wrapped"},
["Gum Ray"] = {FreezeEffects = "Gum"},
["Permasand"] = {FreezeEffects = "SandBucket"},
["Water Balloon"] = {Snowballs = "WaterBalloon", SnowballParticles = "WaterBalloon"},
["Blobsaw"] = {ChainsawParticles = "Chainsaw"},
["Experiment D15"] = {Vortexes = "Distortion"},
}
-- explosion parts in Misc: skin -> part name (generic <CompactName>ExplosionParticles/Effect is tried first)
local SC_explosionAlias = {
["Cyber Distortion"] = "CyberExplosionParticles",
["Advanced Satchel"] = "AdvancedExplosionParticles",
["Experiment D15"] = "ExperimentD15ExplosionParticles",
}
local function SC_findExplosionPart(nm, extra)
if not SC_misc then return nil end
if extra and SC_misc:FindFirstChild(extra) then return SC_misc:FindFirstChild(extra) end
local c = SC_compact(nm)
return SC_misc:FindFirstChild(c .. "ExplosionParticles") or SC_misc:FindFirstChild(c .. "ExplosionEffect")
end
local function SC_applySwaps(it, gx)
-- thrown grenade / rocket / arrow etc. world models
if SC_throwables then
local base, skin = SC_throwables:FindFirstChild(it), SC_throwables:FindFirstChild(gx)
if base and skin then SC_doSwap(it, base, skin) end
end
if SC_projectiles then
local base, skin = SC_projectiles:FindFirstChild(it), SC_projectiles:FindFirstChild(gx)
if base and skin then SC_doSwap(it, base, skin) end
end
if not SC_misc then return end
-- muzzle flashes: game looks up ViewModel name, then item name, then Default
local mf = SC_misc:FindFirstChild("MuzzleFlashes")
if mf then
local skin = mf:FindFirstChild(gx)
if skin then
local base = mf:FindFirstChild(it)
if base then SC_doSwap(it, base, skin) else SC_doAlias(it, skin, it) end
end
end
-- every other effect folder: <Folder>[skin] <-> <Folder>[class] or <Folder>.Default
local alias = SC_effectAlias[gx] or {}
for _, fo in ipairs(SC_misc:GetChildren()) do
if fo:IsA("Folder") and fo.Name ~= "MuzzleFlashes" and fo.Name ~= "EquipmentScenes" then
local skinName = alias[fo.Name] or gx
local skin = fo:FindFirstChild(skinName)
if skin then
local base = fo:FindFirstChild(it) or fo:FindFirstChild("Default")
if base and base ~= skin then SC_doSwap(it, base, skin) end
end
end
end
-- explosion particle parts (Exogun / Distortion / Freeze Ray families etc.)
local sx = SC_findExplosionPart(gx, SC_explosionAlias[gx])
local bx = SC_findExplosionPart(it, nil)
if sx and bx and sx ~= bx then SC_doSwap(it, bx, sx) end
end
-- ===== scope textures (values taken from ItemInterface.Mouse.Scope module) =====
local SC_scopes = {
["Pixel Sniper"] = {Blur = "rbxassetid://18171031143", Circle = "rbxassetid://18171045114", Pixel = true, Size = 1},
["Keyper"] = {Blur = "rbxassetid://129335242148588", Circle = "rbxassetid://81498448678518", Pixel = false, Size = 1.25},
["Pixel Crossbow"] = {Circle = "rbxassetid://97622703342015", Pixel = true, Size = 1},
}
local SC_scopeOrig = {}
local function SC_applyScope(frame)
local ix = frame.Name:match("^.+ %- (.+)$")
if not ix then return end
local mouse = frame:FindFirstChild("Mouse")
local sc = mouse and mouse:FindFirstChild("Scope")
if not sc then return end
local blurF, circF = sc:FindFirstChild("Blur"), sc:FindFirstChild("Circle")
local bi = blurF and blurF:FindFirstChild("ImageLabel")
local ci = circF and circF:FindFirstChild("ImageLabel")
if not bi or not ci then return end
local o = SC_scopeOrig[frame]
if not o then
o = {Blur = bi.Image, Circle = ci.Image, BS = bi.Size, CS = ci.Size, BR = bi.ResampleMode, CR = ci.ResampleMode}
SC_scopeOrig[frame] = o
end
local gx = ai.ActiveSkins[ix]
local cfg = gx and SC_scopes[gx]
if cfg then
if cfg.Blur then bi.Image = cfg.Blur end
if cfg.Circle then ci.Image = cfg.Circle end
local rs = cfg.Pixel and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
bi.ResampleMode = rs
ci.ResampleMode = rs
if cfg.Size then
bi.Size = UDim2.new(cfg.Size, 0, cfg.Size, 0)
ci.Size = UDim2.new(cfg.Size, 0, cfg.Size, 0)
end
else
bi.Image, ci.Image = o.Blur, o.Circle
bi.Size, ci.Size = o.BS, o.CS
bi.ResampleMode, ci.ResampleMode = o.BR, o.CR
end
end
local SC_itemInterfaces
local function SC_refreshScopes()
if not SC_itemInterfaces then return end
for _, fr in ipairs(SC_itemInterfaces:GetChildren()) do
pcall(SC_applyScope, fr)
end
end
task.spawn(function()
local pg = k:WaitForChild("PlayerGui", 30)
local mg = pg and pg:WaitForChild("MainGui", 30)
local mf = mg and mg:WaitForChild("MainFrame", 30)
local ii = mf and mf:WaitForChild("ItemInterfaces", 30)
if not ii then return end
SC_itemInterfaces = ii
ii.ChildAdded:Connect(function(fr)
task.defer(function()
for _ = 1, 50 do
local mouse = fr:FindFirstChild("Mouse")
if mouse and mouse:FindFirstChild("Scope") then break end
task.wait(0.1)
end
pcall(SC_applyScope, fr)
end)
end)
ii.ChildRemoved:Connect(function(fr) SC_scopeOrig[fr] = nil end)
SC_refreshScopes()
end)
function SC_applyExtras(it, gx, cy)
pcall(SC_undoSwaps, it)
if cy and gx then pcall(SC_applySwaps, it, gx) end
SC_refreshScopes()
end
-- ===== (2026 patch) generated sound/anim data from live SoundCallbacks & viewmodel modules =====
SC_baseAnimSounds={
["assaultrifle_inspect"]={["rbxassetid://13236549929"]=true,["rbxassetid://13236549962"]=true,["rbxassetid://13455395017"]=true},
["assaultrifle_reload"]={["rbxassetid://13158735106"]=true,["rbxassetid://13236549929"]=true,["rbxassetid://13236549962"]=true,["rbxassetid://13455395017"]=true},
["assaultrifle_shoot1"]={["rbxassetid://13087362838"]=true},
["battleaxe_attack1"]={["rbxassetid://77594993345414"]=true},
["battleaxe_attack2"]={["rbxassetid://77594993345414"]=true},
["battleaxe_inspect"]={["rbxassetid://128809359344035"]=true,["rbxassetid://13158735106"]=true,["rbxassetid://137300623286123"]=true},
["battleaxe_spinattack"]={["rbxassetid://124261472912756"]=true,["rbxassetid://124941279780653"]=true,["rbxassetid://125852790214228"]=true},
["bow_charge"]={["rbxassetid://13682532502"]=true},
["bow_charge_release"]={["rbxassetid://13677205578"]=true,["rbxassetid://13677205647"]=true,["rbxassetid://13677205703"]=true,["rbxassetid://13682183816"]=true},
["bow_equip"]={["rbxassetid://13682183816"]=true},
["bow_inspect"]={["rbxassetid://13682532502"]=true},
["bow_reload"]={["rbxassetid://13682183816"]=true},
["bow_shoot1"]={["rbxassetid://13677205578"]=true,["rbxassetid://13677205647"]=true,["rbxassetid://13677205703"]=true},
["burstrifle_inspect"]={["rbxassetid://13158735106"]=true},
["burstrifle_reload"]={["rbxassetid://13160326139"]=true,["rbxassetid://13236549929"]=true,["rbxassetid://13236549962"]=true},
["burstrifle_shoot1"]={["rbxassetid://13087362838"]=true},
["chainsaw_attack1"]={["rbxassetid://13682223944"]=true,["rbxassetid://13682898881"]=true},
["chainsaw_attack2"]={["rbxassetid://13682223944"]=true,["rbxassetid://13682898881"]=true},
["chainsaw_equip"]={["rbxassetid://13645858825"]=true,["rbxassetid://13645858977"]=true},
["crossbow_reload"]={["rbxassetid://13682532502"]=true,["rbxassetid://76155503538875"]=true},
["crossbow_shoot1"]={["rbxassetid://82715240396507"]=true},
["daggers_reload"]={["rbxassetid://99837158417289"]=true},
["daggers_shoot1"]={["rbxassetid://101759165907297"]=true},
["daggers_shoot2"]={["rbxassetid://76357741438822"]=true},
["distortion_equip"]={["rbxassetid://13158735106"]=true,["rbxassetid://73931497990415"]=true},
["distortion_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://132926867312544"]=true,["rbxassetid://139955889483895"]=true},
["distortion_shoot1"]={["rbxassetid://126144885809059"]=true,["rbxassetid://138109667994070"]=true},
["elixir_equip"]={["rbxassetid://122561507885884"]=true},
["energypistols_equip"]={["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["energypistols_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["energypistols_shoot1"]={["rbxassetid://120386834342865"]=true},
["energyrifle_equip"]={["rbxassetid://105876698718377"]=true},
["energyrifle_shoot1"]={["rbxassetid://73644074370077"]=true},
["exogun_equip"]={["rbxassetid://17266071099"]=true},
["exogun_inspect"]={["rbxassetid://13158735106"]=true},
["exogun_reload"]={["rbxassetid://17266070911"]=true},
["exogun_shoot1"]={["rbxassetid://17266070755"]=true},
["fists_attack1"]={["rbxassetid://13160401062"]=true},
["fists_attack2"]={["rbxassetid://13160401062"]=true},
["fists_inspect"]={["rbxassetid://13160489311"]=true},
["flamethrower_inspect"]={["rbxassetid://13158735106"]=true},
["flaregun_equip"]={["rbxassetid://13158330383"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["flaregun_equip_empty"]={["rbxassetid://13158330383"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["flaregun_inspect"]={["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["flaregun_inspect_empty"]={["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["flaregun_reload"]={["rbxassetid://13158330383"]=true,["rbxassetid://13235979356"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://13456860578"]=true},
["flaregun_shoot1"]={["rbxassetid://13169270306"]=true,["rbxassetid://13245117413"]=true,["rbxassetid://13245117702"]=true},
["freezeray_equip"]={["rbxassetid://18429138544"]=true},
["freezeray_inspect"]={["rbxassetid://18429093191"]=true},
["freezeray_shoot1"]={["rbxassetid://18431054958"]=true},
["glasscannon_shoot1"]={["rbxassetid://124169329305367"]=true,["rbxassetid://134885549628226"]=true},
["grenade_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://13160326139"]=true},
["grenade_lob_finish"]={["rbxassetid://14522189766"]=true},
["grenade_lob_start_pinpull"]={["rbxassetid://14522129645"]=true},
["grenade_throw_finish"]={["rbxassetid://14522189766"]=true},
["grenade_throw_start_pinpull"]={["rbxassetid://14522129645"]=true},
["grenadelauncher_equip"]={["rbxassetid://17274369044"]=true},
["grenadelauncher_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://17274387490"]=true},
["grenadelauncher_reload"]={["rbxassetid://17274798198"]=true,["rbxassetid://17274798406"]=true,["rbxassetid://17274798538"]=true,["rbxassetid://17274798693"]=true},
["grenadelauncher_shoot1"]={["rbxassetid://17274368912"]=true,["rbxassetid://17274369233"]=true},
["gunblade_attack1_blade"]={["rbxassetid://77594993345414"]=true},
["gunblade_attack2_blade"]={["rbxassetid://77594993345414"]=true},
["gunblade_attack_blade_onhit"]={["rbxassetid://96886470957330"]=true},
["gunblade_attack_blade_onhit2"]={["rbxassetid://96886470957330"]=true},
["gunblade_shoot1"]={["rbxassetid://96886470957330"]=true},
["handgun_equip"]={["rbxassetid://13158610792"]=true},
["handgun_inspect"]={["rbxassetid://13158330666"]=true,["rbxassetid://13907558634"]=true,["rbxassetid://13907558696"]=true},
["handgun_reload"]={["rbxassetid://13158330383"]=true,["rbxassetid://13158330555"]=true,["rbxassetid://13158330666"]=true},
["handgun_reload_empty"]={["rbxassetid://13158330555"]=true,["rbxassetid://13158330666"]=true,["rbxassetid://17247776127"]=true},
["handgun_shoot1"]={["rbxassetid://13110197220"]=true,["rbxassetid://13110197302"]=true},
["handgun_shoot_final"]={["rbxassetid://13110197302"]=true,["rbxassetid://13158330479"]=true},
["jumppad_inspect"]={["rbxassetid://13160326139"]=true,["rbxassetid://13456860578"]=true},
["katana_attack1"]={["rbxassetid://14000023581"]=true},
["katana_attack2"]={["rbxassetid://14000023392"]=true},
["katana_deflect_idle"]={["rbxassetid://14798337918"]=true},
["katana_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://14000093824"]=true},
["katana_inspect_rare"]={["rbxassetid://14000023392"]=true,["rbxassetid://14000023581"]=true,["rbxassetid://14427782350"]=true,["rbxassetid://14427935597"]=true},
["knife_attack1"]={["rbxassetid://13455968853"]=true},
["knife_attack2"]={["rbxassetid://13455968789"]=true},
["knife_equip"]={["rbxassetid://13160326139"]=true,["rbxassetid://14427935597"]=true},
["knife_heavyattack1"]={["rbxassetid://13160400909"]=true},
["knife_inspect"]={["rbxassetid://13158735106"]=true},
["knife_inspect_rare"]={["rbxassetid://13158735106"]=true,["rbxassetid://13160400937"]=true,["rbxassetid://13169152449"]=true},
["knife_karambit_attack1"]={["rbxassetid://13455968853"]=true},
["knife_karambit_attack2"]={["rbxassetid://13455968789"]=true},
["knife_karambit_heavyattack1"]={["rbxassetid://13160400909"]=true},
["maul_attack1"]={["rbxassetid://136633555539199"]=true},
["maul_attack2"]={["rbxassetid://136633555539199"]=true},
["medkit_inspect"]={["rbxassetid://13160326139"]=true,["rbxassetid://13456860532"]=true,["rbxassetid://13456860578"]=true},
["medkit_use"]={["rbxassetid://13160326139"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://13505411336"]=true,["rbxassetid://13505411414"]=true},
["medkit_use_quick"]={["rbxassetid://13158735106"]=true,["rbxassetid://17123622923"]=true},
["minigun_equip"]={["rbxassetid://17247639614"]=true},
["minigun_inspect"]={["rbxassetid://17247639272"]=true,["rbxassetid://17247639614"]=true},
["molotov_idle"]={["rbxassetid://14812965418"]=true},
["paintballgun_inspect"]={["rbxassetid://13158735106"]=true},
["paintballgun_reload"]={["rbxassetid://13456860578"]=true,["rbxassetid://14427935597"]=true,["rbxassetid://17092564046"]=true},
["paintballgun_shoot1"]={["rbxasset://sounds//paintball.wav"]=true},
["paintballgun_throw"]={["rbxassetid://14522189766"]=true},
["permafrost_inspect"]={["rbxassetid://13158735106"]=true},
["permafrost_reload"]={["rbxassetid://13160326139"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://97621886814272"]=true},
["permafrost_shoot1"]={["rbxassetid://100912632191313"]=true,["rbxassetid://108185335541864"]=true},
["permafrost_throw"]={["rbxassetid://14522189766"]=true},
["revolver_equip"]={["rbxassetid://13483008798"]=true},
["revolver_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["revolver_quickshot"]={["rbxassetid://14417088974"]=true,["rbxassetid://14417089046"]=true,["rbxassetid://14417089152"]=true,["rbxassetid://14417089307"]=true},
["revolver_reload"]={["rbxassetid://13483008798"]=true,["rbxassetid://14240943641"]=true,["rbxassetid://14240944327"]=true,["rbxassetid://14240944488"]=true},
["revolver_reload_empty"]={["rbxassetid://13483008798"]=true,["rbxassetid://14240943641"]=true,["rbxassetid://14240944327"]=true},
["revolver_shoot1"]={["rbxassetid://14417088974"]=true,["rbxassetid://14417089046"]=true,["rbxassetid://14417089152"]=true,["rbxassetid://14417089307"]=true},
["riotshield_attack1"]={["rbxassetid://98658929863025"]=true},
["riotshield_attack2"]={["rbxassetid://98658929863025"]=true},
["riotshield_equip"]={["rbxassetid://17247639614"]=true},
["rpg_inspect"]={["rbxassetid://13158735106"]=true},
["rpg_inspect_rare"]={["rbxassetid://13456613343"]=true},
["rpg_reload"]={["rbxassetid://13456746075"]=true,["rbxassetid://13456746131"]=true},
["rpg_shoot1"]={["rbxassetid://13455968895"]=true},
["satchel_detonate"]={["rbxassetid://75265411785539"]=true},
["scepter_equip"]={["rbxassetid://81581333373301"]=true,["rbxassetid://98628701005071"]=true},
["scepter_inspect"]={["rbxassetid://13158735106"]=true},
["scepter_shoot1"]={["rbxassetid://101871795752161"]=true},
["scythe_attack1"]={["rbxassetid://14111617408"]=true},
["scythe_attack2"]={["rbxassetid://14111617269"]=true},
["scythe_inspect"]={["rbxassetid://13158735106"]=true},
["shorty_inspect_rare"]={["rbxassetid://13158735106"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://13483008798"]=true},
["shorty_reload"]={["rbxassetid://13235979356"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://13483008798"]=true},
["shorty_reload_empty"]={["rbxassetid://13235979356"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://13483008798"]=true},
["shorty_shoot1"]={["rbxassetid://13479562219"]=true},
["shotgun_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://13515046921"]=true,["rbxassetid://13515046988"]=true},
["shotgun_inspect_rare"]={["rbxassetid://13160326139"]=true,["rbxassetid://13235979356"]=true,["rbxassetid://13236026280"]=true,["rbxassetid://13515046921"]=true,["rbxassetid://13515046988"]=true},
["shotgun_reload_empty_finish2"]={["rbxassetid://13515046921"]=true,["rbxassetid://13515046988"]=true},
["shotgun_reload_empty_start"]={["rbxassetid://13515046872"]=true,["rbxassetid://13515046921"]=true,["rbxassetid://13515046988"]=true},
["shotgun_reload_finish"]={["rbxassetid://13515046872"]=true},
["shotgun_reload_segment"]={["rbxassetid://13515046872"]=true},
["shotgun_shoot1"]={["rbxassetid://13479562219"]=true,["rbxassetid://13515046921"]=true,["rbxassetid://13515046988"]=true,["rbxassetid://13531443905"]=true},
["slingshot_inspect"]={["rbxassetid://13682532502"]=true},
["slingshot_shoot1"]={["rbxasset://sounds//Rubber band sling shot.mp3"]=true},
["sniper_equip"]={["rbxassetid://13455394948"]=true},
["sniper_inspect"]={["rbxassetid://13455229044"]=true,["rbxassetid://13455229188"]=true,["rbxassetid://13455394948"]=true,["rbxassetid://13455395017"]=true},
["sniper_reload"]={["rbxassetid://13455229044"]=true,["rbxassetid://13455229188"]=true},
["sniper_reload_empty"]={["rbxassetid://13455229044"]=true,["rbxassetid://13455229188"]=true,["rbxassetid://13455394948"]=true,["rbxassetid://13455395017"]=true,["rbxassetid://13455395090"]=true},
["sniper_shoot1"]={["rbxassetid://13270206087"]=true,["rbxassetid://13270206222"]=true,["rbxassetid://13455394948"]=true,["rbxassetid://13455395017"]=true,["rbxassetid://13455395090"]=true},
["spear_attack1"]={["rbxassetid://105025971160103"]=true,["rbxassetid://117634080761694"]=true,["rbxassetid://119713534712313"]=true},
["spear_attack2"]={["rbxassetid://105025971160103"]=true,["rbxassetid://117634080761694"]=true,["rbxassetid://119713534712313"]=true},
["spear_equip"]={["rbxassetid://13158735106"]=true,["rbxassetid://13160326139"]=true},
["spear_inspect"]={["rbxassetid://13158735106"]=true,["rbxassetid://13160326139"]=true},
["spear_throw"]={["rbxassetid://111073083700270"]=true,["rbxassetid://132703068792668"]=true,["rbxassetid://94924686270578"]=true},
["spear_throw_final"]={["rbxassetid://111073083700270"]=true,["rbxassetid://132703068792668"]=true,["rbxassetid://94924686270578"]=true},
["spray_equip"]={["rbxassetid://13483008798"]=true},
["spray_reload"]={["rbxassetid://13158330555"]=true,["rbxassetid://84163808107137"]=true},
["spray_reload_empty"]={["rbxassetid://13158330555"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://82721606455832"]=true,["rbxassetid://84163808107137"]=true},
["spray_shoot1"]={["rbxassetid://100354903585817"]=true},
["spray_shoot_final"]={["rbxassetid://100354903585817"]=true,["rbxassetid://13158330479"]=true},
["subspacetripmine_inspect"]={["rbxassetid://11956590"]=true,["rbxassetid://13158735106"]=true},
["trowel_attack1"]={["rbxassetid://17131614494"]=true},
["trowel_attack2"]={["rbxassetid://17131614494"]=true},
["trowel_build"]={["rbxasset://sounds//bass.wav"]=true},
["trowel_inspect"]={["rbxassetid://13160326139"]=true,["rbxassetid://13456860578"]=true,["rbxassetid://14427935597"]=true},
["uzi_inspect"]={["rbxassetid://13158735106"]=true},
["uzi_reload"]={["rbxassetid://13158330555"]=true,["rbxassetid://13158330666"]=true},
["uzi_shoot1"]={["rbxassetid://16397424081"]=true,["rbxassetid://16526184265"]=true,["rbxassetid://16526184479"]=true,["rbxassetid://16526184730"]=true,["rbxassetid://16526185100"]=true},
["warhorn_use"]={["rbxassetid://73325703605178"]=true,["rbxassetid://94406584083681"]=true},
["warper_equip"]={["rbxassetid://107539891279940"]=true},
["warper_inspect"]={["rbxassetid://13158735106"]=true},
["warper_shoot1"]={["rbxassetid://84239597144951"]=true,["rbxassetid://99734844867178"]=true},
["wildcat_state1_inspect"]={["rbxassetid://13158330555"]=true,["rbxassetid://13158735106"]=true,["rbxassetid://13236549962"]=true},
["wildcat_state1_reload"]={["rbxassetid://13158330555"]=true,["rbxassetid://13236549962"]=true},
["wildcat_state1_shoot1"]={["rbxassetid://101461115963186"]=true,["rbxassetid://134260292117186"]=true,["rbxassetid://72815891526849"]=true},
["wildcat_state2_inspect"]={["rbxassetid://13158330555"]=true,["rbxassetid://13158735106"]=true,["rbxassetid://13236549962"]=true},
["wildcat_state2_reload"]={["rbxassetid://13158330555"]=true,["rbxassetid://13236549962"]=true},
["wildcat_state2_shoot1"]={["rbxassetid://101461115963186"]=true,["rbxassetid://134260292117186"]=true,["rbxassetid://72815891526849"]=true},
}
SC_roleAnim={
["AK-47|assaultrifle_shoot1"]="assaultrifle_ak47_shoot1",
["AKEY-47|assaultrifle_equip"]="assaultrifle_akey47_equip",
["AKEY-47|assaultrifle_inspect"]="assaultrifle_akey47_inspect",
["AKEY-47|assaultrifle_reload"]="assaultrifle_akey47_reload",
["AKEY-47|assaultrifle_shoot1"]="assaultrifle_akey47_shoot1",
["Aces|daggers_reload"]="daggers_aces_reload",
["Aces|daggers_shoot1"]="daggers_aces_shoot1",
["Aces|daggers_shoot2"]="daggers_aces_shoot2",
["Advanced Satchel|satchel_detonate"]="satchel_advancedsatchel_detonate",
["Air Horn|warhorn_use"]="warhorn_airhorn_use",
["Anchor|scythe_attack1"]="scythe_anchor_attack1",
["Anchor|scythe_attack2"]="scythe_anchor_attack2",
["Aqua Burst|burstrifle_shoot1"]="burstrifle_aquaburst_shoot1",
["Arcade Claw|grappler_equip"]="grappler_arcadeclaw_equip",
["Arcade Claw|grappler_idle"]="grappler_arcadeclaw_idle",
["Arcade Claw|grappler_inspect"]="grappler_arcadeclaw_inspect",
["Arcade Claw|grappler_pull"]="grappler_arcadeclaw_pull",
["Arcade Claw|grappler_shoot"]="grappler_arcadeclaw_shoot",
["Arcade Claw|grappler_sprint"]="grappler_arcadeclaw_sprint",
["Arcane Warper|warper_equip"]="warper_arcanewarper_equip",
["Arcane Warper|warper_idle"]="warper_arcanewarper_idle",
["Arcane Warper|warper_inspect"]="warper_arcanewarper_inspect",
["Arcane Warper|warper_shoot1"]="warper_arcanewarper_shoot1",
["Arcane Warper|warper_sprint"]="warper_arcanewarper_sprint",
["Arch Crossbow|crossbow_equip"]="crossbow_archcrossbow_equip",
["Arch Crossbow|crossbow_idle"]="crossbow_archcrossbow_idle",
["Arch Crossbow|crossbow_inspect"]="crossbow_archcrossbow_inspect",
["Arch Crossbow|crossbow_reload"]="crossbow_archcrossbow_reload",
["Arch Crossbow|crossbow_shoot1"]="crossbow_archcrossbow_shoot1",
["Arch Crossbow|crossbow_sprint"]="crossbow_archcrossbow_sprint",
["Arch Katana|katana_attack1"]="katana_archkatana_attack1",
["Arch Katana|katana_attack2"]="katana_archkatana_attack2",
["Arch Katana|katana_deflect1"]="katana_archkatana_deflect1",
["Arch Katana|katana_deflect2"]="katana_archkatana_deflect2",
["Arch Katana|katana_deflect3"]="katana_archkatana_deflect3",
["Arch Katana|katana_deflect4"]="katana_archkatana_deflect4",
["Arch Katana|katana_deflect5"]="katana_archkatana_deflect5",
["Arch Katana|katana_deflect_idle"]="katana_archkatana_deflect_idle",
["Arch Katana|katana_equip"]="katana_archkatana_equip",
["Arch Katana|katana_idle"]="katana_archkatana_idle",
["Arch Katana|katana_inspect"]="katana_archkatana_inspect",
["Arch Katana|katana_inspect_rare"]="katana_archkatana_inspect_rare",
["Arch Katana|katana_sprint2"]="katana_archkatana_sprint",
["Arch Molotov|grenade_equip"]="molotov_archmolotov_equip",
["Arch Molotov|grenade_inspect"]="molotov_archmolotov_inspect",
["Arch Molotov|grenade_lob_finish"]="molotov_archmolotov_lob_finish",
["Arch Molotov|grenade_lob_idle"]="molotov_archmolotov_lob_idle",
["Arch Molotov|grenade_lob_start"]="molotov_archmolotov_lob_start",
["Arch Molotov|grenade_sprint"]="molotov_archmolotov_sprint",
["Arch Molotov|grenade_throw_finish"]="molotov_archmolotov_throw_finish",
["Arch Molotov|grenade_throw_idle"]="molotov_archmolotov_throw_idle",
["Arch Molotov|grenade_throw_start"]="molotov_archmolotov_throw_start",
["Arch Molotov|molotov_idle"]="molotov_archmolotov_idle",
["Armature.001|knife_attack1"]="knife_balisong_attack1",
["Armature.001|knife_attack2"]="knife_balisong_attack2",
["Armature.001|knife_equip"]="knife_balisong_equip",
["Armature.001|knife_heavyattack1"]="knife_balisong_heavyattack1",
["Armature.001|knife_idle"]="knife_balisong_idle",
["Armature.001|knife_inspect"]="knife_balisong_inspect",
["Armature.001|knife_inspect_rare"]="knife_balisong_inspect",
["Armature.001|knife_sprint"]="knife_balisong_sprint",
["Augmented Rifle|assaultrifle_equip"]="assaultrifle_aug_equip",
["Augmented Rifle|assaultrifle_idle"]="assaultrifle_aug_idle",
["Augmented Rifle|assaultrifle_inspect"]="assaultrifle_aug_inspect",
["Augmented Rifle|assaultrifle_reload"]="assaultrifle_aug_reload",
["Augmented Rifle|assaultrifle_shoot1"]="assaultrifle_aug_shoot1",
["Augmented Rifle|assaultrifle_sprint"]="assaultrifle_aug_sprint",
["Balance|grenade_lob_start_pinpull"]="grenade_lob_start",
["Balance|grenade_throw_start_pinpull"]="grenade_throw_start",
["Balisong|knife_attack1"]="knife_balisong_attack1",
["Balisong|knife_attack2"]="knife_balisong_attack2",
["Balisong|knife_equip"]="knife_balisong_equip",
["Balisong|knife_heavyattack1"]="knife_balisong_heavyattack1",
["Balisong|knife_idle"]="knife_balisong_idle",
["Balisong|knife_inspect"]="knife_balisong_inspect",
["Balisong|knife_inspect_rare"]="knife_balisong_inspect_rare",
["Balisong|knife_sprint"]="knife_balisong_sprint",
["Balloon Axe|battleaxe_attack1"]="battleaxe_balloonaxe_attack1",
["Balloon Axe|battleaxe_attack2"]="battleaxe_balloonaxe_attack2",
["Balloon Axe|battleaxe_spinattack"]="battleaxe_balloonaxe_spinattack",
["Balloon Bow|bow_charge_release"]="bow_balloonbow_charge_release",
["Balloon Bow|bow_equip"]="bow_balloonbow_equip",
["Balloon Bow|bow_reload"]="bow_balloonbow_reload",
["Balloon Bow|bow_shoot1"]="bow_balloonbow_shoot1",
["Balloon Launcher|grenadelauncher_equip"]="grenadelauncher_balloonlauncher_equip",
["Balloon Launcher|grenadelauncher_inspect"]="grenadelauncher_balloonlauncher_inspect",
["Balloon Launcher|grenadelauncher_reload"]="grenadelauncher_balloonlauncher_reload",
["Balloon Launcher|grenadelauncher_shoot1"]="grenadelauncher_balloonlauncher_shoot1",
["Balloon Shorty|shorty_inspect_rare"]="shorty_balloonshorty_inspect_rare",
["Balloon Shorty|shorty_reload"]="shorty_balloonshorty_reload",
["Balloon Shorty|shorty_reload_empty"]="shorty_balloonshorty_reload_empty",
["Balloon Shorty|shorty_shoot1"]="shorty_balloonshorty_shoot1",
["Balloon Shotgun|shotgun_equip"]="shotgun_balloonshotgun_equip",
["Balloon Shotgun|shotgun_inspect"]="shotgun_balloonshotgun_inspect",
["Balloon Shotgun|shotgun_inspect_rare"]="shotgun_balloonshotgun_inspect_rare",
["Balloon Shotgun|shotgun_reload_empty_finish2"]="shotgun_balloonshotgun_reload_empty_finish2",
["Balloon Shotgun|shotgun_reload_empty_start"]="shotgun_balloonshotgun_reload_empty_start",
["Balloon Shotgun|shotgun_reload_finish"]="shotgun_balloonshotgun_reload_finish",
["Balloon Shotgun|shotgun_reload_segment"]="shotgun_balloonshotgun_reload_segment",
["Balloon Shotgun|shotgun_shoot1"]="shotgun_balloonshotgun_shoot1",
["Ban Axe|battleaxe_attack1"]="battleaxe_banaxe_attack1",
["Ban Axe|battleaxe_attack2"]="battleaxe_banaxe_attack2",
["Ban Axe|battleaxe_spinattack"]="battleaxe_banaxe_spinattack",
["Ban Hammer|maul_attack1"]="maul_banhammer_attack1",
["Ban Hammer|maul_attack2"]="maul_banhammer_attack2",
["Banana Flare|flaregun_equip"]="flaregun_bananaflare_equip",
["Banana Flare|flaregun_equip_empty"]="flaregun_bananaflare_equip",
["Banana Flare|flaregun_idle"]="flaregun_bananaflare_idle",
["Banana Flare|flaregun_idle_empty"]="flaregun_bananaflare_idle",
["Banana Flare|flaregun_inspect"]="flaregun_bananaflare_inspect",
["Banana Flare|flaregun_inspect_empty"]="flaregun_bananaflare_inspect",
["Banana Flare|flaregun_reload"]="flaregun_bananaflare_reload",
["Banana Flare|flaregun_shoot1"]="flaregun_bananaflare_shoot1",
["Banana Flare|flaregun_sprint"]="flaregun_bananaflare_sprint",
["Banana Flare|flaregun_sprint_empty"]="flaregun_bananaflare_sprint",
["Bat Bow|bow_charge_release"]="bow_batbow_charge_release",
["Bat Bow|bow_equip"]="bow_batbow_equip",
["Bat Bow|bow_shoot1"]="bow_batbow_shoot1",
["Bat Daggers|daggers_shoot1"]="daggers_batdaggers_shoot1",
["Bat Daggers|daggers_shoot2"]="daggers_batdaggers_shoot2",
["Bat Scythe|scythe_attack1"]="scythe_batscythe_attack1",
["Bat Scythe|scythe_attack2"]="scythe_batscythe_attack2",
["Batblade|gunblade_attack1_blade"]="gunblade_batblade_attack1_blade",
["Batblade|gunblade_attack2_blade"]="gunblade_batblade_attack2_blade",
["Batblade|gunblade_attack_blade_onhit"]="gunblade_batblade_attack_blade_onhit",
["Batblade|gunblade_attack_blade_onhit2"]="gunblade_batblade_attack_blade_onhit2",
["Batblade|gunblade_equip"]="gunblade_batblade_equip",
["Batblade|gunblade_shoot1"]="gunblade_batblade_shoot1",
["Batnade|grenade_equip"]="grenade_batnade_equip",
["Beach Ball|grenade_lob_start_pinpull"]="grenade_lob_start",
["Beach Ball|grenade_throw_start_pinpull"]="grenade_throw_start",
["Beloved Bow|bow_charge_release"]="bow_belovedbow_charge_release",
["Beloved Bow|bow_equip"]="bow_belovedbow_equip",
["Beloved Bow|bow_shoot1"]="bow_belovedbow_shoot1",
["Birthday Candle|knife_attack1"]="knife_birthdaycandle_attack1",
["Birthday Candle|knife_attack2"]="knife_birthdaycandle_attack2",
["Birthday Candle|knife_heavyattack1"]="knife_birthdaycandle_heavyattack1",
["Birthday Candle|knife_idle"]="knife_birthdaycandle_idle",
["Blaster|handgun_shoot1"]="handgun_blaster_shoot1",
["Blaster|handgun_shoot_final"]="handgun_blaster_shoot_final",
["Boba Gun|paintballgun_shoot1"]="paintballgun_bobagun_shoot1",
["Boneclaw Horn|warhorn_equip"]="warhorn_boneclawhorn_equip",
["Boneclaw Horn|warhorn_use"]="warhorn_boneclawhorn_use",
["Boneclaw Revolver|revolver_quickshot"]="revolver_boneclawrevolver_quickshot",
["Boneclaw Revolver|revolver_shoot1"]="revolver_boneclawrevolver_shoot1",
["Boneclaw Rifle|assaultrifle_shoot1"]="assaultrifle_boneclawrifle_shoot1",
["Boneclaw Spray|spray_shoot1"]="spray_boneclawspray_shoot1",
["Boneclaw Spray|spray_shoot_final"]="spray_boneclawspray_shoot_final",
["Box of Chocolates|medkit_equip"]="medkit_boxofchocolates_equip",
["Box of Chocolates|medkit_idle"]="medkit_boxofchocolates_idle",
["Box of Chocolates|medkit_inspect"]="medkit_boxofchocolates_inspect",
["Box of Chocolates|medkit_sprint"]="medkit_boxofchocolates_sprint",
["Box of Chocolates|medkit_use"]="medkit_boxofchocolates_use",
["Box of Chocolates|medkit_use_quick"]="medkit_boxofchocolates_use_quick",
["Boxing Gloves|fists_inspect"]="fists_boxinggloves_inspect",
["Brain Gun|paintballgun_shoot1"]="paintballgun_slimegun_shoot1",
["Broken Hearts|daggers_equip"]="daggers_brokenhearts_equip",
["Broken Hearts|daggers_shoot1"]="daggers_brokenhearts_shoot1",
["Broken Hearts|daggers_shoot2"]="daggers_brokenhearts_shoot2",
["Broomstick|shotgun_equip"]="shotgun_broomstick_equip",
["Broomstick|shotgun_shoot1"]="shotgun_broomstick_shoot1",
["Bubble Distortion|distortion_inspect"]="distortion_inspect2",
["Bubble Distortion|distortion_shoot1"]="distortion_bubbledistortion_shoot1",
["Bubble Ray|freezeray_equip"]="freezeray_bubbleray_equip",
["Bubble Shorty|shorty_equip"]="shorty_bubbleshorty_equip",
["Bubble Shorty|shorty_idle"]="shorty_bubbleshorty_idle",
["Bubble Shorty|shorty_inspect"]="shorty_bubbleshorty_inspect",
["Bubble Shorty|shorty_inspect_rare"]="shorty_bubbleshorty_inspect",
["Bubble Shorty|shorty_reload"]="shorty_bubbleshorty_reload",
["Bubble Shorty|shorty_reload_empty"]="shorty_bubbleshorty_reload_empty",
["Bubble Shorty|shorty_shoot1"]="shorty_bubbleshorty_shoot1",
["Bubble Shorty|shorty_sprint"]="shorty_bubbleshorty_sprint",
["Bubbler|warper_shoot1"]="warper_bubbler_shoot1",
["Bucket of Candy|medkit_equip"]="medkit_bucketofcandy_equip",
["Bucket of Candy|medkit_idle"]="medkit_bucketofcandy_idle",
["Bucket of Candy|medkit_inspect"]="medkit_bucketofcandy_inspect",
["Bucket of Candy|medkit_sprint"]="medkit_bucketofcandy_sprint",
["Bucket of Candy|medkit_use"]="medkit_bucketofcandy_use",
["Bucket of Candy|medkit_use_quick"]="medkit_bucketofcandy_use_quick",
["Bug Net|scythe_attack1"]="scythe_bugnet_attack1",
["Bug Net|scythe_attack2"]="scythe_bugnet_attack2",
["Bug Net|scythe_equip"]="scythe_bugnet_equip",
["Bug Net|scythe_idle"]="scythe_bugnet_idle",
["Bug Net|scythe_inspect"]="scythe_bugnet_inspect",
["Bug Net|scythe_sprint"]="scythe_bugnet_sprint",
["Bullpup Burst|burstrifle_equip"]="burstrifle_famas_equip",
["Bullpup Burst|burstrifle_idle"]="burstrifle_famas_idle",
["Bullpup Burst|burstrifle_inspect"]="burstrifle_famas_inspect",
["Bullpup Burst|burstrifle_reload"]="burstrifle_famas_reload",
["Bullpup Burst|burstrifle_shoot1"]="burstrifle_famas_shoot1",
["Bullpup Burst|burstrifle_sprint"]="burstrifle_famas_sprint",
["Buzzsaw|chainsaw_attack1"]="chainsaw_buzzsaw_attack1",
["Buzzsaw|chainsaw_attack2"]="chainsaw_buzzsaw_attack2",
["Buzzsaw|chainsaw_equip"]="chainsaw_buzzsaw_equip",
["Buzzsaw|chainsaw_hold_finish"]="chainsaw_buzzsaw_hold_finish",
["Buzzsaw|chainsaw_hold_loop"]="chainsaw_buzzsaw_hold_loop",
["Buzzsaw|chainsaw_hold_start"]="chainsaw_buzzsaw_hold_start",
["Buzzsaw|chainsaw_idle"]="chainsaw_buzzsaw_idle",
["Buzzsaw|chainsaw_inspect"]="chainsaw_buzzsaw_inspect",
["Buzzsaw|chainsaw_sprint"]="chainsaw_buzzsaw_sprint",
["Cactus Shotgun|shotgun_shoot1"]="shotgun_cactusshotgun_shoot1",
["Caladbolg|knife_attack1"]="knife_caladbolg_attack1",
["Caladbolg|knife_attack2"]="knife_caladbolg_attack2",
["Caladbolg|knife_equip"]="knife_caladbolg_equip",
["Caladbolg|knife_heavyattack1"]="knife_caladbolg_heavyattack1",
["Caladbolg|knife_idle"]="knife_caladbolg_idle",
["Caladbolg|knife_inspect"]="knife_caladbolg_inspect",
["Caladbolg|knife_inspect_rare"]="knife_caladbolg_inspect",
["Caladbolg|knife_sprint"]="knife_caladbolg_sprint",
["Camera|grenade_lob_start_pinpull"]="flashbang_camera_lob_start",
["Camera|grenade_throw_start_pinpull"]="flashbang_camera_throw_start",
["Campfire Crossbow|crossbow_equip"]="crossbow_campfirecrossbow_equip",
["Campfire Sniper|sniper_equip"]="sniper_campfiresniper_equip",
["Campfire Sniper|sniper_inspect"]="sniper_campfiresniper_inspect",
["Campfire Sniper|sniper_reload"]="sniper_campfiresniper_reload",
["Campfire Sniper|sniper_reload_empty"]="sniper_campfiresniper_reload_empty",
["Campfire Spray|spray_equip"]="spray_campfirespray_equip",
["Campfire Spray|spray_idle"]="spray_campfirespray_idle",
["Campfire Spray|spray_inspect"]="spray_campfirespray_inspect",
["Campfire Spray|spray_reload"]="spray_campfirespray_reload",
["Campfire Spray|spray_reload_empty"]="spray_campfirespray_reload_empty",
["Campfire Spray|spray_shoot1"]="spray_campfirespray_shoot1",
["Campfire Spray|spray_shoot_final"]="spray_campfirespray_shoot1",
["Campfire Spray|spray_sprint"]="spray_campfirespray_sprint",
["Campfire Stick|grenade_equip"]="molotov_campfirestick_equip",
["Candy Cane|knife_attack1"]="knife_karambit_attack1",
["Candy Cane|knife_attack2"]="knife_karambit_attack2",
["Candy Cane|knife_equip"]="knife_karambit_equip",
["Candy Cane|knife_heavyattack1"]="knife_karambit_heavyattack1",
["Candy Cane|knife_idle"]="knife_karambit_idle",
["Candy Cane|knife_inspect"]="knife_karambit_inspect",
["Candy Cane|knife_inspect_rare"]="knife_karambit_inspect",
["Candy Cane|knife_sprint"]="knife_karambit_sprint",
["Cannon Shorty|shorty_reload"]="shorty_reload2",
["Cannon Shorty|shorty_reload_empty"]="shorty_reload2_empty",
["Cannon Shorty|shorty_shoot1"]="shorty_cannonshorty_shoot1",
["Cerulean Axe|battleaxe_attack1"]="battleaxe_ceruleanaxe_attack1",
["Cerulean Axe|battleaxe_attack2"]="battleaxe_ceruleanaxe_attack2",
["Cerulean Axe|battleaxe_spinattack"]="battleaxe_ceruleanaxe_spinattack",
["Coffee|grenade_inspect"]="molotov_coffee_inspect",
["Coffee|molotov_idle"]="grenade_idle",
["Cookies|daggers_reload"]="daggers_cookies_reload",
["Cooler|freezeray_equip"]="freezeray_cooler_equip",
["Cooler|freezeray_idle"]="freezeray_cooler_idle",
["Cooler|freezeray_inspect"]="freezeray_cooler_inspect",
["Cooler|freezeray_shoot1"]="freezeray_cooler_shoot1",
["Cooler|freezeray_sprint"]="freezeray_cooler_sprint",
["Crab Claws|fists_attack1"]="fists_crabclaws_attack1",
["Crab Claws|fists_attack2"]="fists_crabclaws_attack2",
["Crab Claws|fists_equip"]="fists_crabclaws_equip",
["Crab Claws|fists_idle"]="fists_crabclaws_idle",
["Crab Claws|fists_inspect"]="fists_crabclaws_inspect",
["Crab Claws|fists_sprint"]="fists_crabclaws_sprint",
["Crude Gunblade|gunblade_attack1_blade"]="gunblade_crudegunblade_attack1_blade",
["Crude Gunblade|gunblade_attack2_blade"]="gunblade_crudegunblade_attack2_blade",
["Crude Gunblade|gunblade_attack_blade_onhit"]="gunblade_crudegunblade_attack_blade_onhit",
["Crude Gunblade|gunblade_attack_blade_onhit2"]="gunblade_crudegunblade_attack_blade_onhit2",
["Crude Gunblade|gunblade_shoot1"]="gunblade_crudegunblade_shoot1",
["Cruise Revolver|revolver_equip"]="revolver_cruiserevolver_equip",
["Cruise Revolver|revolver_idle"]="revolver_cruiserevolver_idle",
["Cruise Revolver|revolver_inspect"]="revolver_cruiserevolver_inspect",
["Cruise Revolver|revolver_quickshot"]="revolver_cruiserevolver_quickshot",
["Cruise Revolver|revolver_reload"]="revolver_cruiserevolver_reload",
["Cruise Revolver|revolver_reload_empty"]="revolver_cruiserevolver_reload_empty",
["Cruise Revolver|revolver_shoot1"]="revolver_cruiserevolver_shoot1",
["Cruise Revolver|revolver_sprint"]="revolver_cruiserevolver_sprint",
["Cryo Scythe|scythe_attack1"]="scythe_cryoscythe_attack1",
["Cryo Scythe|scythe_attack2"]="scythe_cryoscythe_attack2",
["Cryo Scythe|scythe_equip"]="scythe_cryoscythe_equip",
["Crystal Daggers|daggers_equip"]="daggers_crystaldaggers_equip",
["Crystal Daggers|daggers_inspect"]="daggers_crystaldaggers_inspect",
["Crystal Daggers|daggers_reload"]="daggers_crystaldaggers_reload",
["Crystal Daggers|daggers_shoot1"]="daggers_crystaldaggers_shoot1",
["Crystal Daggers|daggers_shoot2"]="daggers_crystaldaggers_shoot2",
["Crystal Katana|katana_attack1"]="katana_crystalkatana_attack1",
["Crystal Katana|katana_attack2"]="katana_crystalkatana_attack2",
["Crystal Katana|katana_deflect1"]="katana_crystalkatana_deflect1",
["Crystal Katana|katana_deflect2"]="katana_crystalkatana_deflect2",
["Crystal Katana|katana_deflect3"]="katana_crystalkatana_deflect3",
["Crystal Katana|katana_deflect4"]="katana_crystalkatana_deflect4",
["Crystal Katana|katana_deflect5"]="katana_crystalkatana_deflect5",
["Crystal Katana|katana_deflect_idle"]="katana_crystalkatana_deflect_idle",
["Crystal Katana|katana_equip"]="katana_crystalkatana_equip",
["Crystal Katana|katana_idle"]="katana_crystalkatana_idle",
["Crystal Katana|katana_inspect"]="katana_crystalkatana_inspect",
["Crystal Katana|katana_inspect_rare"]="katana_crystalkatana_inspect_rare",
["Crystal Katana|katana_sprint2"]="katana_crystalkatana_sprint",
["Crystal Scythe|scythe_attack1"]="scythe_crystalscythe_attack1",
["Crystal Scythe|scythe_attack2"]="scythe_crystalscythe_attack2",
["Crystal Scythe|scythe_equip"]="scythe_crystalscythe_equip",
["Crystal Scythe|scythe_idle"]="scythe_crystalscythe_idle",
["Crystal Scythe|scythe_inspect"]="scythe_crystalscythe_inspect",
["Crystal Scythe|scythe_sprint"]="scythe_crystalscythe_sprint",
["Cuddle Bomb|grenade_equip"]="grenade_cuddlebomb_equip",
["Cuddle Bomb|grenade_idle"]="grenade_cuddlebomb_idle",
["Cuddle Bomb|grenade_inspect"]="grenade_cuddlebomb_inspect",
["Cuddle Bomb|grenade_lob_finish"]="grenade_cuddlebomb_lob_finish",
["Cuddle Bomb|grenade_lob_idle"]="grenade_cuddlebomb_lob_idle",
["Cuddle Bomb|grenade_lob_start_pinpull"]="grenade_cuddlebomb_lob_start",
["Cuddle Bomb|grenade_sprint"]="grenade_cuddlebomb_sprint",
["Cuddle Bomb|grenade_throw_finish"]="grenade_cuddlebomb_throw_finish",
["Cuddle Bomb|grenade_throw_idle"]="grenade_cuddlebomb_throw_idle",
["Cuddle Bomb|grenade_throw_start_pinpull"]="grenade_cuddlebomb_throw_start",
["Cursed Daggers|daggers_equip"]="daggers_curseddaggers_equip",
["Cursed Daggers|daggers_reload"]="daggers_curseddaggers_reload",
["Cursed Daggers|daggers_shoot1"]="daggers_curseddaggers_shoot1",
["Cursed Daggers|daggers_shoot2"]="daggers_curseddaggers_shoot2",
["Cutlass|katana_attack1"]="katana_cutlass_attack1",
["Cutlass|katana_attack2"]="katana_cutlass_attack2",
["Cutlass|katana_deflect1"]="katana_cutlass_deflect1",
["Cutlass|katana_deflect2"]="katana_cutlass_deflect2",
["Cutlass|katana_deflect3"]="katana_cutlass_deflect3",
["Cutlass|katana_deflect4"]="katana_cutlass_deflect4",
["Cutlass|katana_deflect5"]="katana_cutlass_deflect5",
["Cutlass|katana_deflect_idle"]="katana_cutlass_deflect_idle",
["Cutlass|katana_equip"]="katana_cutlass_equip",
["Cutlass|katana_idle"]="katana_cutlass_idle",
["Cutlass|katana_inspect"]="katana_cutlass_inspect",
["Cutlass|katana_inspect_rare"]="katana_cutlass_inspect_rare",
["Cutlass|katana_sprint2"]="katana_cutlass_sprint",
["Demon Shorty|shorty_shoot1"]="shorty_demonshorty_shoot1",
["Demon Uzi|uzi_shoot1"]="uzi_demonuzi_shoot1",
["Desert Eagle|revolver_equip"]="revolver_deserteagle_equip",
["Desert Eagle|revolver_idle"]="handgun_idle",
["Desert Eagle|revolver_inspect"]="handgun_inspect",
["Desert Eagle|revolver_quickshot"]="revolver_deserteagle_shoot1",
["Desert Eagle|revolver_reload"]="revolver_deserteagle_reload",
["Desert Eagle|revolver_reload_empty"]="revolver_deserteagle_reload_empty",
["Desert Eagle|revolver_shoot1"]="revolver_deserteagle_shoot1",
["Desert Eagle|revolver_sprint"]="handgun_sprint",
["Disco Ball|grenade_lob_start_pinpull"]="flashbang_discoball_lob_start",
["Disco Ball|grenade_throw_start_pinpull"]="flashbang_discoball_throw_start",
["Dream Bow|bow_charge_release"]="bow_dreambow_charge_release",
["Dream Bow|bow_equip"]="bow_dreambow_equip",
["Dream Bow|bow_shoot1"]="bow_dreambow_shoot1",
["Drum Gun|assaultrifle_equip"]="assaultrifle_tommygun_equip",
["Drum Gun|assaultrifle_idle"]="assaultrifle_tommygun_idle",
["Drum Gun|assaultrifle_inspect"]="assaultrifle_tommygun_inspect",
["Drum Gun|assaultrifle_reload"]="assaultrifle_tommygun_reload",
["Drum Gun|assaultrifle_shoot1"]="assaultrifle_tommygun_shoot1",
["Drum Gun|assaultrifle_sprint"]="assaultrifle_tommygun_sprint",
["Ducky Uzi|uzi_shoot1"]="uzi_duckyuzi_shoot1",
["Dynamite Gun|flaregun_shoot1"]="flaregun_dynamitegun_shoot1",
["Dynamite|grenade_lob_start_pinpull"]="grenade_dynamite_lob_start",
["Dynamite|grenade_throw_start_pinpull"]="grenade_dynamite_throw_start",
["Electro Rifle|burstrifle_reload"]="burstrifle_electrorifle_reload",
["Electro Rifle|burstrifle_shoot1"]="burstrifle_electrorifle_shoot1",
["Electro Uzi|uzi_reload"]="uzi_electrouzi_reload",
["Electro Uzi|uzi_shoot1"]="uzi_electrouzi_shoot1",
["Electropunk Distortion|distortion_inspect"]="distortion_inspect2",
["Electropunk Distortion|distortion_shoot1"]="distortion_electropunkdistortion_shoot1",
["Electropunk Warper|warper_shoot1"]="warper_electropunkwarper_shoot1",
["Emoji Cloud|grenade_lob_start_pinpull"]="grenade_lob_start",
["Emoji Cloud|grenade_throw_start_pinpull"]="grenade_throw_start",
["Energy Shield|riotshield_attack1"]="riotshield_energyshield_attack1",
["Energy Shield|riotshield_attack2"]="riotshield_energyshield_attack2",
["Energy Shield|riotshield_equip"]="riotshield_energyshield_equip",
["Enerkey Pistols|energypistols_equip"]="energypistols_enerkeypistols_equip",
["Enerkey Pistols|energypistols_idle"]="energypistols_enerkeypistols_idle",
["Enerkey Pistols|energypistols_inspect"]="energypistols_enerkeypistols_inspect",
["Enerkey Pistols|energypistols_shoot1"]="energypistols_enerkeypistols_shoot1",
["Enerkey Pistols|energypistols_sprint"]="energypistols_enerkeypistols_sprint",
["Enerkey Rifle|energyrifle_equip"]="energyrifle_enerkeyrifle_equip",
["Enerkey Rifle|energyrifle_idle"]="energyrifle_enerkeyrifle_idle",
["Enerkey Rifle|energyrifle_inspect"]="energyrifle_enerkeyrifle_inspect",
["Enerkey Rifle|energyrifle_shoot1"]="energyrifle_enerkeyrifle_shoot1",
["Enerkey Rifle|energyrifle_sprint"]="energyrifle_enerkeyrifle_sprint",
["Event Horizon|sniper_equip"]="sniper_eventhorizon_equip",
["Event Horizon|sniper_idle"]="sniper_eventhorizon_idle",
["Event Horizon|sniper_inspect"]="sniper_eventhorizon_inspect",
["Event Horizon|sniper_reload"]="sniper_eventhorizon_reload",
["Event Horizon|sniper_reload_empty"]="sniper_eventhorizon_reload_empty",
["Event Horizon|sniper_shoot1"]="sniper_eventhorizon_shoot1",
["Event Horizon|sniper_sprint"]="sniper_eventhorizon_sprint",
["Evil Trident|katana_attack1"]="katana_eviltrident_attack1",
["Evil Trident|katana_attack2"]="katana_eviltrident_attack2",
["Extinguisher|flamethrower_equip"]="flamethrower_extinguisher_equip",
["Extinguisher|flamethrower_idle"]="flamethrower_extinguisher_idle",
["Extinguisher|flamethrower_inspect"]="flamethrower_extinguisher_inspect",
["Eyeball|grenade_lob_start_pinpull"]="grenade_lob_start",
["Eyeball|grenade_throw_start_pinpull"]="grenade_throw_start",
["Eyething Sniper|sniper_shoot1"]="sniper_eyethingsniper_shoot1",
["Festive Buzzsaw|chainsaw_attack1"]="chainsaw_buzzsaw_attack1",
["Festive Buzzsaw|chainsaw_attack2"]="chainsaw_buzzsaw_attack2",
["Festive Buzzsaw|chainsaw_equip"]="chainsaw_buzzsaw_equip",
["Festive Buzzsaw|chainsaw_hold_finish"]="chainsaw_buzzsaw_hold_finish",
["Festive Buzzsaw|chainsaw_hold_loop"]="chainsaw_buzzsaw_hold_loop",
["Festive Buzzsaw|chainsaw_hold_start"]="chainsaw_buzzsaw_hold_start",
["Festive Buzzsaw|chainsaw_idle"]="chainsaw_buzzsaw_idle",
["Festive Buzzsaw|chainsaw_inspect"]="chainsaw_buzzsaw_inspect",
["Festive Buzzsaw|chainsaw_sprint"]="chainsaw_buzzsaw_sprint",
["Fighter Jet|minigun_charge_finish"]="minigun_fighterjet_charge_finish",
["Fighter Jet|minigun_charge_loop"]="minigun_fighterjet_charge_loop",
["Fighter Jet|minigun_charge_start"]="minigun_fighterjet_charge_start",
["Fighter Jet|minigun_equip"]="minigun_fighterjet_equip",
["Fighter Jet|minigun_idle"]="minigun_fighterjet_idle",
["Fighter Jet|minigun_inspect"]="minigun_fighterjet_inspect",
["Fighter Jet|minigun_sprint"]="minigun_fighterjet_sprint",
["Fishing Rod|grappler_equip"]="grappler_fishingrod_equip",
["Fishing Rod|grappler_idle"]="grappler_fishingrod_idle",
["Fishing Rod|grappler_inspect"]="grappler_fishingrod_inspect",
["Fishing Rod|grappler_pull"]="grappler_fishingrod_pull",
["Fishing Rod|grappler_shoot"]="grappler_fishingrod_shoot",
["Fishing Rod|grappler_sprint"]="grappler_fishingrod_sprint",
["Fists of Hurt|fists_attack1"]="fists_fistsofhurt_attack1",
["Fists of Hurt|fists_attack2"]="fists_fistsofhurt_attack2",
["Fists of Hurt|fists_inspect"]="fists_fistsofhurt_inspect",
["Fist|fists_attack1"]="fists_fist_attack1",
["Fist|fists_equip"]="fists_fist_equip",
["Fist|fists_idle"]="fists_fist_idle",
["Fist|fists_inspect"]="fists_fist_inspect",
["Fist|fists_sprint"]="fists_fist_sprint",
["Fizz Bomb|grenade_equip"]="grenade_fizzbomb_equip",
["Fizz Bomb|grenade_idle"]="grenade_fizzbomb_idle",
["Fizz Bomb|grenade_inspect"]="grenade_fizzbomb_inspect",
["Fizz Bomb|grenade_lob_finish"]="grenade_fizzbomb_lob_finish",
["Fizz Bomb|grenade_lob_idle"]="grenade_fizzbomb_throw_idle",
["Fizz Bomb|grenade_lob_start_pinpull"]="grenade_fizzbomb_throw_start",
["Fizz Bomb|grenade_sprint"]="grenade_fizzbomb_sprint",
["Fizz Bomb|grenade_throw_finish"]="grenade_fizzbomb_throw_finish",
["Fizz Bomb|grenade_throw_idle"]="grenade_fizzbomb_throw_idle",
["Fizz Bomb|grenade_throw_start_pinpull"]="grenade_fizzbomb_throw_start",
["Frostbite Bow|bow_charge_release"]="bow_frostbitebow_charge_release",
["Frostbite Bow|bow_equip"]="bow_frostbitebow_equip",
["Frostbite Bow|bow_shoot1"]="bow_frostbitebow_shoot1",
["Frostbite Crossbow|crossbow_equip"]="crossbow_frostbitecrossbow_equip",
["Frostbite Crossbow|crossbow_reload"]="crossbow_frostbitecrossbow_reload",
["Frostbite Crossbow|crossbow_shoot1"]="crossbow_frostbitecrossbow_shoot1",
["Gearnade Launcher|grenadelauncher_equip"]="grenadelauncher_gearnadelauncher_equip",
["Gearnade Launcher|grenadelauncher_inspect"]="grenadelauncher_gearnadelauncher_inspect",
["Gearnade Launcher|grenadelauncher_reload"]="grenadelauncher_gearnadelauncher_reload",
["Gearnade Launcher|grenadelauncher_shoot1"]="grenadelauncher_gearnadelauncher_shoot1",
["Genie Lamp|grappler_equip"]="grappler_genielamp_equip",
["Genie Lamp|grappler_idle"]="grappler_genielamp_idle",
["Genie Lamp|grappler_inspect"]="grappler_genielamp_inspect",
["Genie Lamp|grappler_pull"]="grappler_genielamp_pull",
["Genie Lamp|grappler_shoot"]="grappler_genielamp_shoot",
["Genie Lamp|grappler_sprint"]="grappler_genielamp_sprint",
["Gingerbread Augmented Rifle|assaultrifle_equip"]="assaultrifle_gingerbreadaug_equip",
["Gingerbread Augmented Rifle|assaultrifle_idle"]="assaultrifle_gingerbreadaug_idle",
["Gingerbread Augmented Rifle|assaultrifle_inspect"]="assaultrifle_gingerbreadaug_inspect",
["Gingerbread Augmented Rifle|assaultrifle_reload"]="assaultrifle_gingerbreadaug_reload",
["Gingerbread Augmented Rifle|assaultrifle_shoot1"]="assaultrifle_gingerbreadaug_shoot1",
["Gingerbread Augmented Rifle|assaultrifle_sprint"]="assaultrifle_gingerbreadaug_sprint",
["Gingerbread Handgun|handgun_shoot1"]="handgun_gingerbreadhandgun_shoot1",
["Gingerbread Handgun|handgun_shoot_final"]="handgun_gingerbreadhandgun_shoot_final",
["Gingerbread Sniper|sniper_shoot1"]="sniper_gingerbreadsniper_shoot1",
["Gumball Handgun|handgun_shoot1"]="handgun_gumballhandgun_shoot1",
["Gumball Handgun|handgun_shoot_final"]="handgun_gumballhandgun_shoot_final",
["Gunsaw|gunblade_attack1_blade"]="gunblade_gunsaw_attack1_blade",
["Gunsaw|gunblade_attack2_blade"]="gunblade_gunsaw_attack2_blade",
["Gunsaw|gunblade_attack_blade_onhit"]="gunblade_gunsaw_attack_blade_onhit",
["Gunsaw|gunblade_attack_blade_onhit2"]="gunblade_gunsaw_attack_blade_onhit2",
["Gunsaw|gunblade_equip"]="gunblade_gunsaw_equip",
["Gunsaw|gunblade_equip_blade"]="gunblade_gunsaw_equip_blade",
["Gunsaw|gunblade_idle"]="gunblade_gunsaw_idle",
["Gunsaw|gunblade_idle_blade"]="gunblade_gunsaw_idle_blade",
["Gunsaw|gunblade_inspect"]="gunblade_gunsaw_inspect",
["Gunsaw|gunblade_inspect_blade"]="gunblade_gunsaw_inspect_blade",
["Gunsaw|gunblade_shoot1"]="gunblade_gunsaw_shoot1",
["Gunsaw|gunblade_sprint"]="gunblade_gunsaw_sprint",
["Gunsaw|gunblade_sprint_blade"]="gunblade_gunsaw_sprint_blade",
["Gunsaw|gunblade_to_blade"]="gunblade_gunsaw_to_blade",
["Gunsaw|gunblade_to_gun"]="gunblade_gunsaw_to_gun",
["Gunsaw|gunblade_to_gun2"]="gunblade_gunsaw_to_gun2",
["Hand Gun|handgun_equip"]="handgun_handgun_equip",
["Hand Gun|handgun_idle"]="handgun_handgun_idle",
["Hand Gun|handgun_inspect"]="handgun_handgun_inspect",
["Hand Gun|handgun_reload"]="handgun_handgun_reload",
["Hand Gun|handgun_reload_empty"]="handgun_handgun_reload_empty",
["Hand Gun|handgun_shoot1"]="handgun_handgun_shoot1",
["Hand Gun|handgun_shoot_final"]="handgun_handgun_shoot_final",
["Hand Gun|handgun_sprint"]="handgun_handgun_sprint",
["Handsaws|chainsaw_attack1"]="chainsaw_handsaws_attack1",
["Handsaws|chainsaw_attack2"]="chainsaw_handsaws_attack2",
["Handsaws|chainsaw_equip"]="chainsaw_handsaws_equip",
["Handsaws|chainsaw_hold_finish"]="chainsaw_handsaws_hold_finish",
["Handsaws|chainsaw_hold_loop"]="chainsaw_handsaws_hold_loop",
["Handsaws|chainsaw_hold_start"]="chainsaw_handsaws_hold_start",
["Handsaws|chainsaw_idle"]="chainsaw_handsaws_idle",
["Handsaws|chainsaw_inspect"]="chainsaw_handsaws_inspect",
["Handsaws|chainsaw_sprint"]="chainsaw_handsaws_sprint",
["Harpoon Crossbow|crossbow_equip"]="crossbow_harpooncrossbow_equip",
["Harpoon Crossbow|crossbow_idle"]="crossbow_harpooncrossbow_idle",
["Harpoon Crossbow|crossbow_inspect"]="crossbow_harpooncrossbow_inspect",
["Harpoon Crossbow|crossbow_reload"]="crossbow_harpooncrossbow_reload",
["Harpoon Crossbow|crossbow_shoot1"]="crossbow_harpooncrossbow_shoot1",
["Harpoon Crossbow|crossbow_sprint"]="crossbow_harpooncrossbow_sprint",
["Harp|slingshot_equip"]="slingshot_harp_equip",
["Harp|slingshot_idle"]="slingshot_harp_idle",
["Harp|slingshot_inspect"]="slingshot_harp_inspect",
["Harp|slingshot_shoot1"]="slingshot_harp_shoot1",
["Harp|slingshot_sprint"]="slingshot_harp_sprint",
["Hot Coals|grenade_equip"]="molotov_hotcoals_equip",
["Hot Coals|grenade_lob_finish"]="molotov_hotcoals_lob_finish",
["Hot Coals|grenade_lob_idle"]="molotov_hotcoals_lob_idle",
["Hot Coals|grenade_lob_start"]="molotov_hotcoals_lob_start",
["Hot Coals|grenade_throw_finish"]="molotov_hotcoals_throw_finish",
["Hot Coals|grenade_throw_idle"]="molotov_hotcoals_throw_idle",
["Hot Coals|grenade_throw_start"]="molotov_hotcoals_throw_start",
["Hot Coals|molotov_idle"]="molotov_hotcoals_idle",
["Hotel Bell|warper_equip"]="warper_hotelbell_equip",
["Hotel Bell|warper_idle"]="warper_hotelbell_idle",
["Hotel Bell|warper_inspect"]="warper_hotelbell_inspect",
["Hotel Bell|warper_shoot1"]="warper_hotelbell_shoot1",
["Hotel Bell|warper_sprint"]="warper_hotelbell_sprint",
["Hourglass|grenade_lob_start_pinpull"]="grenade_lob_start",
["Hourglass|grenade_throw_start_pinpull"]="grenade_throw_start",
["Hydro Pistols|energypistols_shoot1"]="energypistols_hydropistols_shoot1",
["Hydro Rifle|energyrifle_shoot1"]="energyrifle_hydrorifle_shoot1",
["Hyper Gunblade|gunblade_attack1_blade"]="gunblade_hypergunblade_attack1_blade",
["Hyper Gunblade|gunblade_attack2_blade"]="gunblade_hypergunblade_attack2_blade",
["Hyper Gunblade|gunblade_attack_blade_onhit"]="gunblade_hypergunblade_attack_blade_onhit",
["Hyper Gunblade|gunblade_attack_blade_onhit2"]="gunblade_hypergunblade_attack_blade_onhit2",
["Hyper Gunblade|gunblade_shoot1"]="gunblade_hypergunblade_shoot1",
["Hyper Shotgun|shotgun_shoot1"]="shotgun_hypershotgun_shoot1",
["Hyper Sniper|sniper_shoot1"]="sniper_hypersniper_shoot1",
["Hyperlaser Guns|energypistols_equip"]="energypistols_hyperlaserguns_equip",
["Hyperlaser Guns|energypistols_shoot1"]="energypistols_hyperlaserguns_shoot1",
["Ice Cream|medkit_equip"]="medkit_icecream_equip",
["Ice Cream|medkit_idle"]="medkit_icecream_idle",
["Ice Cream|medkit_inspect"]="medkit_icecream_inspect",
["Ice Cream|medkit_sprint"]="medkit_icecream_sprint",
["Ice Cream|medkit_use"]="medkit_icecream_use",
["Ice Cream|medkit_use_quick"]="medkit_icecream_use_quick",
["Jingle Grenade|grenade_equip"]="grenade_jinglegrenade_equip",
["Jingle Grenade|grenade_inspect"]="grenade_jinglegrenade_inspect",
["Jingle Grenade|grenade_lob_finish"]="grenade_jinglegrenade_lob_finish",
["Jingle Grenade|grenade_lob_start_pinpull"]="grenade_jinglegrenade_lob_start",
["Jingle Grenade|grenade_throw_finish"]="grenade_jinglegrenade_throw_finish",
["Jingle Grenade|grenade_throw_start_pinpull"]="grenade_jinglegrenade_throw_start",
["Karambat|knife_attack1"]="knife_karambat_attack1",
["Karambat|knife_attack2"]="knife_karambat_attack2",
["Karambat|knife_equip"]="knife_karambat_equip",
["Karambat|knife_heavyattack1"]="knife_karambat_heavyattack1",
["Karambat|knife_idle"]="knife_karambit_idle",
["Karambat|knife_inspect"]="knife_karambit_inspect",
["Karambat|knife_inspect_rare"]="knife_karambit_inspect_rare",
["Karambat|knife_sprint"]="knife_karambit_sprint",
["Karambit|knife_attack1"]="knife_karambit_attack1",
["Karambit|knife_attack2"]="knife_karambit_attack2",
["Karambit|knife_equip"]="knife_karambit_equip",
["Karambit|knife_heavyattack1"]="knife_karambit_heavyattack1",
["Karambit|knife_idle"]="knife_karambit_idle",
["Karambit|knife_inspect"]="knife_karambit_inspect",
["Karambit|knife_inspect_rare"]="knife_karambit_inspect_rare",
["Karambit|knife_sprint"]="knife_karambit_sprint",
["Ketchup Gun|paintballgun_shoot1"]="paintballgun_ketchupgun_shoot1",
["Key Bow|bow_charge"]="bow_keybow_charge",
["Key Bow|bow_charge_loop"]="bow_keybow_charge_loop",
["Key Bow|bow_charge_release"]="bow_keybow_charge_release",
["Key Bow|bow_equip"]="bow_keybow_equip",
["Key Bow|bow_idle"]="bow_keybow_idle",
["Key Bow|bow_inspect"]="bow_keybow_inspect",
["Key Bow|bow_reload"]="bow_keybow_reload",
["Key Bow|bow_shoot1"]="bow_keybow_shoot1",
["Key Bow|bow_sprint"]="bow_keybow_sprint",
["Key Spray|spray_equip"]="spray_keyspray_equip",
["Key Spray|spray_idle"]="spray_keyspray_idle",
["Key Spray|spray_inspect"]="spray_keyspray_inspect",
["Key Spray|spray_reload"]="spray_keyspray_reload",
["Key Spray|spray_reload_empty"]="spray_keyspray_reload_empty",
["Key Spray|spray_shoot1"]="spray_keyspray_shoot1",
["Key Spray|spray_shoot_final"]="spray_keyspray_shoot_final",
["Key Spray|spray_sprint"]="spray_keyspray_sprint",
["Keyblade|gunblade_attack1_blade"]="gunblade_keyblade_attack1_blade",
["Keyblade|gunblade_attack2_blade"]="gunblade_keyblade_attack2_blade",
["Keyblade|gunblade_attack_blade_onhit"]="gunblade_keyblade_attack_blade_onhit",
["Keyblade|gunblade_attack_blade_onhit2"]="gunblade_keyblade_attack_blade_onhit2",
["Keyblade|gunblade_equip"]="gunblade_keyblade_equip",
["Keyblade|gunblade_equip_blade"]="gunblade_keyblade_equip_blade",
["Keyblade|gunblade_idle"]="gunblade_keyblade_idle",
["Keyblade|gunblade_idle_blade"]="gunblade_keyblade_idle_blade",
["Keyblade|gunblade_inspect"]="gunblade_keyblade_inspect",
["Keyblade|gunblade_inspect_blade"]="gunblade_keyblade_inspect_blade",
["Keyblade|gunblade_shoot1"]="gunblade_keyblade_shoot1",
["Keyblade|gunblade_sprint"]="gunblade_keyblade_sprint",
["Keyblade|gunblade_sprint_blade"]="gunblade_keyblade_sprint_blade",
["Keyblade|gunblade_to_blade"]="gunblade_keyblade_to_blade",
["Keyblade|gunblade_to_gun"]="gunblade_keyblade_to_gun",
["Keyblade|gunblade_to_gun2"]="gunblade_keyblade_to_gun2",
["Keylisong|knife_attack1"]="knife_keylisong_attack1",
["Keylisong|knife_attack2"]="knife_keylisong_attack2",
["Keylisong|knife_equip"]="knife_keylisong_equip",
["Keylisong|knife_heavyattack1"]="knife_keylisong_heavyattack1",
["Keylisong|knife_idle"]="knife_balisong_idle",
["Keylisong|knife_inspect"]="knife_keylisong_inspect",
["Keylisong|knife_inspect_rare"]="knife_balisong_inspect_rare",
["Keylisong|knife_sprint"]="knife_balisong_sprint",
["Keynade|grenade_equip"]="grenade_keynade_equip",
["Keynade|grenade_idle"]="grenade_keynade_idle",
["Keynade|grenade_inspect"]="grenade_keynade_inspect",
["Keynade|grenade_lob_finish"]="grenade_keynade_lob_finish",
["Keynade|grenade_lob_idle"]="grenade_keynade_throw_idle",
["Keynade|grenade_lob_start_pinpull"]="grenade_keynade_throw_start_pinpull",
["Keynade|grenade_sprint"]="grenade_keynade_sprint",
["Keynade|grenade_throw_finish"]="grenade_keynade_throw_finish",
["Keynade|grenade_throw_idle"]="grenade_keynade_throw_idle",
["Keynade|grenade_throw_start_pinpull"]="grenade_keynade_throw_start_pinpull",
["Keynais|daggers_equip"]="daggers_keynais_equip",
["Keynais|daggers_idle"]="daggers_keynais_idle",
["Keynais|daggers_inspect"]="daggers_keynais_inspect",
["Keynais|daggers_reload"]="daggers_keynais_reload",
["Keynais|daggers_shoot1"]="daggers_keynais_shoot1",
["Keynais|daggers_shoot2"]="daggers_keynais_shoot2",
["Keynais|daggers_sprint"]="daggers_keynais_sprint",
["Keyper|sniper_equip"]="sniper_keyper_equip",
["Keyper|sniper_shoot1"]="sniper_keyper_shoot1",
["Keyrambit|knife_attack1"]="knife_keyrambit_attack1",
["Keyrambit|knife_attack2"]="knife_keyrambit_attack2",
["Keyrambit|knife_equip"]="knife_keyrambit_equip",
["Keyrambit|knife_heavyattack1"]="knife_keyrambit_heavyattack1",
["Keyrambit|knife_idle"]="knife_karambit_idle",
["Keyrambit|knife_inspect"]="knife_karambit_inspect",
["Keyrambit|knife_inspect_rare"]="knife_karambit_inspect_rare",
["Keyrambit|knife_sprint"]="knife_karambit_sprint",
["Keyshot|slingshot_equip"]="slingshot_keyshot_equip",
["Keyshot|slingshot_idle"]="slingshot_keyshot_idle",
["Keyshot|slingshot_inspect"]="slingshot_keyshot_inspect",
["Keyshot|slingshot_shoot1"]="slingshot_keyshot_shoot1",
["Keyshot|slingshot_sprint"]="slingshot_keyshot_sprint",
["Keyst Rifle|burstrifle_equip"]="burstrifle_keystrifle_equip",
["Keyst Rifle|burstrifle_idle"]="burstrifle_keystrifle_idle",
["Keyst Rifle|burstrifle_inspect"]="burstrifle_keystrifle_inspect",
["Keyst Rifle|burstrifle_reload"]="burstrifle_keystrifle_reload",
["Keyst Rifle|burstrifle_shoot1"]="burstrifle_keystrifle_shoot1",
["Keyst Rifle|burstrifle_sprint"]="burstrifle_keystrifle_sprint",
["Keytana|katana_attack1"]="katana_keytana_attack1",
["Keytana|katana_attack2"]="katana_keytana_attack2",
["Keytana|katana_deflect1"]="katana_keytana_deflect1",
["Keytana|katana_deflect2"]="katana_keytana_deflect2",
["Keytana|katana_deflect3"]="katana_keytana_deflect3",
["Keytana|katana_deflect4"]="katana_keytana_deflect1",
["Keytana|katana_deflect5"]="katana_keytana_deflect2",
["Keytana|katana_deflect_idle"]="katana_keytana_deflect_idle",
["Keytana|katana_equip"]="katana_keytana_equip",
["Keytana|katana_idle"]="katana_keytana_idle",
["Keytana|katana_inspect"]="katana_keytana_inspect",
["Keytana|katana_inspect_rare"]="katana_keytana_inspect_rare",
["Keytana|katana_sprint2"]="katana_keytana_sprint",
["Keythe|scythe_attack1"]="scythe_keythe_attack1",
["Keythe|scythe_attack2"]="scythe_keythe_attack2",
["Keythe|scythe_equip"]="scythe_keythe_equip",
["Keythrower|flamethrower_equip"]="flamethrower_keythrower_equip",
["Keythrower|flamethrower_idle"]="flamethrower_keythrower_idle",
["Keythrower|flamethrower_inspect"]="flamethrower_keythrower_inspect",
["Keyttle Axe|battleaxe_attack1"]="battleaxe_keyttleaxe_attack1",
["Keyttle Axe|battleaxe_attack2"]="battleaxe_keyttleaxe_attack2",
["Keyttle Axe|battleaxe_equip"]="battleaxe_keyttleaxe_equip",
["Keyttle Axe|battleaxe_idle"]="battleaxe_keyttleaxe_idle",
["Keyttle Axe|battleaxe_inspect"]="battleaxe_keyttleaxe_inspect",
["Keyttle Axe|battleaxe_spinattack"]="battleaxe_keyttleaxe_spinattack",
["Keyttle Axe|battleaxe_sprint"]="battleaxe_keyttleaxe_sprint",
["Keyvolver|revolver_equip"]="revolver_keyvolver_equip",
["Keyvolver|revolver_idle"]="revolver_keyvolver_idle",
["Keyvolver|revolver_inspect"]="revolver_keyvolver_inspect",
["Keyvolver|revolver_quickshot"]="revolver_keyvolver_quickshot",
["Keyvolver|revolver_reload"]="revolver_keyvolver_reload",
["Keyvolver|revolver_reload_empty"]="revolver_keyvolver_reload_empty",
["Keyvolver|revolver_shoot1"]="revolver_keyvolver_shoot1",
["Keyvolver|revolver_sprint"]="revolver_keyvolver_sprint",
["Keyzi|uzi_equip"]="uzi_keyzi_equip",
["Keyzi|uzi_idle"]="uzi_keyzi_idle",
["Keyzi|uzi_inspect"]="uzi_keyzi_inspect",
["Keyzi|uzi_reload"]="uzi_keyzi_reload",
["Keyzi|uzi_shoot1"]="uzi_keyzi_shoot1",
["Keyzi|uzi_sprint"]="uzi_keyzi_sprint",
["Kraken Sniper|sniper_equip"]="sniper_krakensniper_equip",
["Kraken Sniper|sniper_idle"]="sniper_krakensniper_idle",
["Kraken Sniper|sniper_inspect"]="sniper_krakensniper_inspect",
["Kraken Sniper|sniper_reload"]="sniper_krakensniper_reload",
["Kraken Sniper|sniper_reload_empty"]="sniper_krakensniper_reload_empty",
["Kraken Sniper|sniper_shoot1"]="sniper_krakensniper_shoot1",
["Kraken Sniper|sniper_sprint"]="sniper_krakensniper_sprint",
["Laptop|medkit_equip"]="medkit_laptop_equip",
["Laptop|medkit_idle"]="medkit_laptop_idle",
["Laptop|medkit_inspect"]="medkit_laptop_inspect",
["Laptop|medkit_sprint"]="medkit_laptop_sprint",
["Laptop|medkit_use"]="medkit_laptop_use",
["Laptop|medkit_use_quick"]="medkit_laptop_use_quick",
["Lasso|grappler_equip"]="grappler_lasso_equip",
["Lasso|grappler_idle"]="grappler_lasso_idle",
["Lasso|grappler_inspect"]="grappler_lasso_inspect",
["Lasso|grappler_pull"]="grappler_lasso_pull",
["Lasso|grappler_shoot"]="grappler_lasso_shoot",
["Lasso|grappler_sprint"]="grappler_lasso_sprint",
["Lava Lamp|molotov_idle"]="molotov_lavalamp_idle",
["Lemonade Gun|paintballgun_shoot1"]="paintballgun_lemonadegun_shoot1",
["Lifeguard Grappler|grappler_inspect"]="grappler_inspect2",
["Lifeguard Satchel|satchel_detonate"]="satchel_lifeguardsatchel_detonate",
["Lifeguard Whistle|warhorn_equip"]="warhorn_lifeguardwhistle_equip",
["Lifeguard Whistle|warhorn_idle"]="warhorn_lifeguardwhistle_idle",
["Lifeguard Whistle|warhorn_inspect"]="warhorn_lifeguardwhistle_inspect",
["Lifeguard Whistle|warhorn_sprint"]="warhorn_lifeguardwhistle_sprint",
["Lifeguard Whistle|warhorn_use"]="warhorn_lifeguardwhistle_use",
["Light Fifty|sniper_equip"]="sniper_lightfifty_equip",
["Light Fifty|sniper_idle"]="sniper_lightfifty_idle",
["Light Fifty|sniper_inspect"]="sniper_lightfifty_inspect",
["Light Fifty|sniper_reload"]="sniper_lightfifty_reload",
["Light Fifty|sniper_reload_empty"]="sniper_lightfifty_reload_empty",
["Light Fifty|sniper_shoot1"]="sniper_lightfifty_shoot1",
["Light Fifty|sniper_sprint"]="sniper_lightfifty_sprint",
["Lightning Bolt|katana_attack1"]="katana_lightningbolt_attack1",
["Lightning Bolt|katana_attack2"]="katana_lightningbolt_attack2",
["Lightning Bolt|katana_deflect_idle"]="katana_lightningbolt_deflect_idle",
["Lightning Bolt|katana_equip"]="katana_lightningbolt_equip",
["Lightning Bolt|katana_inspect_rare"]="katana_lightningbolt_inspect_rare",
["Linked Sword|katana_attack1"]="katana_linkedsword_attack1",
["Linked Sword|katana_attack2"]="katana_linkedsword_attack2",
["Linked Sword|katana_deflect_idle"]="katana_linkedsword_deflect_idle",
["Linked Sword|katana_equip"]="katana_linkedsword_equip",
["Linked Sword|katana_inspect"]="katana_linkedsword_inspect",
["Linked Sword|katana_inspect_rare"]="katana_linkedsword_inspect_rare",
["Machete|knife_attack1"]="knife_machete_attack1",
["Machete|knife_attack2"]="knife_machete_attack2",
["Machete|knife_equip"]="knife_machete_equip",
["Machete|knife_heavyattack1"]="knife_machete_heavyattack1",
["Machete|knife_idle"]="knife_machete_idle",
["Machete|knife_inspect"]="knife_machete_inspect",
["Machete|knife_inspect_rare"]="knife_machete_inspect",
["Machete|knife_sprint"]="knife_machete_sprint",
["Magma Distortion|distortion_inspect"]="distortion_inspect2",
["Mammoth Horn|warhorn_use"]="warhorn_mammothhorn_use",
["Medkitty|medkit_equip"]="medkit_medkitty_equip",
["Medkitty|medkit_idle"]="medkit_medkitty_idle",
["Medkitty|medkit_inspect"]="medkit_medkitty_inspect",
["Medkitty|medkit_sprint"]="medkit_medkitty_sprint",
["Medkitty|medkit_use"]="medkit_medkitty_use",
["Medkitty|medkit_use_quick"]="medkit_medkitty_use_quick",
["Mega Drill|chainsaw_attack1"]="chainsaw_megadrill_attack1",
["Mega Drill|chainsaw_attack2"]="chainsaw_megadrill_attack2",
["Mega Drill|chainsaw_equip"]="chainsaw_megadrill_equip",
["Mega Drill|chainsaw_hold_finish"]="chainsaw_megadrill_hold_finish",
["Mega Drill|chainsaw_hold_loop"]="chainsaw_megadrill_hold_loop",
["Mega Drill|chainsaw_hold_start"]="chainsaw_megadrill_hold_start",
["Mega Drill|chainsaw_idle"]="chainsaw_megadrill_idle",
["Mega Drill|chainsaw_inspect"]="chainsaw_megadrill_inspect",
["Mega Drill|chainsaw_sprint"]="chainsaw_megadrill_sprint",
["Megaphone|warhorn_use"]="warhorn_megaphone_use",
["Milk & Cookies|medkit_equip"]="medkit_milkcookies_equip",
["Milk & Cookies|medkit_idle"]="medkit_milkcookies_idle",
["Milk & Cookies|medkit_inspect"]="medkit_milkcookies_inspect",
["Milk & Cookies|medkit_sprint"]="medkit_milkcookies_sprint",
["Milk & Cookies|medkit_use"]="medkit_milkcookies_use",
["Milk & Cookies|medkit_use_quick"]="medkit_milkcookies_use_quick",
["Mimic Axe|battleaxe_attack1"]="battleaxe_mimicaxe_attack1",
["Mimic Axe|battleaxe_attack2"]="battleaxe_mimicaxe_attack2",
["Mimic Axe|battleaxe_spinattack"]="battleaxe_mimicaxe_spinattack",
["Money Gun|uzi_equip"]="uzi_moneygun_equip",
["Money Gun|uzi_idle"]="uzi_moneygun_idle",
["Money Gun|uzi_inspect"]="uzi_moneygun_inspect",
["Money Gun|uzi_reload"]="uzi_moneygun_reload",
["Money Gun|uzi_shoot1"]="uzi_moneygun_shoot1",
["Money Gun|uzi_sprint"]="uzi_moneygun_sprint",
["Nail Gun|spray_reload_empty"]="spray_nailgun_reload_empty",
["Nail Gun|spray_shoot1"]="spray_nailgun_shoot1",
["Nail Gun|spray_shoot_final"]="spray_nailgun_shoot_final",
["Nordic Axe|battleaxe_attack1"]="battleaxe_nordicaxe_attack1",
["Nordic Axe|battleaxe_attack2"]="battleaxe_nordicaxe_attack2",
["Nordic Axe|battleaxe_spinattack"]="battleaxe_nordicaxe_spinattack",
["Paintballoon Gun|paintballgun_reload"]="paintballgun_paintballoongun_reload",
["Paintballoon Gun|paintballgun_shoot1"]="paintballgun_paintballoongun_shoot1",
["Palm Bow|bow_charge_release"]="bow_palmbow_charge_release",
["Palm Bow|bow_equip"]="bow_palmbow_equip",
["Palm Bow|bow_shoot1"]="bow_palmbow_shoot1",
["Palm Scythe|scythe_attack1"]="scythe_palmscythe_attack1",
["Palm Scythe|scythe_attack2"]="scythe_palmscythe_attack2",
["Palm Scythe|scythe_equip"]="scythe_palmscythe_equip",
["Palm Scythe|scythe_idle"]="scythe_palmscythe_idle",
["Palm Scythe|scythe_inspect"]="scythe_palmscythe_inspect",
["Palm Scythe|scythe_sprint"]="scythe_palmscythe_sprint",
["Palmshot|slingshot_shoot1"]="slingshot_palmshot_shoot1",
["Paper Planes|daggers_reload"]="daggers_paperplanes_reload",
["Pearl Exogun|exogun_reload"]="exogun_pearlexogun_reload",
["Pearl Exogun|exogun_shoot1"]="exogun_pearlexogun_shoot1",
["Pearl Rifle|assaultrifle_shoot1"]="assaultrifle_pearlrifle_shoot1",
["Pencil|knife_attack1"]="knife_pencil_attack1",
["Pencil|knife_attack2"]="knife_pencil_attack2",
["Pencil|knife_equip"]="knife_pencil_equip",
["Pencil|knife_heavyattack1"]="knife_pencil_heavyattack1",
["Pencil|knife_idle"]="knife_pencil_idle",
["Pencil|knife_inspect"]="knife_pencil_inspect",
["Pencil|knife_inspect_rare"]="knife_pencil_inspect",
["Pencil|knife_sprint"]="knife_pencil_sprint",
["Peppergun|revolver_equip"]="revolver_peppergun_equip",
["Peppergun|revolver_idle"]="revolver_peppergun_idle",
["Peppergun|revolver_inspect"]="revolver_peppergun_inspect",
["Peppergun|revolver_quickshot"]="revolver_peppergun_quickshot",
["Peppergun|revolver_reload"]="revolver_peppergun_reload",
["Peppergun|revolver_reload_empty"]="revolver_peppergun_reload_empty",
["Peppergun|revolver_shoot1"]="revolver_peppergun_shoot1",
["Peppergun|revolver_sprint"]="revolver_peppergun_sprint",
["Peppermint Sheriff|revolver_equip"]="revolver_peppermintsheriff_equip",
["Peppermint Sheriff|revolver_idle"]="revolver_peppermintsheriff_idle",
["Peppermint Sheriff|revolver_inspect"]="revolver_peppermintsheriff_inspect",
["Peppermint Sheriff|revolver_quickshot"]="revolver_peppermintsheriff_quickshot",
["Peppermint Sheriff|revolver_reload"]="revolver_peppermintsheriff_reload",
["Peppermint Sheriff|revolver_reload_empty"]="revolver_peppermintsheriff_reload_empty",
["Peppermint Sheriff|revolver_shoot1"]="revolver_peppermintsheriff_shoot1",
["Peppermint Sheriff|revolver_sprint"]="revolver_peppermintsheriff_sprint",
["Permasand|permafrost_inspect"]="permafrost_permasand_inspect",
["Permasand|permafrost_reload"]="permafrost_permasand_reload",
["Permasand|permafrost_shoot1"]="permafrost_permasand_shoot1",
["Permasand|permafrost_throw"]="permafrost_permasand_throw",
["Pine Burst|burstrifle_shoot1"]="burstrifle_pineburst_shoot1",
["Pine Spray|spray_shoot1"]="spray_pinespray_shoot1",
["Pine Spray|spray_shoot_final"]="spray_pinespray_shoot_final",
["Pine Uzi|uzi_shoot1"]="uzi_pineuzi_shoot1",
["Pirate Hook|fists_attack1"]="fists_piratehook_attack1",
["Pirate Hook|fists_attack2"]="fists_piratehook_attack2",
["Pirate Hook|fists_equip"]="fists_piratehook_equip",
["Pirate Hook|fists_idle"]="fists_piratehook_idle",
["Pirate Hook|fists_inspect"]="fists_piratehook_inspect",
["Pirate Hook|fists_sprint"]="fists_piratehook_sprint",
["Pixel Burst|burstrifle_equip"]="burstrifle_pixelburst_equip",
["Pixel Burst|burstrifle_idle"]="burstrifle_pixelburst_idle",
["Pixel Burst|burstrifle_inspect"]="burstrifle_pixelburst_inspect",
["Pixel Burst|burstrifle_reload"]="burstrifle_pixelburst_reload",
["Pixel Burst|burstrifle_shoot1"]="burstrifle_pixelburst_shoot1",
["Pixel Burst|burstrifle_sprint"]="burstrifle_pixelburst_sprint",
["Pixel Crossbow|crossbow_equip"]="crossbow_pixelcrossbow_equip",
["Pixel Crossbow|crossbow_idle"]="crossbow_pixelcrossbow_idle",
["Pixel Crossbow|crossbow_inspect"]="crossbow_pixelcrossbow_inspect",
["Pixel Crossbow|crossbow_reload"]="crossbow_pixelcrossbow_reload",
["Pixel Crossbow|crossbow_shoot1"]="crossbow_pixelcrossbow_shoot1",
["Pixel Crossbow|crossbow_sprint"]="crossbow_pixelcrossbow_sprint",
["Pixel Flamethrower|flamethrower_equip"]="flamethrower_pixelflamethrower_equip",
["Pixel Flamethrower|flamethrower_idle"]="flamethrower_pixelflamethrower_idle",
["Pixel Flamethrower|flamethrower_inspect"]="flamethrower_pixelflamethrower_inspect",
["Pixel Flashbang|grenade_equip"]="grenade_pixelgrenade_equip",
["Pixel Flashbang|grenade_idle"]="grenade_pixelgrenade_idle",
["Pixel Flashbang|grenade_inspect"]="grenade_pixelgrenade_inspect",
["Pixel Flashbang|grenade_lob_finish"]="grenade_pixelgrenade_lob_finish",
["Pixel Flashbang|grenade_lob_idle"]="grenade_pixelgrenade_lob_idle",
["Pixel Flashbang|grenade_lob_start_pinpull"]="grenade_pixelgrenade_lob_start_pinpull",
["Pixel Flashbang|grenade_sprint"]="grenade_pixelgrenade_sprint",
["Pixel Flashbang|grenade_throw_finish"]="grenade_pixelgrenade_throw_finish",
["Pixel Flashbang|grenade_throw_idle"]="grenade_pixelgrenade_throw_idle",
["Pixel Flashbang|grenade_throw_start_pinpull"]="grenade_pixelgrenade_throw_start_pinpull",
["Pixel Handgun|handgun_equip"]="handgun_pixelhandgun_equip",
["Pixel Handgun|handgun_idle"]="handgun_pixelhandgun_idle",
["Pixel Handgun|handgun_inspect"]="handgun_pixelhandgun_inspect",
["Pixel Handgun|handgun_reload"]="handgun_pixelhandgun_reload",
["Pixel Handgun|handgun_reload_empty"]="handgun_pixelhandgun_reload_empty",
["Pixel Handgun|handgun_shoot1"]="handgun_pixelhandgun_shoot1",
["Pixel Handgun|handgun_shoot_final"]="handgun_pixelhandgun_shoot_final",
["Pixel Handgun|handgun_sprint"]="handgun_pixelhandgun_sprint",
["Pixel Katana|katana_attack1"]="katana_pixelkatana_attack1",
["Pixel Katana|katana_attack2"]="katana_pixelkatana_attack2",
["Pixel Katana|katana_deflect_idle"]="katana_pixelkatana_deflect_idle",
["Pixel Katana|katana_equip"]="katana_pixelkatana_equip",
["Pixel Katana|katana_idle"]="katana_pixelkatana_idle",
["Pixel Katana|katana_inspect"]="katana_pixelkatana_inspect",
["Pixel Katana|katana_inspect_rare"]="katana_pixelkatana_inspect_rare",
["Pixel Katana|katana_sprint2"]="katana_pixelkatana_sprint",
["Pixel Minigun|minigun_charge_finish"]="minigun_pixelminigun_charge_finish",
["Pixel Minigun|minigun_charge_loop"]="minigun_pixelminigun_charge_loop",
["Pixel Minigun|minigun_charge_start"]="minigun_pixelminigun_charge_start",
["Pixel Minigun|minigun_equip"]="minigun_pixelminigun_equip",
["Pixel Minigun|minigun_idle"]="minigun_pixelminigun_idle",
["Pixel Minigun|minigun_inspect"]="minigun_pixelminigun_inspect",
["Pixel Minigun|minigun_sprint"]="minigun_pixelminigun_sprint",
["Pixel Sniper|sniper_equip"]="sniper_pixelsniper_equip",
["Pixel Sniper|sniper_idle"]="sniper_pixelsniper_idle",
["Pixel Sniper|sniper_inspect"]="sniper_pixelsniper_inspect",
["Pixel Sniper|sniper_reload"]="sniper_pixelsniper_reload",
["Pixel Sniper|sniper_reload_empty"]="sniper_pixelsniper_reload_empty",
["Pixel Sniper|sniper_shoot1"]="sniper_pixelsniper_shoot1",
["Pixel Sniper|sniper_sprint"]="sniper_pixelsniper_sprint",
["Pizza Box|grenade_idle"]="satchel_pizzabox_idle",
["Pizza Box|grenade_inspect"]="satchel_pizzabox_inspect",
["Pizza Box|grenade_lob_finish"]="satchel_pizzabox_throw_finish",
["Pizza Box|grenade_lob_idle"]="satchel_pizzabox_throw_idle",
["Pizza Box|grenade_lob_start"]="satchel_pizzabox_throw_start",
["Pizza Box|grenade_sprint"]="satchel_pizzabox_sprint",
["Pizza Box|grenade_throw_finish"]="satchel_pizzabox_throw_finish",
["Pizza Box|grenade_throw_idle"]="satchel_pizzabox_throw_idle",
["Pizza Box|grenade_throw_start"]="satchel_pizzabox_throw_start",
["Pizza Box|satchel_detonate"]="satchel_pizzabox_detonate",
["Pizza Box|satchel_equip"]="satchel_pizzabox_equip",
["Plasma Distortion|distortion_inspect"]="distortion_inspect2",
["Plasma Wildcat|wildcat_state1_shoot1"]="wildcat_plasmawildcat_state1_shoot1",
["Plasma Wildcat|wildcat_state2_shoot1"]="wildcat_plasmawildcat_state2_shoot1",
["Pocket Volcano|flaregun_equip"]="flaregun_pocketvolcano_equip",
["Pocket Volcano|flaregun_equip_empty"]="flaregun_pocketvolcano_equip",
["Pocket Volcano|flaregun_idle"]="flaregun_pocketvolcano_idle",
["Pocket Volcano|flaregun_idle_empty"]="flaregun_pocketvolcano_idle",
["Pocket Volcano|flaregun_inspect"]="flaregun_pocketvolcano_inspect",
["Pocket Volcano|flaregun_inspect_empty"]="flaregun_pocketvolcano_inspect",
["Pocket Volcano|flaregun_reload"]="flaregun_pocketvolcano_reload",
["Pocket Volcano|flaregun_shoot1"]="flaregun_pocketvolcano_shoot1",
["Pocket Volcano|flaregun_sprint"]="flaregun_pocketvolcano_sprint",
["Pocket Volcano|flaregun_sprint_empty"]="flaregun_pocketvolcano_sprint",
["Potion Satchel|satchel_detonate"]="satchel_potionsatchel_detonate",
["Pumpkin Handgun|handgun_shoot1"]="handgun_pumpkinhandgun_shoot1",
["Pumpkin Handgun|handgun_shoot_final"]="handgun_pumpkinhandgun_shoot_final",
["RPKEY|rpg_equip"]="rpg_rpkey_equip",
["Raven Bow|bow_equip"]="bow_ravenbow_equip",
["Repulsor|exogun_equip"]="exogun_repulsor_equip",
["Repulsor|exogun_idle"]="exogun_repulsor_idle",
["Repulsor|exogun_inspect"]="exogun_repulsor_inspect",
["Repulsor|exogun_reload"]="exogun_repulsor_reload",
["Repulsor|exogun_shoot1"]="exogun_repulsor_shoot1",
["Repulsor|exogun_sprint"]="exogun_repulsor_sprint",
["Riptide Katana|katana_attack1"]="katana_riptidekatana_attack1",
["Riptide Katana|katana_attack2"]="katana_riptidekatana_attack2",
["Riptide Katana|katana_deflect1"]="katana_riptidekatana_deflect1",
["Riptide Katana|katana_deflect2"]="katana_riptidekatana_deflect2",
["Riptide Katana|katana_deflect3"]="katana_riptidekatana_deflect3",
["Riptide Katana|katana_deflect4"]="katana_riptidekatana_deflect4",
["Riptide Katana|katana_deflect5"]="katana_riptidekatana_deflect5",
["Riptide Katana|katana_deflect_idle"]="katana_riptidekatana_deflect_idle",
["Riptide Katana|katana_equip"]="katana_riptidekatana_equip",
["Riptide Katana|katana_idle"]="katana_riptidekatana_idle",
["Riptide Katana|katana_inspect"]="katana_riptidekatana_inspect",
["Riptide Katana|katana_inspect_rare"]="katana_riptidekatana_inspect_rare",
["Riptide Katana|katana_sprint2"]="katana_riptidekatana_sprint",
["Rocket Launcher|rpg_equip"]="rpg_rocketlauncher_equip",
["Rocket Launcher|rpg_idle"]="rpg_rocketlauncher_idle",
["Rocket Launcher|rpg_inspect"]="rpg_rocketlauncher_inspect",
["Rocket Launcher|rpg_inspect_rare"]="rpg_rocketlauncher_inspect",
["Rocket Launcher|rpg_reload"]="rpg_rocketlauncher_reload",
["Rocket Launcher|rpg_shoot1"]="rpg_rocketlauncher_shoot1",
["Rocket Launcher|rpg_sprint"]="rpg_rocketlauncher_sprint",
["Saber|katana_attack1"]="katana_saber_attack1",
["Saber|katana_attack2"]="katana_saber_attack2",
["Saber|katana_deflect_idle"]="katana_saber_deflect_idle",
["Saber|katana_equip"]="katana_saber_equip",
["Saber|katana_inspect"]="katana_saber_inspect",
["Saber|katana_inspect_rare"]="katana_saber_inspect_rare",
["Sakura Scythe|scythe_attack1"]="scythe_sakurascythe_attack1",
["Sakura Scythe|scythe_attack2"]="scythe_sakurascythe_attack2",
["Sand Bullpup Burst|burstrifle_equip"]="burstrifle_famas_equip",
["Sand Bullpup Burst|burstrifle_idle"]="burstrifle_famas_idle",
["Sand Bullpup Burst|burstrifle_inspect"]="burstrifle_sandfamas_inspect",
["Sand Bullpup Burst|burstrifle_reload"]="burstrifle_sandfamas_reload",
["Sand Bullpup Burst|burstrifle_shoot1"]="burstrifle_sandfamas_shoot1",
["Sand Bullpup Burst|burstrifle_sprint"]="burstrifle_famas_sprint",
["Sandgun|handgun_equip"]="handgun_sandgun_equip",
["Sandgun|handgun_inspect"]="handgun_sandgun_inspect",
["Sandgun|handgun_reload"]="handgun_sandgun_reload",
["Sandgun|handgun_reload_empty"]="handgun_sandgun_reload_empty",
["Sandgun|handgun_shoot1"]="handgun_sandgun_shoot1",
["Sandgun|handgun_shoot_final"]="handgun_sandgun_shoot_final",
["Sandwich|medkit_equip"]="medkit_sandwich_equip",
["Sandwich|medkit_idle"]="medkit_sandwich_idle",
["Sandwich|medkit_inspect"]="medkit_sandwich_inspect",
["Sandwich|medkit_sprint"]="medkit_sandwich_sprint",
["Sandwich|medkit_use"]="medkit_sandwich_use",
["Sandwich|medkit_use_quick"]="medkit_sandwich_use_quick",
["Shadow Wildcat|wildcat_state1_equip"]="wildcat_shadowwildcat_state1_equip",
["Shadow Wildcat|wildcat_state1_idle"]="wildcat_shadowwildcat_state1_idle",
["Shadow Wildcat|wildcat_state1_inspect"]="wildcat_shadowwildcat_state1_inspect",
["Shadow Wildcat|wildcat_state1_reload"]="wildcat_shadowwildcat_state1_reload",
["Shadow Wildcat|wildcat_state1_shoot1"]="wildcat_shadowwildcat_state1_shoot1",
["Shadow Wildcat|wildcat_state1_sprint"]="wildcat_shadowwildcat_state1_sprint",
["Shadow Wildcat|wildcat_state2_equip"]="wildcat_shadowwildcat_state2_equip",
["Shadow Wildcat|wildcat_state2_idle"]="wildcat_shadowwildcat_state2_idle",
["Shadow Wildcat|wildcat_state2_inspect"]="wildcat_shadowwildcat_state2_inspect",
["Shadow Wildcat|wildcat_state2_reload"]="wildcat_shadowwildcat_state2_reload",
["Shadow Wildcat|wildcat_state2_shoot1"]="wildcat_shadowwildcat_state2_shoot1",
["Shadow Wildcat|wildcat_state2_sprint"]="wildcat_shadowwildcat_state2_sprint",
["Shark Minigun|minigun_charge_finish"]="minigun_sharkminigun_charge_finish",
["Shark Minigun|minigun_charge_loop"]="minigun_sharkminigun_charge_loop",
["Shark Minigun|minigun_charge_start"]="minigun_sharkminigun_charge_start",
["Shark Minigun|minigun_equip"]="minigun_sharkminigun_equip",
["Shark Minigun|minigun_idle"]="minigun_sharkminigun_idle",
["Shark Minigun|minigun_inspect"]="minigun_sharkminigun_inspect",
["Shark Minigun|minigun_sprint"]="minigun_sharkminigun_sprint",
["Shark Shotgun|shotgun_equip"]="shotgun_sharkshotgun_equip",
["Shark Shotgun|shotgun_idle"]="shotgun_sharkshotgun_idle",
["Shark Shotgun|shotgun_inspect"]="shotgun_sharkshotgun_inspect",
["Shark Shotgun|shotgun_inspect_rare"]="shotgun_sharkshotgun_inspect",
["Shark Shotgun|shotgun_reload_empty_finish2"]="shotgun_sharkshotgun_reload_empty_finish2",
["Shark Shotgun|shotgun_reload_empty_start"]="shotgun_sharkshotgun_reload_empty_start",
["Shark Shotgun|shotgun_reload_finish"]="shotgun_sharkshotgun_reload_finish",
["Shark Shotgun|shotgun_reload_segment"]="shotgun_sharkshotgun_reload_segment",
["Shark Shotgun|shotgun_reload_start"]="shotgun_sharkshotgun_reload_start",
["Shark Shotgun|shotgun_shoot1"]="shotgun_sharkshotgun_shoot1",
["Shark Shotgun|shotgun_sprint"]="shotgun_sharkshotgun_sprint",
["Sheriff|revolver_equip"]="revolver_sheriff_equip",
["Sheriff|revolver_idle"]="revolver_sheriff_idle",
["Sheriff|revolver_inspect"]="revolver_sheriff_inspect",
["Sheriff|revolver_quickshot"]="revolver_sheriff_quickshot",
["Sheriff|revolver_reload"]="revolver_sheriff_reload",
["Sheriff|revolver_reload_empty"]="revolver_sheriff_reload_empty",
["Sheriff|revolver_shoot1"]="revolver_sheriff_shoot1",
["Sheriff|revolver_sprint"]="revolver_sheriff_sprint",
["Shining Star|grenade_lob_start_pinpull"]="flashbang_shiningstar_lob_start",
["Shining Star|grenade_throw_start_pinpull"]="flashbang_shiningstar_throw_start",
["Ship In A Bottle|grenade_equip"]="molotov_shipinabottle_equip",
["Ship In A Bottle|grenade_inspect"]="molotov_shipinabottle_inspect",
["Ship In A Bottle|grenade_lob_finish"]="molotov_shipinabottle_lob_finish",
["Ship In A Bottle|grenade_lob_idle"]="molotov_shipinabottle_lob_idle",
["Ship In A Bottle|grenade_lob_start"]="molotov_shipinabottle_lob_start",
["Ship In A Bottle|grenade_sprint"]="molotov_shipinabottle_sprint",
["Ship In A Bottle|grenade_throw_finish"]="molotov_shipinabottle_throw_finish",
["Ship In A Bottle|grenade_throw_idle"]="molotov_shipinabottle_throw_idle",
["Ship In A Bottle|grenade_throw_start"]="molotov_shipinabottle_throw_start",
["Ship In A Bottle|molotov_idle"]="molotov_shipinabottle_idle",
["Shotkey|shotgun_equip"]="shotgun_shotkey_equip",
["Shotkey|shotgun_idle"]="shotgun_shotkey_idle",
["Shotkey|shotgun_inspect"]="shotgun_shotkey_inspect",
["Shotkey|shotgun_inspect_rare"]="shotgun_shotkey_inspect",
["Shotkey|shotgun_reload_empty_finish2"]="shotgun_shotkey_reload_empty_finish2",
["Shotkey|shotgun_reload_empty_start"]="shotgun_shotkey_reload_empty_start",
["Shotkey|shotgun_reload_finish"]="shotgun_shotkey_reload_finish",
["Shotkey|shotgun_reload_segment"]="shotgun_shotkey_reload_segment",
["Shotkey|shotgun_reload_start"]="shotgun_shotkey_reload_start",
["Shotkey|shotgun_shoot1"]="shotgun_shotkey_shoot1",
["Shotkey|shotgun_sprint"]="shotgun_shotkey_sprint",
["Shurikens|daggers_shoot1"]="daggers_shurikens_shoot1",
["Shurikens|daggers_shoot2"]="daggers_shurikens_shoot2",
["Singularity|exogun_equip"]="exogun_singularity_equip",
["Singularity|exogun_reload"]="exogun_singularity_reload",
["Singularity|exogun_shoot1"]="exogun_singularity_shoot1",
["Skull Launcher|grenadelauncher_shoot1"]="grenadelauncher_skulllauncher_shoot1",
["Skullbang|grenade_lob_start_pinpull"]="flashbang_skullbang_lob_start",
["Skullbang|grenade_throw_start_pinpull"]="flashbang_skullbang_throw_start",
["Sleigh Maul|maul_attack1"]="maul_sleighmaul_attack1",
["Sleigh Maul|maul_attack2"]="maul_sleighmaul_attack2",
["Slime Gun|paintballgun_shoot1"]="paintballgun_slimegun_shoot1",
["Slingshotula|slingshot_equip"]="slingshot_slingshotula_equip",
["Slingshotula|slingshot_shoot1"]="slingshot_slingshotula_shoot1",
["Snowball Gun|paintballgun_shoot1"]="paintballgun_snowballgun_shoot1",
["Snowball Launcher|grenadelauncher_equip"]="grenadelauncher_snowballlauncher_equip",
["Snowblower|flamethrower_equip"]="flamethrower_snowblower_equip",
["Snowblower|flamethrower_idle"]="flamethrower_snowblower_idle",
["Snowblower|flamethrower_inspect"]="flamethrower_snowblower_inspect",
["Snowglobe|grenade_lob_start_pinpull"]="grenade_lob_start",
["Snowglobe|grenade_throw_start_pinpull"]="grenade_throw_start",
["Sol Pistols|energypistols_shoot1"]="energypistols_solpistols_shoot1",
["Sol Rifle|energyrifle_shoot1"]="energyrifle_solrifle_shoot1",
["Sol|grenade_lob_start_pinpull"]="flashbang_sol_lob_start",
["Sol|grenade_throw_start_pinpull"]="flashbang_sol_throw_start",
["Soul Pistols|energypistols_equip"]="energypistols_soulpistols_equip",
["Soul Pistols|energypistols_shoot1"]="energypistols_soulpistols_shoot1",
["Soul Rifle|energyrifle_equip"]="energyrifle_soulrifle_equip",
["Soul Rifle|energyrifle_shoot1"]="energyrifle_soulrifle_shoot1",
["Spectral Burst|burstrifle_shoot1"]="burstrifle_spectralburst_shoot1",
["Spider Crossbow|crossbow_equip"]="crossbow_harpooncrossbow_equip",
["Spider Crossbow|crossbow_idle"]="crossbow_harpooncrossbow_idle",
["Spider Crossbow|crossbow_inspect"]="crossbow_harpooncrossbow_inspect",
["Spider Crossbow|crossbow_reload"]="crossbow_harpooncrossbow_reload",
["Spider Crossbow|crossbow_shoot1"]="crossbow_spidercrossbow_shoot1",
["Spider Crossbow|crossbow_sprint"]="crossbow_harpooncrossbow_sprint",
["Spider Ray|freezeray_equip"]="freezeray_spiderray_equip",
["Spider Ray|freezeray_idle"]="freezeray_spiderray_idle",
["Spider Ray|freezeray_inspect"]="freezeray_spiderray_inspect",
["Spider Ray|freezeray_shoot1"]="freezeray_spiderray_shoot1",
["Spider Ray|freezeray_sprint"]="freezeray_spiderray_sprint",
["Spray Bottle|spray_equip"]="spray_spraybottle_equip",
["Spray Bottle|spray_reload"]="spray_spraybottle_reload",
["Spray Bottle|spray_reload_empty"]="spray_spraybottle_reload_empty",
["Spray Bottle|spray_shoot1"]="spray_spraybottle_shoot1",
["Spray Bottle|spray_shoot_final"]="spray_spraybottle_shoot_final",
["Starforge Maul|maul_attack1"]="maul_starforgemaul_attack1",
["Starforge Maul|maul_attack2"]="maul_starforgemaul_attack2",
["Starforge Permafrost|permafrost_shoot1"]="permafrost_starforgepermafrost_shoot1",
["Stealth Handgun|handgun_shoot1"]="handgun_stealthhandgun_shoot1",
["Stealth Handgun|handgun_shoot_final"]="handgun_stealthhandgun_shoot_final",
["Suspicious Gift|satchel_equip"]="satchel_suspiciousgift_equip",
["Teleport Disc|grenade_equip"]="warpstone_teleportdisc_equip",
["Teleport Disc|grenade_idle"]="warpstone_teleportdisc_idle",
["Teleport Disc|grenade_inspect"]="warpstone_teleportdisc_inspect",
["Teleport Disc|grenade_lob_finish"]="warpstone_teleportdisc_lob_finish",
["Teleport Disc|grenade_lob_idle"]="warpstone_teleportdisc_lob_idle",
["Teleport Disc|grenade_lob_start"]="warpstone_teleportdisc_lob_start",
["Teleport Disc|grenade_sprint"]="warpstone_teleportdisc_sprint",
["Teleport Disc|grenade_throw_finish"]="warpstone_teleportdisc_throw_finish",
["Teleport Disc|grenade_throw_idle"]="warpstone_teleportdisc_throw_idle",
["Teleport Disc|grenade_throw_start"]="warpstone_teleportdisc_throw_start",
["Temporal Permafrost|permafrost_equip"]="permafrost_temporalpermafrost_equip",
["Temporal Permafrost|permafrost_shoot1"]="permafrost_temporalpermafrost_shoot1",
["Temporal Ray|freezeray_shoot1"]="freezeray_temporalray_shoot1",
["The Shred|battleaxe_attack1"]="battleaxe_theshred_attack1",
["The Shred|battleaxe_attack2"]="battleaxe_theshred_attack2",
["The Shred|battleaxe_inspect"]="battleaxe_theshred_inspect",
["The Shred|battleaxe_spinattack"]="battleaxe_theshred_spinattack",
["Thunderpike|spear_attack1"]="spear_thunderpike_attack1",
["Thunderpike|spear_attack2"]="spear_thunderpike_attack2",
["Tiki Axe|battleaxe_attack1"]="battleaxe_tikiaxe_attack1",
["Tiki Axe|battleaxe_attack2"]="battleaxe_tikiaxe_attack2",
["Tiki Axe|battleaxe_equip"]="battleaxe_tikiaxe_equip",
["Tiki Axe|battleaxe_spinattack"]="battleaxe_tikiaxe_spinattack",
["Toaster|daggers_equip"]="daggers_toaster_equip",
["Toaster|daggers_idle"]="daggers_toaster_idle",
["Toaster|daggers_inspect"]="daggers_toaster_inspect",
["Toaster|daggers_reload"]="daggers_toaster_reload",
["Toaster|daggers_shoot1"]="daggers_toaster_shoot1",
["Toaster|daggers_shoot2"]="daggers_toaster_shoot2",
["Toaster|daggers_sprint"]="daggers_toaster_sprint",
["Toaster|fists_equip"]="daggers_toaster_equip",
["Toaster|fists_idle"]="daggers_toaster_idle",
["Toaster|fists_inspect"]="daggers_toaster_inspect_empty",
["Trumpet|warhorn_use"]="warhorn_trumpet_use",
["Violin Crossbow|crossbow_idle"]="crossbow_violincrossbow_idle",
["Violin Crossbow|crossbow_reload"]="crossbow_violincrossbow_reload",
["Violin Crossbow|crossbow_shoot1"]="crossbow_violincrossbow_shoot1",
["Void Pistols|energypistols_equip"]="energypistols_voidpistols_equip",
["Void Pistols|energypistols_inspect"]="energypistols_voidpistols_inspect",
["Void Pistols|energypistols_shoot1"]="energypistols_voidpistols_shoot1",
["Void Rifle|energyrifle_equip"]="energyrifle_voidrifle_equip",
["Void Rifle|energyrifle_shoot1"]="energyrifle_voidrifle_shoot1",
["Warpeye|grenade_equip"]="warpstone_warpeye_equip",
["Warpeye|grenade_idle"]="warpstone_warpeye_idle",
["Warpeye|grenade_inspect"]="warpstone_warpeye_inspect",
["Warpeye|grenade_lob_finish"]="warpstone_warpeye_lob_finish",
["Warpeye|grenade_lob_idle"]="warpstone_warpeye_lob_idle",
["Warpeye|grenade_lob_start"]="warpstone_warpeye_lob_start",
["Warpeye|grenade_sprint"]="warpstone_warpeye_sprint",
["Warpeye|grenade_throw_finish"]="warpstone_warpeye_throw_finish",
["Warpeye|grenade_throw_idle"]="warpstone_warpeye_throw_idle",
["Warpeye|grenade_throw_start"]="warpstone_warpeye_throw_start",
["Warpstar|grenade_equip"]="warpstone_warpstar_equip",
["Warpstar|grenade_idle"]="warpstone_warpstar_idle",
["Warpstar|grenade_inspect"]="warpstone_warpstar_inspect",
["Warpstar|grenade_lob_finish"]="warpstone_warpstar_lob_finish",
["Warpstar|grenade_lob_idle"]="warpstone_warpstar_lob_idle",
["Warpstar|grenade_lob_start"]="warpstone_warpstar_lob_start",
["Warpstar|grenade_sprint"]="warpstone_warpstar_sprint",
["Warpstar|grenade_throw_finish"]="warpstone_warpstar_throw_finish",
["Warpstar|grenade_throw_idle"]="warpstone_warpstar_throw_idle",
["Warpstar|grenade_throw_start"]="warpstone_warpstar_throw_start",
["Water Balloon|grenade_lob_start_pinpull"]="grenade_waterballoon_lob_start",
["Water Balloon|grenade_throw_start_pinpull"]="grenade_waterballoon_throw_start",
["Water Uzi|uzi_shoot1"]="uzi_wateruzi_shoot1",
["Web Shooters|grappler_equip"]="grappler_webshooters_equip",
["Web Shooters|grappler_idle"]="grappler_webshooters_idle",
["Web Shooters|grappler_inspect"]="grappler_webshooters_inspect",
["Web Shooters|grappler_pull"]="grappler_webshooters_pull",
["Web Shooters|grappler_shoot"]="grappler_webshooters_shoot",
["Web Shooters|grappler_sprint"]="grappler_webshooters_sprint",
["Whoopee Cushion|grenade_lob_start_pinpull"]="grenade_whoopeecushion_lob_start",
["Whoopee Cushion|grenade_throw_start_pinpull"]="grenade_whoopeecushion_throw_start",
["Wrapped Flare Gun|flaregun_equip"]="flaregun_wrappedflaregun_equip",
["Wrapped Freeze Ray|freezeray_equip"]="freezeray_wrappedfreezeray_equip",
["Wrapped Minigun|minigun_equip"]="minigun_wrappedminigun_equip",
["Wrapped Shorty|shorty_equip"]="shorty_wrappedshorty_equip",
["Wrapped Shotgun|shotgun_equip"]="shotgun_wrappedshotgun_equip",
}
SC_seqByRole={
["AK-47|assaultrifle_shoot1"]="assaultrifle_ak47_shoot1",
["AKEY-47|assaultrifle_equip"]="assaultrifle_akey47_equip",
["AKEY-47|assaultrifle_inspect"]="assaultrifle_akey47_inspect",
["AKEY-47|assaultrifle_reload"]="assaultrifle_akey47_reload",
["AKEY-47|assaultrifle_shoot1"]="assaultrifle_akey47_shoot1",
["Aces|daggers_reload"]="daggers_aces_reload",
["Aces|daggers_shoot1"]="daggers_aces_shoot1",
["Aces|daggers_shoot2"]="daggers_aces_shoot2",
["Advanced Satchel|satchel_detonate"]="satchel_advancedsatchel_detonate",
["Air Horn|warhorn_use"]="warhorn_airhorn_use",
["Anchor|scythe_attack1"]="scythe_anchor_attack1",
["Anchor|scythe_attack2"]="scythe_anchor_attack2",
["Aqua Burst|burstrifle_shoot1"]="burstrifle_aquaburst_shoot1",
["Arcade Claw|grappler_equip"]="grappler_arcadeclaw_equip",
["Arcade Claw|grappler_inspect"]="grappler_arcadeclaw_inspect",
["Arcane Warper|warper_equip"]="warper_arcanewarper_equip",
["Arcane Warper|warper_shoot1"]="warper_arcanewarper_shoot1",
["Arch Crossbow|crossbow_equip"]="crossbow_archcrossbow_equip",
["Arch Crossbow|crossbow_inspect"]="crossbow_archcrossbow_inspect",
["Arch Crossbow|crossbow_reload"]="crossbow_archcrossbow_reload",
["Arch Crossbow|crossbow_shoot1"]="crossbow_archcrossbow_shoot1",
["Arch Katana|katana_attack1"]="katana_archkatana_attack1",
["Arch Katana|katana_attack2"]="katana_archkatana_attack2",
["Arch Katana|katana_deflect_idle"]="katana_archkatana_deflect_idle",
["Arch Katana|katana_equip"]="katana_archkatana_equip",
["Arch Katana|katana_inspect"]="katana_archkatana_inspect",
["Arch Katana|katana_inspect_rare"]="katana_archkatana_inspect_rare",
["Arch Molotov|grenade_equip"]="molotov_archmolotov_equip",
["Arch Molotov|grenade_inspect"]="molotov_archmolotov_inspect",
["Arch Molotov|molotov_idle"]="molotov_archmolotov_idle",
["Armature.001|knife_attack1"]="knife_balisong_attack1",
["Armature.001|knife_attack2"]="knife_balisong_attack2",
["Armature.001|knife_equip"]="knife_balisong_equip",
["Armature.001|knife_heavyattack1"]="knife_balisong_heavyattack1",
["Armature.001|knife_inspect"]="knife_balisong_inspect",
["Armature.001|knife_inspect_rare"]="knife_balisong_inspect",
["Augmented Rifle|assaultrifle_inspect"]="assaultrifle_aug_inspect",
["Augmented Rifle|assaultrifle_reload"]="assaultrifle_aug_reload",
["Augmented Rifle|assaultrifle_shoot1"]="assaultrifle_aug_shoot1",
["Balance|grenade_lob_start_pinpull"]="mute",
["Balance|grenade_throw_start_pinpull"]="mute",
["Balisong|knife_attack1"]="knife_balisong_attack1",
["Balisong|knife_attack2"]="knife_balisong_attack2",
["Balisong|knife_equip"]="knife_balisong_equip",
["Balisong|knife_heavyattack1"]="knife_balisong_heavyattack1",
["Balisong|knife_inspect"]="knife_balisong_inspect",
["Balisong|knife_inspect_rare"]="mute",
["Balloon Axe|battleaxe_attack1"]="battleaxe_balloonaxe_attack1",
["Balloon Axe|battleaxe_attack2"]="battleaxe_balloonaxe_attack2",
["Balloon Axe|battleaxe_spinattack"]="battleaxe_balloonaxe_spinattack",
["Balloon Bow|bow_charge_release"]="bow_balloonbow_charge_release",
["Balloon Bow|bow_equip"]="bow_balloonbow_equip",
["Balloon Bow|bow_reload"]="bow_balloonbow_reload",
["Balloon Bow|bow_shoot1"]="bow_balloonbow_shoot1",
["Balloon Launcher|grenadelauncher_equip"]="grenadelauncher_balloonlauncher_equip",
["Balloon Launcher|grenadelauncher_inspect"]="grenadelauncher_balloonlauncher_inspect",
["Balloon Launcher|grenadelauncher_reload"]="grenadelauncher_balloonlauncher_reload",
["Balloon Launcher|grenadelauncher_shoot1"]="grenadelauncher_balloonlauncher_shoot1",
["Balloon Shorty|shorty_inspect_rare"]="shorty_balloonshorty_inspect_rare",
["Balloon Shorty|shorty_reload"]="shorty_balloonshorty_reload",
["Balloon Shorty|shorty_reload_empty"]="shorty_balloonshorty_reload_empty",
["Balloon Shorty|shorty_shoot1"]="shorty_balloonshorty_shoot1",
["Balloon Shotgun|shotgun_equip"]="shotgun_balloonshotgun_equip",
["Balloon Shotgun|shotgun_inspect"]="shotgun_balloonshotgun_inspect",
["Balloon Shotgun|shotgun_inspect_rare"]="shotgun_balloonshotgun_inspect_rare",
["Balloon Shotgun|shotgun_reload_empty_finish2"]="shotgun_balloonshotgun_reload_empty_finish2",
["Balloon Shotgun|shotgun_reload_empty_start"]="shotgun_balloonshotgun_reload_empty_start",
["Balloon Shotgun|shotgun_reload_finish"]="shotgun_balloonshotgun_reload_finish",
["Balloon Shotgun|shotgun_reload_segment"]="shotgun_balloonshotgun_reload_segment",
["Balloon Shotgun|shotgun_shoot1"]="shotgun_balloonshotgun_shoot1",
["Ban Axe|battleaxe_attack1"]="battleaxe_banaxe_attack1",
["Ban Axe|battleaxe_attack2"]="battleaxe_banaxe_attack2",
["Ban Axe|battleaxe_spinattack"]="battleaxe_banaxe_spinattack",
["Ban Hammer|maul_attack1"]="maul_banhammer_attack1",
["Ban Hammer|maul_attack2"]="maul_banhammer_attack2",
["Banana Flare|flaregun_equip"]="flaregun_bananaflare_equip",
["Banana Flare|flaregun_equip_empty"]="flaregun_bananaflare_equip",
["Banana Flare|flaregun_inspect"]="flaregun_bananaflare_inspect",
["Banana Flare|flaregun_inspect_empty"]="flaregun_bananaflare_inspect",
["Banana Flare|flaregun_reload"]="mute",
["Banana Flare|flaregun_shoot1"]="flaregun_bananaflare_shoot1",
["Bat Bow|bow_charge_release"]="bow_batbow_charge_release",
["Bat Bow|bow_equip"]="bow_batbow_equip",
["Bat Bow|bow_shoot1"]="bow_batbow_shoot1",
["Bat Daggers|daggers_shoot1"]="daggers_batdaggers_shoot1",
["Bat Daggers|daggers_shoot2"]="daggers_batdaggers_shoot2",
["Bat Scythe|scythe_attack1"]="scythe_batscythe_attack1",
["Bat Scythe|scythe_attack2"]="scythe_batscythe_attack2",
["Batblade|gunblade_attack1_blade"]="gunblade_batblade_attack1_blade",
["Batblade|gunblade_attack2_blade"]="gunblade_batblade_attack2_blade",
["Batblade|gunblade_attack_blade_onhit"]="gunblade_batblade_attack_blade_onhit",
["Batblade|gunblade_attack_blade_onhit2"]="gunblade_batblade_attack_blade_onhit",
["Batblade|gunblade_equip"]="knife_karambat_equip",
["Batblade|gunblade_shoot1"]="gunblade_batblade_shoot1",
["Batnade|grenade_equip"]="knife_karambat_equip",
["Beach Ball|grenade_lob_start_pinpull"]="mute",
["Beach Ball|grenade_throw_start_pinpull"]="mute",
["Beloved Bow|bow_charge_release"]="bow_belovedbow_charge_release",
["Beloved Bow|bow_equip"]="bow_belovedbow_equip",
["Beloved Bow|bow_shoot1"]="bow_belovedbow_shoot1",
["Birthday Candle|knife_attack1"]="knife_birthdaycandle_attack1",
["Birthday Candle|knife_attack2"]="knife_birthdaycandle_attack2",
["Birthday Candle|knife_heavyattack1"]="knife_birthdaycandle_heavyattack1",
["Birthday Candle|knife_idle"]="knife_birthdaycandle_idle",
["Blaster|handgun_shoot1"]="handgun_blaster_shoot1",
["Blaster|handgun_shoot_final"]="handgun_blaster_shoot_final",
["Boba Gun|paintballgun_shoot1"]="paintballgun_bobagun_shoot1",
["Boneclaw Horn|warhorn_equip"]="warhorn_boneclawhorn_equip",
["Boneclaw Horn|warhorn_use"]="warhorn_boneclawhorn_use",
["Boneclaw Revolver|revolver_quickshot"]="revolver_boneclawrevolver_shoot1",
["Boneclaw Revolver|revolver_shoot1"]="revolver_boneclawrevolver_shoot1",
["Boneclaw Rifle|assaultrifle_shoot1"]="assaultrifle_boneclawrifle_shoot1",
["Boneclaw Spray|spray_shoot1"]="spray_boneclawspray_shoot1",
["Boneclaw Spray|spray_shoot_final"]="spray_boneclawspray_shoot_final",
["Box of Chocolates|medkit_inspect"]="medkit_boxofchocolates_inspect",
["Box of Chocolates|medkit_use"]="medkit_boxofchocolates_use",
["Box of Chocolates|medkit_use_quick"]="medkit_boxofchocolates_use_quick",
["Boxing Gloves|fists_inspect"]="fists_boxinggloves_inspect",
["Brain Gun|paintballgun_shoot1"]="paintballgun_slimegun_shoot1",
["Broken Hearts|daggers_equip"]="daggers_brokenhearts_equip",
["Broken Hearts|daggers_shoot1"]="daggers_brokenhearts_shoot1",
["Broken Hearts|daggers_shoot2"]="daggers_brokenhearts_shoot2",
["Broomstick|shotgun_equip"]="shotgun_broomstick_equip",
["Broomstick|shotgun_shoot1"]="shotgun_broomstick_shoot1",
["Bubble Distortion|distortion_inspect"]="distortion_inspect2",
["Bubble Distortion|distortion_shoot1"]="distortion_bubbledistortion_shoot1",
["Bubble Ray|freezeray_equip"]="mute",
["Bubble Shorty|shorty_inspect"]="shorty_bubbleshorty_inspect",
["Bubble Shorty|shorty_inspect_rare"]="shorty_bubbleshorty_inspect",
["Bubble Shorty|shorty_reload"]="shorty_bubbleshorty_reload",
["Bubble Shorty|shorty_reload_empty"]="shorty_bubbleshorty_reload_empty",
["Bubble Shorty|shorty_shoot1"]="shorty_bubbleshorty_shoot1",
["Bubbler|warper_shoot1"]="warper_bubbler_shoot1",
["Bucket of Candy|medkit_equip"]="medkit_bucketofcandy_equip",
["Bucket of Candy|medkit_inspect"]="mute",
["Bucket of Candy|medkit_use"]="medkit_bucketofcandy_use",
["Bucket of Candy|medkit_use_quick"]="medkit_bucketofcandy_use_quick",
["Bug Net|scythe_attack1"]="scythe_bugnet_attack1",
["Bug Net|scythe_attack2"]="scythe_bugnet_attack2",
["Bullpup Burst|burstrifle_inspect"]="burstrifle_famas_inspect",
["Bullpup Burst|burstrifle_reload"]="burstrifle_famas_reload",
["Bullpup Burst|burstrifle_shoot1"]="burstrifle_famas_shoot1",
["Cactus Shotgun|shotgun_shoot1"]="shotgun_cactusshotgun_shoot1",
["Caladbolg|knife_attack1"]="knife_caladbolg_attack1",
["Caladbolg|knife_attack2"]="knife_caladbolg_attack2",
["Caladbolg|knife_equip"]="knife_caladbolg_equip",
["Caladbolg|knife_heavyattack1"]="knife_caladbolg_heavyattack1",
["Caladbolg|knife_inspect"]="knife_caladbolg_inspect",
["Caladbolg|knife_inspect_rare"]="knife_caladbolg_inspect",
["Camera|grenade_lob_start_pinpull"]="flashbang_camera_throw_start",
["Camera|grenade_throw_start_pinpull"]="flashbang_camera_throw_start",
["Campfire Crossbow|crossbow_equip"]="crossbow_campfirecrossbow_equip",
["Campfire Sniper|sniper_equip"]="crossbow_campfirecrossbow_equip",
["Campfire Sniper|sniper_inspect"]="sniper_campfiresniper_inspect",
["Campfire Sniper|sniper_reload"]="sniper_campfiresniper_reload",
["Campfire Sniper|sniper_reload_empty"]="sniper_campfiresniper_reload_empty",
["Campfire Spray|spray_equip"]="crossbow_campfirecrossbow_equip",
["Campfire Spray|spray_inspect"]="spray_campfirespray_inspect",
["Campfire Spray|spray_reload"]="spray_campfirespray_reload",
["Campfire Spray|spray_reload_empty"]="spray_campfirespray_reload_empty",
["Campfire Spray|spray_shoot_final"]="spray_campfirespray_shoot1",
["Campfire Stick|grenade_equip"]="crossbow_campfirecrossbow_equip",
["Candy Cane|knife_equip"]="mute",
["Candy Cane|knife_inspect"]="mute",
["Candy Cane|knife_inspect_rare"]="mute",
["Cannon Shorty|shorty_reload"]="shorty_reload2",
["Cannon Shorty|shorty_reload_empty"]="shorty_reload2_empty",
["Cannon Shorty|shorty_shoot1"]="shorty_cannonshorty_shoot1",
["Cerulean Axe|battleaxe_attack1"]="battleaxe_ceruleanaxe_attack1",
["Cerulean Axe|battleaxe_attack2"]="battleaxe_ceruleanaxe_attack2",
["Cerulean Axe|battleaxe_equip"]="battleaxe_ceruleanaxe_equip",
["Cerulean Axe|battleaxe_spinattack"]="battleaxe_ceruleanaxe_spinattack",
["Coffee|grenade_inspect"]="molotov_coffee_inspect",
["Coffee|molotov_idle"]="mute",
["Cookies|daggers_reload"]="daggers_cookies_reload",
["Cooler|freezeray_equip"]="freezeray_cooler_equip",
["Cooler|freezeray_inspect"]="freezeray_cooler_inspect",
["Cooler|freezeray_shoot1"]="freezeray_cooler_shoot1",
["Crab Claws|fists_attack1"]="fists_crabclaws_attack1",
["Crab Claws|fists_attack2"]="fists_crabclaws_attack1",
["Crab Claws|fists_equip"]="fists_crabclaws_equip",
["Crab Claws|fists_inspect"]="fists_crabclaws_inspect",
["Crude Gunblade|gunblade_attack1_blade"]="gunblade_crudegunblade_attack1_blade",
["Crude Gunblade|gunblade_attack2_blade"]="gunblade_crudegunblade_attack2_blade",
["Crude Gunblade|gunblade_attack_blade_onhit"]="gunblade_crudegunblade_attack_blade_onhit",
["Crude Gunblade|gunblade_attack_blade_onhit2"]="gunblade_crudegunblade_attack_blade_onhit",
["Crude Gunblade|gunblade_shoot1"]="gunblade_crudegunblade_shoot1",
["Cruise Revolver|revolver_equip"]="revolver_cruiserevolver_equip",
["Cruise Revolver|revolver_inspect"]="revolver_cruiserevolver_inspect",
["Cruise Revolver|revolver_quickshot"]="revolver_cruiserevolver_quickshot",
["Cruise Revolver|revolver_reload"]="revolver_cruiserevolver_reload",
["Cruise Revolver|revolver_reload_empty"]="revolver_cruiserevolver_reload_empty",
["Cruise Revolver|revolver_shoot1"]="revolver_cruiserevolver_shoot1",
["Cryo Scythe|scythe_attack1"]="scythe_cryoscythe_attack1",
["Cryo Scythe|scythe_attack2"]="scythe_cryoscythe_attack2",
["Cryo Scythe|scythe_equip"]="scythe_cryoscythe_equip",
["Crystal Daggers|daggers_equip"]="daggers_crystaldaggers_equip",
["Crystal Daggers|daggers_inspect"]="daggers_crystaldaggers_inspect",
["Crystal Daggers|daggers_reload"]="daggers_crystaldaggers_reload",
["Crystal Daggers|daggers_shoot1"]="daggers_crystaldaggers_shoot1",
["Crystal Daggers|daggers_shoot2"]="daggers_crystaldaggers_shoot2",
["Crystal Katana|katana_attack1"]="katana_crystalkatana_attack1",
["Crystal Katana|katana_attack2"]="katana_crystalkatana_attack2",
["Crystal Katana|katana_deflect_idle"]="katana_crystalkatana_deflect_idle",
["Crystal Katana|katana_equip"]="katana_crystalkatana_equip",
["Crystal Katana|katana_inspect"]="katana_crystalkatana_inspect",
["Crystal Katana|katana_inspect_rare"]="katana_crystalkatana_inspect_rare",
["Crystal Scythe|scythe_attack1"]="scythe_crystalscythe_attack1",
["Crystal Scythe|scythe_attack2"]="scythe_crystalscythe_attack2",
["Crystal Scythe|scythe_equip"]="scythe_crystalscythe_equip",
["Crystal Scythe|scythe_inspect"]="scythe_crystalscythe_inspect",
["Cuddle Bomb|grenade_equip"]="grenade_cuddlebomb_equip",
["Cuddle Bomb|grenade_inspect"]="grenade_cuddlebomb_inspect",
["Cuddle Bomb|grenade_lob_finish"]="grenade_cuddlebomb_lob_finish",
["Cuddle Bomb|grenade_lob_start_pinpull"]="grenade_cuddlebomb_throw_start",
["Cuddle Bomb|grenade_throw_start_pinpull"]="grenade_cuddlebomb_throw_start",
["Cursed Daggers|daggers_equip"]="daggers_curseddaggers_equip",
["Cursed Daggers|daggers_reload"]="daggers_curseddaggers_reload",
["Cursed Daggers|daggers_shoot1"]="daggers_curseddaggers_shoot1",
["Cursed Daggers|daggers_shoot2"]="daggers_curseddaggers_shoot2",
["Cutlass|katana_attack1"]="katana_cutlass_attack1",
["Cutlass|katana_attack2"]="katana_cutlass_attack2",
["Cutlass|katana_deflect_idle"]="katana_cutlass_deflect_idle",
["Cutlass|katana_equip"]="katana_cutlass_equip",
["Cutlass|katana_inspect"]="katana_cutlass_inspect",
["Cutlass|katana_inspect_rare"]="katana_cutlass_inspect_rare",
["Demon Shorty|shorty_shoot1"]="shorty_demonshorty_shoot1",
["Demon Uzi|uzi_shoot1"]="uzi_demonuzi_shoot1",
["Desert Eagle|revolver_equip"]="revolver_deserteagle_equip",
["Desert Eagle|revolver_inspect"]="handgun_inspect",
["Desert Eagle|revolver_quickshot"]="revolver_deserteagle_shoot1",
["Desert Eagle|revolver_reload"]="revolver_deserteagle_reload",
["Desert Eagle|revolver_reload_empty"]="revolver_deserteagle_reload_empty",
["Desert Eagle|revolver_shoot1"]="revolver_deserteagle_shoot1",
["Disco Ball|grenade_lob_start_pinpull"]="flashbang_discoball_throw_start",
["Disco Ball|grenade_throw_start_pinpull"]="flashbang_discoball_throw_start",
["Dream Bow|bow_charge_release"]="bow_dreambow_charge_release",
["Dream Bow|bow_equip"]="bow_dreambow_equip",
["Dream Bow|bow_shoot1"]="bow_dreambow_shoot1",
["Drum Gun|assaultrifle_inspect"]="assaultrifle_tommygun_inspect",
["Drum Gun|assaultrifle_reload"]="assaultrifle_tommygun_reload",
["Drum Gun|assaultrifle_shoot1"]="assaultrifle_tommygun_shoot1",
["Ducky Uzi|uzi_shoot1"]="uzi_duckyuzi_shoot1",
["Dynamite Gun|flaregun_shoot1"]="flaregun_dynamitegun_shoot1",
["Dynamite|grenade_lob_start_pinpull"]="grenade_dynamite_throw_start",
["Dynamite|grenade_throw_start_pinpull"]="grenade_dynamite_throw_start",
["Electro Rifle|burstrifle_reload"]="burstrifle_electrorifle_reload",
["Electro Rifle|burstrifle_shoot1"]="burstrifle_electrorifle_shoot1",
["Electro Uzi|uzi_reload"]="uzi_electrouzi_reload",
["Electro Uzi|uzi_shoot1"]="uzi_electrouzi_shoot1",
["Electropunk Distortion|distortion_inspect"]="distortion_inspect2",
["Electropunk Distortion|distortion_shoot1"]="distortion_electropunkdistortion_shoot1",
["Electropunk Warper|warper_shoot1"]="warper_electropunkwarper_shoot1",
["Emoji Cloud|grenade_lob_start_pinpull"]="mute",
["Emoji Cloud|grenade_throw_start_pinpull"]="mute",
["Energy Shield|riotshield_attack1"]="riotshield_energyshield_attack1",
["Energy Shield|riotshield_attack2"]="riotshield_energyshield_attack2",
["Energy Shield|riotshield_equip"]="riotshield_energyshield_equip",
["Enerkey Pistols|energypistols_equip"]="energypistols_enerkeypistols_equip",
["Enerkey Pistols|energypistols_inspect"]="energypistols_enerkeypistols_inspect",
["Enerkey Pistols|energypistols_shoot1"]="energypistols_enerkeypistols_shoot1",
["Enerkey Rifle|energyrifle_equip"]="assaultrifle_akey47_equip",
["Enerkey Rifle|energyrifle_inspect"]="energyrifle_enerkeyrifle_inspect",
["Enerkey Rifle|energyrifle_shoot1"]="energyrifle_enerkeyrifle_shoot1",
["Event Horizon|sniper_equip"]="sniper_eventhorizon_equip",
["Event Horizon|sniper_inspect"]="sniper_eventhorizon_inspect",
["Event Horizon|sniper_reload"]="sniper_eventhorizon_reload",
["Event Horizon|sniper_reload_empty"]="sniper_eventhorizon_reload_empty",
["Event Horizon|sniper_shoot1"]="sniper_eventhorizon_shoot1",
["Evil Trident|katana_attack1"]="katana_eviltrident_attack1",
["Evil Trident|katana_attack2"]="katana_eviltrident_attack2",
["Extinguisher|flamethrower_inspect"]="flamethrower_extinguisher_inspect",
["Eyeball|grenade_lob_start_pinpull"]="mute",
["Eyeball|grenade_throw_start_pinpull"]="mute",
["Eyething Sniper|sniper_shoot1"]="sniper_eyethingsniper_shoot1",
["Fighter Jet|minigun_equip"]="minigun_fighterjet_equip",
["Fighter Jet|minigun_inspect"]="minigun_fighterjet_inspect",
["Fishing Rod|grappler_equip"]="grappler_fishingrod_equip",
["Fishing Rod|grappler_inspect"]="grappler_fishingrod_inspect",
["Fists of Hurt|fists_attack1"]="fists_fistsofhurt_attack1",
["Fists of Hurt|fists_attack2"]="fists_fistsofhurt_attack1",
["Fists of Hurt|fists_inspect"]="fists_fistsofhurt_inspect",
["Fist|fists_inspect"]="fists_fist_inspect",
["Fizz Bomb|grenade_equip"]="grenade_fizzbomb_equip",
["Fizz Bomb|grenade_inspect"]="grenade_fizzbomb_inspect",
["Fizz Bomb|grenade_lob_finish"]="grenade_cuddlebomb_lob_finish",
["Fizz Bomb|grenade_lob_idle"]="grenade_fizzbomb_throw_idle",
["Fizz Bomb|grenade_lob_start_pinpull"]="grenade_fizzbomb_throw_start",
["Fizz Bomb|grenade_throw_idle"]="grenade_fizzbomb_throw_idle",
["Fizz Bomb|grenade_throw_start_pinpull"]="grenade_fizzbomb_throw_start",
["Frostbite Bow|bow_charge_release"]="bow_frostbitebow_charge_release",
["Frostbite Bow|bow_equip"]="bow_frostbitebow_equip",
["Frostbite Bow|bow_shoot1"]="bow_frostbitebow_shoot1",
["Frostbite Crossbow|crossbow_equip"]="crossbow_frostbitecrossbow_equip",
["Frostbite Crossbow|crossbow_reload"]="crossbow_frostbitecrossbow_reload",
["Frostbite Crossbow|crossbow_shoot1"]="crossbow_frostbitecrossbow_shoot1",
["Gearnade Launcher|grenadelauncher_equip"]="grenadelauncher_gearnadelauncher_equip",
["Gearnade Launcher|grenadelauncher_inspect"]="grenadelauncher_gearnadelauncher_inspect",
["Gearnade Launcher|grenadelauncher_reload"]="grenadelauncher_gearnadelauncher_reload",
["Gearnade Launcher|grenadelauncher_shoot1"]="grenadelauncher_gearnadelauncher_shoot1",
["Genie Lamp|grappler_equip"]="grappler_genielamp_equip",
["Genie Lamp|grappler_inspect"]="grappler_genielamp_inspect",
["Gingerbread Augmented Rifle|assaultrifle_inspect"]="assaultrifle_aug_inspect",
["Gingerbread Augmented Rifle|assaultrifle_reload"]="assaultrifle_aug_reload",
["Gingerbread Augmented Rifle|assaultrifle_shoot1"]="assaultrifle_gingerbreadaug_shoot1",
["Gingerbread Handgun|handgun_shoot1"]="handgun_gingerbreadhandgun_shoot1",
["Gingerbread Handgun|handgun_shoot_final"]="handgun_gingerbreadhandgun_shoot_final",
["Gingerbread Sniper|sniper_shoot1"]="sniper_gingerbreadsniper_shoot1",
["Gumball Handgun|handgun_shoot1"]="handgun_gumballhandgun_shoot1",
["Gumball Handgun|handgun_shoot_final"]="handgun_gumballhandgun_shoot_final",
["Gunsaw|gunblade_attack1_blade"]="gunblade_gunsaw_attack1_blade",
["Gunsaw|gunblade_attack2_blade"]="gunblade_gunsaw_attack2_blade",
["Hand Gun|handgun_equip"]="mute",
["Hand Gun|handgun_inspect"]="mute",
["Hand Gun|handgun_reload"]="handgun_handgun_reload",
["Hand Gun|handgun_reload_empty"]="handgun_handgun_reload",
["Hand Gun|handgun_shoot1"]="handgun_handgun_shoot1",
["Hand Gun|handgun_shoot_final"]="handgun_handgun_shoot1",
["Handsaws|chainsaw_attack1"]="chainsaw_handsaws_attack1",
["Handsaws|chainsaw_attack2"]="chainsaw_handsaws_attack1",
["Handsaws|chainsaw_equip"]="chainsaw_handsaws_equip",
["Harpoon Crossbow|crossbow_reload"]="crossbow_harpooncrossbow_reload",
["Harpoon Crossbow|crossbow_shoot1"]="crossbow_harpooncrossbow_shoot1",
["Harp|slingshot_inspect"]="slingshot_harp_inspect",
["Harp|slingshot_shoot1"]="slingshot_harp_shoot1",
["Hot Coals|grenade_lob_finish"]="mute",
["Hot Coals|grenade_throw_finish"]="mute",
["Hot Coals|molotov_idle"]="mute",
["Hotel Bell|warper_equip"]="mute",
["Hotel Bell|warper_inspect"]="warper_hotelbell_inspect",
["Hotel Bell|warper_shoot1"]="warper_hotelbell_shoot1",
["Hourglass|grenade_lob_start_pinpull"]="mute",
["Hourglass|grenade_throw_start_pinpull"]="mute",
["Hydro Pistols|energypistols_shoot1"]="energypistols_hydropistols_shoot1",
["Hydro Rifle|energyrifle_shoot1"]="energyrifle_hydrorifle_shoot1",
["Hyper Gunblade|gunblade_attack1_blade"]="gunblade_hypergunblade_attack1_blade",
["Hyper Gunblade|gunblade_attack2_blade"]="gunblade_hypergunblade_attack2_blade",
["Hyper Gunblade|gunblade_attack_blade_onhit"]="gunblade_hypergunblade_attack_blade_onhit",
["Hyper Gunblade|gunblade_attack_blade_onhit2"]="gunblade_hypergunblade_attack_blade_onhit",
["Hyper Gunblade|gunblade_shoot1"]="gunblade_hypergunblade_shoot1",
["Hyper Shotgun|shotgun_shoot1"]="shotgun_hypershotgun_shoot1",
["Hyper Sniper|sniper_shoot1"]="sniper_hypersniper_shoot1",
["Hyperlaser Guns|energypistols_equip"]="energypistols_hyperlaserguns_equip",
["Hyperlaser Guns|energypistols_shoot1"]="energypistols_hyperlaserguns_shoot1",
["Ice Cream|medkit_inspect"]="medkit_icecream_inspect",
["Ice Cream|medkit_use"]="medkit_icecream_use",
["Ice Cream|medkit_use_quick"]="medkit_icecream_use_quick",
["Jingle Grenade|grenade_equip"]="grenade_jinglegrenade_equip",
["Jingle Grenade|grenade_inspect"]="grenade_jinglegrenade_inspect",
["Jingle Grenade|grenade_lob_finish"]="grenade_jinglegrenade_lob_finish",
["Jingle Grenade|grenade_lob_start_pinpull"]="grenade_jinglegrenade_throw_start",
["Jingle Grenade|grenade_throw_finish"]="grenade_jinglegrenade_throw_finish",
["Jingle Grenade|grenade_throw_start_pinpull"]="grenade_jinglegrenade_throw_start",
["Karambat|knife_attack1"]="knife_karambat_attack1",
["Karambat|knife_attack2"]="knife_karambat_attack2",
["Karambat|knife_equip"]="knife_karambat_equip",
["Karambat|knife_heavyattack1"]="knife_karambat_heavyattack1",
["Karambat|knife_inspect"]="mute",
["Karambat|knife_inspect_rare"]="mute",
["Karambit|knife_equip"]="mute",
["Karambit|knife_inspect"]="mute",
["Karambit|knife_inspect_rare"]="mute",
["Ketchup Gun|paintballgun_shoot1"]="paintballgun_ketchupgun_shoot1",
["Key Bow|bow_charge"]="bow_keybow_charge",
["Key Bow|bow_charge_release"]="bow_keybow_charge_release",
["Key Bow|bow_equip"]="bow_keybow_equip",
["Key Bow|bow_inspect"]="bow_keybow_inspect",
["Key Bow|bow_reload"]="bow_keybow_reload",
["Key Bow|bow_shoot1"]="bow_keybow_shoot1",
["Key Spray|spray_equip"]="spray_keyspray_equip",
["Key Spray|spray_inspect"]="spray_keyspray_inspect",
["Key Spray|spray_reload"]="spray_keyspray_reload",
["Key Spray|spray_reload_empty"]="spray_keyspray_reload_empty",
["Key Spray|spray_shoot1"]="spray_keyspray_shoot1",
["Key Spray|spray_shoot_final"]="spray_keyspray_shoot_final",
["Keyblade|gunblade_attack1_blade"]="gunblade_keyblade_attack1_blade",
["Keyblade|gunblade_attack2_blade"]="gunblade_keyblade_attack2_blade",
["Keyblade|gunblade_attack_blade_onhit"]="gunblade_keyblade_attack_blade_onhit",
["Keyblade|gunblade_attack_blade_onhit2"]="gunblade_keyblade_attack_blade_onhit",
["Keyblade|gunblade_equip"]="assaultrifle_akey47_equip",
["Keyblade|gunblade_equip_blade"]="assaultrifle_akey47_equip",
["Keyblade|gunblade_inspect"]="gunblade_keyblade_inspect",
["Keyblade|gunblade_inspect_blade"]="gunblade_keyblade_inspect_blade",
["Keyblade|gunblade_shoot1"]="gunblade_keyblade_shoot1",
["Keyblade|gunblade_to_blade"]="gunblade_keyblade_to_blade",
["Keyblade|gunblade_to_gun"]="gunblade_keyblade_to_blade",
["Keyblade|gunblade_to_gun2"]="gunblade_keyblade_to_blade",
["Keylisong|knife_attack1"]="knife_keylisong_attack1",
["Keylisong|knife_attack2"]="knife_keylisong_attack2",
["Keylisong|knife_equip"]="knife_keylisong_equip",
["Keylisong|knife_heavyattack1"]="knife_keylisong_heavyattack1",
["Keylisong|knife_inspect"]="knife_keylisong_inspect",
["Keylisong|knife_inspect_rare"]="mute",
["Keynade|grenade_equip"]="grenade_keynade_equip",
["Keynade|grenade_idle"]="grenade_keynade_idle",
["Keynade|grenade_inspect"]="grenade_keynade_inspect",
["Keynade|grenade_lob_finish"]="grenade_keynade_throw_finish",
["Keynade|grenade_lob_start_pinpull"]="grenade_keynade_throw_start_pinpull",
["Keynade|grenade_throw_finish"]="grenade_keynade_throw_finish",
["Keynade|grenade_throw_start_pinpull"]="grenade_keynade_throw_start_pinpull",
["Keynais|daggers_equip"]="assaultrifle_akey47_equip",
["Keynais|daggers_inspect"]="daggers_keynais_inspect",
["Keynais|daggers_reload"]="daggers_keynais_reload",
["Keynais|daggers_shoot1"]="daggers_keynais_shoot1",
["Keynais|daggers_shoot2"]="daggers_keynais_shoot2",
["Keyper|sniper_equip"]="sniper_keyper_equip",
["Keyper|sniper_shoot1"]="sniper_keyper_shoot1",
["Keyrambit|knife_attack1"]="knife_keyrambit_attack1",
["Keyrambit|knife_attack2"]="knife_keyrambit_attack2",
["Keyrambit|knife_equip"]="assaultrifle_akey47_equip",
["Keyrambit|knife_heavyattack1"]="knife_keyrambit_heavyattack1",
["Keyrambit|knife_inspect"]="mute",
["Keyrambit|knife_inspect_rare"]="mute",
["Keyshot|slingshot_equip"]="assaultrifle_akey47_equip",
["Keyshot|slingshot_inspect"]="slingshot_keyshot_inspect",
["Keyshot|slingshot_shoot1"]="slingshot_keyshot_shoot1",
["Keyst Rifle|burstrifle_equip"]="assaultrifle_akey47_equip",
["Keyst Rifle|burstrifle_inspect"]="burstrifle_keystrifle_inspect",
["Keyst Rifle|burstrifle_reload"]="burstrifle_keystrifle_reload",
["Keyst Rifle|burstrifle_shoot1"]="burstrifle_keystrifle_shoot1",
["Keytana|katana_attack1"]="katana_keytana_attack1",
["Keytana|katana_attack2"]="katana_keytana_attack2",
["Keytana|katana_deflect_idle"]="katana_keytana_deflect_idle",
["Keytana|katana_equip"]="katana_keytana_equip",
["Keytana|katana_inspect"]="katana_keytana_inspect",
["Keytana|katana_inspect_rare"]="katana_keytana_inspect_rare",
["Keythe|scythe_attack1"]="scythe_keythe_attack1",
["Keythe|scythe_attack2"]="scythe_keythe_attack2",
["Keythe|scythe_equip"]="assaultrifle_akey47_equip",
["Keythrower|flamethrower_equip"]="assaultrifle_akey47_equip",
["Keythrower|flamethrower_inspect"]="flamethrower_keythrower_inspect",
["Keyttle Axe|battleaxe_attack1"]="battleaxe_keyttleaxe_attack1",
["Keyttle Axe|battleaxe_attack2"]="battleaxe_keyttleaxe_attack2",
["Keyttle Axe|battleaxe_equip"]="battleaxe_keyttleaxe_equip",
["Keyttle Axe|battleaxe_inspect"]="battleaxe_keyttleaxe_inspect",
["Keyttle Axe|battleaxe_spinattack"]="battleaxe_keyttleaxe_spinattack",
["Keyvolver|revolver_equip"]="revolver_keyvolver_equip",
["Keyvolver|revolver_inspect"]="revolver_keyvolver_inspect",
["Keyvolver|revolver_quickshot"]="revolver_keyvolver_shoot1",
["Keyvolver|revolver_reload"]="revolver_keyvolver_reload",
["Keyvolver|revolver_reload_empty"]="revolver_keyvolver_reload_empty",
["Keyvolver|revolver_shoot1"]="revolver_keyvolver_shoot1",
["Keyzi|uzi_equip"]="uzi_keyzi_equip",
["Keyzi|uzi_inspect"]="uzi_keyzi_inspect",
["Keyzi|uzi_reload"]="uzi_keyzi_reload",
["Keyzi|uzi_shoot1"]="uzi_keyzi_shoot1",
["Kraken Sniper|sniper_equip"]="sniper_krakensniper_equip",
["Kraken Sniper|sniper_inspect"]="sniper_krakensniper_inspect",
["Kraken Sniper|sniper_reload"]="sniper_krakensniper_reload",
["Kraken Sniper|sniper_reload_empty"]="sniper_krakensniper_reload_empty",
["Kraken Sniper|sniper_shoot1"]="sniper_krakensniper_shoot1",
["Laptop|medkit_inspect"]="mute",
["Laptop|medkit_use"]="medkit_laptop_use",
["Laptop|medkit_use_quick"]="medkit_laptop_use_quick",
["Lava Lamp|molotov_idle"]="molotov_lavalamp_idle",
["Lemonade Gun|paintballgun_shoot1"]="paintballgun_lemonadegun_shoot1",
["Lifeguard Satchel|satchel_detonate"]="satchel_lifeguardsatchel_detonate",
["Lifeguard Whistle|warhorn_equip"]="warhorn_lifeguardwhistle_equip",
["Lifeguard Whistle|warhorn_inspect"]="warhorn_lifeguardwhistle_inspect",
["Lifeguard Whistle|warhorn_use"]="warhorn_lifeguardwhistle_use",
["Light Fifty|sniper_equip"]="sniper_lightfifty_equip",
["Light Fifty|sniper_inspect"]="sniper_lightfifty_inspect",
["Light Fifty|sniper_reload"]="sniper_lightfifty_reload",
["Light Fifty|sniper_reload_empty"]="sniper_lightfifty_reload_empty",
["Light Fifty|sniper_shoot1"]="sniper_lightfifty_shoot1",
["Lightning Bolt|katana_attack1"]="katana_lightningbolt_attack1",
["Lightning Bolt|katana_attack2"]="katana_lightningbolt_attack2",
["Lightning Bolt|katana_deflect_idle"]="katana_lightningbolt_deflect_idle",
["Lightning Bolt|katana_equip"]="katana_lightningbolt_equip",
["Lightning Bolt|katana_inspect_rare"]="katana_lightningbolt_inspect_rare",
["Linked Sword|katana_attack1"]="katana_linkedsword_attack1",
["Linked Sword|katana_attack2"]="katana_linkedsword_attack2",
["Linked Sword|katana_deflect_idle"]="katana_linkedsword_deflect_idle",
["Linked Sword|katana_equip"]="katana_linkedsword_equip",
["Linked Sword|katana_inspect"]="katana_linkedsword_inspect",
["Linked Sword|katana_inspect_rare"]="katana_linkedsword_inspect_rare",
["Machete|knife_equip"]="mute",
["Machete|knife_heavyattack1"]="knife_machete_heavyattack1",
["Machete|knife_inspect"]="knife_machete_inspect",
["Machete|knife_inspect_rare"]="knife_machete_inspect",
["Magma Distortion|distortion_inspect"]="distortion_inspect2",
["Mammoth Horn|warhorn_use"]="warhorn_mammothhorn_use",
["Medkitty|medkit_equip"]="medkit_medkitty_equip",
["Medkitty|medkit_inspect"]="medkit_medkitty_inspect",
["Medkitty|medkit_use"]="medkit_medkitty_use",
["Medkitty|medkit_use_quick"]="medkit_medkitty_use_quick",
["Mega Drill|chainsaw_attack1"]="chainsaw_megadrill_attack1",
["Mega Drill|chainsaw_attack2"]="chainsaw_megadrill_attack1",
["Mega Drill|chainsaw_equip"]="chainsaw_megadrill_equip",
["Mega Drill|chainsaw_inspect"]="chainsaw_megadrill_inspect",
["Megaphone|warhorn_use"]="warhorn_megaphone_use",
["Milk & Cookies|medkit_inspect"]="medkit_milkcookies_inspect",
["Milk & Cookies|medkit_use"]="medkit_milkcookies_use",
["Milk & Cookies|medkit_use_quick"]="medkit_milkcookies_use_quick",
["Mimic Axe|battleaxe_attack1"]="battleaxe_mimicaxe_attack1",
["Mimic Axe|battleaxe_attack2"]="battleaxe_mimicaxe_attack2",
["Mimic Axe|battleaxe_spinattack"]="battleaxe_mimicaxe_spinattack",
["Money Gun|uzi_equip"]="uzi_moneygun_equip",
["Money Gun|uzi_inspect"]="uzi_moneygun_inspect",
["Money Gun|uzi_reload"]="uzi_moneygun_reload",
["Money Gun|uzi_shoot1"]="uzi_moneygun_shoot1",
["Nail Gun|spray_shoot1"]="spray_nailgun_shoot1",
["Nail Gun|spray_shoot_final"]="spray_nailgun_shoot_final",
["Nordic Axe|battleaxe_attack1"]="battleaxe_nordicaxe_attack1",
["Nordic Axe|battleaxe_attack2"]="battleaxe_nordicaxe_attack2",
["Nordic Axe|battleaxe_spinattack"]="battleaxe_nordicaxe_spinattack",
["Paintballoon Gun|paintballgun_reload"]="paintballgun_paintballoongun_reload",
["Paintballoon Gun|paintballgun_shoot1"]="paintballgun_paintballoongun_shoot1",
["Palm Bow|bow_charge_release"]="bow_palmbow_charge_release",
["Palm Bow|bow_equip"]="bow_palmbow_equip",
["Palm Bow|bow_shoot1"]="bow_palmbow_shoot1",
["Palm Scythe|scythe_attack1"]="scythe_palmscythe_attack1",
["Palm Scythe|scythe_attack2"]="scythe_palmscythe_attack2",
["Palm Scythe|scythe_equip"]="scythe_palmscythe_equip",
["Palm Scythe|scythe_inspect"]="mute",
["Palmshot|slingshot_shoot1"]="slingshot_palmshot_shoot1",
["Paper Planes|daggers_reload"]="daggers_paperplanes_reload",
["Pearl Exogun|exogun_reload"]="exogun_pearlexogun_reload",
["Pearl Exogun|exogun_shoot1"]="exogun_pearlexogun_shoot1",
["Pearl Rifle|assaultrifle_shoot1"]="assaultrifle_pearlrifle_shoot1",
["Pencil|knife_attack1"]="knife_pencil_attack1",
["Pencil|knife_attack2"]="knife_pencil_attack2",
["Pencil|knife_equip"]="mute",
["Pencil|knife_heavyattack1"]="knife_pencil_heavyattack1",
["Pencil|knife_inspect"]="knife_pencil_inspect",
["Pencil|knife_inspect_rare"]="knife_pencil_inspect",
["Peppergun|revolver_equip"]="revolver_peppergun_equip",
["Peppergun|revolver_inspect"]="revolver_peppergun_inspect",
["Peppergun|revolver_quickshot"]="revolver_peppergun_shoot1",
["Peppergun|revolver_reload"]="revolver_peppergun_reload",
["Peppergun|revolver_reload_empty"]="revolver_peppergun_reload_empty",
["Peppergun|revolver_shoot1"]="revolver_peppergun_shoot1",
["Peppermint Sheriff|revolver_equip"]="revolver_peppermintsheriff_equip",
["Peppermint Sheriff|revolver_inspect"]="revolver_peppermintsheriff_inspect",
["Peppermint Sheriff|revolver_quickshot"]="revolver_peppermintsheriff_shoot1",
["Peppermint Sheriff|revolver_reload"]="revolver_peppermintsheriff_reload",
["Peppermint Sheriff|revolver_reload_empty"]="revolver_peppermintsheriff_reload_empty",
["Peppermint Sheriff|revolver_shoot1"]="revolver_peppermintsheriff_shoot1",
["Permasand|permafrost_inspect"]="permafrost_permasand_inspect",
["Permasand|permafrost_reload"]="permafrost_permasand_reload",
["Permasand|permafrost_shoot1"]="permafrost_permasand_shoot1",
["Permasand|permafrost_throw"]="permafrost_permasand_throw",
["Pine Burst|burstrifle_shoot1"]="burstrifle_pineburst_shoot1",
["Pine Spray|spray_shoot1"]="spray_pinespray_shoot1",
["Pine Spray|spray_shoot_final"]="spray_pinespray_shoot_final",
["Pine Uzi|uzi_shoot1"]="uzi_pineuzi_shoot1",
["Pirate Hook|fists_attack1"]="fists_piratehook_attack1",
["Pirate Hook|fists_attack2"]="fists_piratehook_attack2",
["Pirate Hook|fists_inspect"]="fists_piratehook_inspect",
["Pixel Burst|burstrifle_reload"]="burstrifle_pixelburst_reload",
["Pixel Burst|burstrifle_shoot1"]="burstrifle_pixelburst_shoot1",
["Pixel Crossbow|crossbow_reload"]="crossbow_pixelcrossbow_reload",
["Pixel Crossbow|crossbow_shoot1"]="crossbow_pixelcrossbow_shoot1",
["Pixel Flashbang|grenade_lob_start_pinpull"]="grenade_pixelgrenade_throw_start_pinpull",
["Pixel Flashbang|grenade_throw_start_pinpull"]="grenade_pixelgrenade_throw_start_pinpull",
["Pixel Handgun|handgun_equip"]="handgun_pixelhandgun_equip",
["Pixel Handgun|handgun_inspect"]="handgun_pixelhandgun_inspect",
["Pixel Handgun|handgun_reload"]="handgun_pixelhandgun_reload",
["Pixel Handgun|handgun_reload_empty"]="handgun_pixelhandgun_reload_empty",
["Pixel Handgun|handgun_shoot1"]="handgun_pixelhandgun_shoot1",
["Pixel Handgun|handgun_shoot_final"]="handgun_pixelhandgun_shoot_final",
["Pixel Katana|katana_attack1"]="katana_pixelkatana_attack1",
["Pixel Katana|katana_attack2"]="katana_pixelkatana_attack2",
["Pixel Katana|katana_deflect_idle"]="katana_pixelkatana_deflect_idle",
["Pixel Katana|katana_inspect"]="katana_pixelkatana_inspect",
["Pixel Katana|katana_inspect_rare"]="katana_pixelkatana_inspect_rare",
["Pixel Sniper|sniper_equip"]="sniper_pixelsniper_equip",
["Pixel Sniper|sniper_inspect"]="sniper_pixelsniper_inspect",
["Pixel Sniper|sniper_reload"]="sniper_pixelsniper_reload",
["Pixel Sniper|sniper_reload_empty"]="sniper_pixelsniper_reload_empty",
["Pixel Sniper|sniper_shoot1"]="sniper_pixelsniper_shoot1",
["Pizza Box|grenade_inspect"]="satchel_pizzabox_inspect",
["Pizza Box|grenade_lob_finish"]="grenade_cuddlebomb_lob_finish",
["Pizza Box|satchel_detonate"]="satchel_pizzabox_detonate",
["Plasma Distortion|distortion_inspect"]="distortion_inspect2",
["Plasma Wildcat|wildcat_state1_shoot1"]="wildcat_plasmawildcat_state1_shoot1",
["Plasma Wildcat|wildcat_state2_shoot1"]="wildcat_plasmawildcat_state2_shoot1",
["Pocket Volcano|flaregun_equip"]="mute",
["Pocket Volcano|flaregun_equip_empty"]="mute",
["Pocket Volcano|flaregun_idle"]="flaregun_pocketvolcano_idle",
["Pocket Volcano|flaregun_idle_empty"]="flaregun_pocketvolcano_idle",
["Pocket Volcano|flaregun_inspect"]="flaregun_pocketvolcano_inspect",
["Pocket Volcano|flaregun_inspect_empty"]="flaregun_pocketvolcano_inspect",
["Pocket Volcano|flaregun_reload"]="mute",
["Pocket Volcano|flaregun_shoot1"]="flaregun_pocketvolcano_shoot1",
["Potion Satchel|satchel_detonate"]="satchel_potionsatchel_detonate",
["Pumpkin Handgun|handgun_shoot1"]="handgun_pumpkinhandgun_shoot1",
["Pumpkin Handgun|handgun_shoot_final"]="handgun_pumpkinhandgun_shoot_final",
["RPKEY|rpg_equip"]="assaultrifle_akey47_equip",
["Raven Bow|bow_equip"]="bow_ravenbow_equip",
["Repulsor|exogun_equip"]="exogun_repulsor_equip",
["Repulsor|exogun_inspect"]="exogun_repulsor_inspect",
["Repulsor|exogun_reload"]="exogun_repulsor_reload",
["Repulsor|exogun_shoot1"]="exogun_repulsor_shoot1",
["Riptide Katana|katana_attack1"]="katana_riptidekatana_attack1",
["Riptide Katana|katana_attack2"]="katana_riptidekatana_attack2",
["Riptide Katana|katana_deflect_idle"]="katana_riptidekatana_deflect_idle",
["Riptide Katana|katana_equip"]="katana_riptidekatana_equip",
["Riptide Katana|katana_inspect"]="katana_riptidekatana_inspect",
["Riptide Katana|katana_inspect_rare"]="katana_riptidekatana_inspect_rare",
["Rocket Launcher|rpg_inspect"]="rpg_rocketlauncher_inspect",
["Rocket Launcher|rpg_inspect_rare"]="rpg_rocketlauncher_inspect",
["Rocket Launcher|rpg_reload"]="rpg_rocketlauncher_reload",
["Saber|katana_attack1"]="katana_saber_attack1",
["Saber|katana_attack2"]="katana_saber_attack2",
["Saber|katana_deflect_idle"]="katana_saber_deflect_idle",
["Saber|katana_equip"]="katana_saber_equip",
["Saber|katana_inspect"]="katana_saber_inspect",
["Saber|katana_inspect_rare"]="katana_saber_inspect_rare",
["Sakura Scythe|scythe_attack1"]="scythe_sakurascythe_attack1",
["Sakura Scythe|scythe_attack2"]="scythe_sakurascythe_attack2",
["Sand Bullpup Burst|burstrifle_inspect"]="burstrifle_sandfamas_inspect",
["Sand Bullpup Burst|burstrifle_reload"]="burstrifle_sandfamas_reload",
["Sand Bullpup Burst|burstrifle_shoot1"]="burstrifle_sandfamas_shoot1",
["Sandgun|handgun_equip"]="handgun_sandgun_equip",
["Sandgun|handgun_inspect"]="handgun_sandgun_inspect",
["Sandgun|handgun_reload"]="handgun_sandgun_reload",
["Sandgun|handgun_reload_empty"]="handgun_sandgun_reload_empty",
["Sandgun|handgun_shoot1"]="handgun_sandgun_shoot1",
["Sandgun|handgun_shoot_final"]="handgun_sandgun_shoot_final",
["Sandwich|medkit_inspect"]="mute",
["Sandwich|medkit_use"]="medkit_sandwich_use",
["Sandwich|medkit_use_quick"]="medkit_sandwich_use_quick",
["Shadow Wildcat|wildcat_state1_equip"]="wildcat_shadowwildcat_state1_equip",
["Shadow Wildcat|wildcat_state1_inspect"]="mute",
["Shadow Wildcat|wildcat_state1_reload"]="wildcat_shadowwildcat_state1_reload",
["Shadow Wildcat|wildcat_state1_shoot1"]="wildcat_shadowwildcat_state1_shoot1",
["Shadow Wildcat|wildcat_state2_equip"]="wildcat_shadowwildcat_state2_equip",
["Shadow Wildcat|wildcat_state2_inspect"]="mute",
["Shadow Wildcat|wildcat_state2_reload"]="wildcat_shadowwildcat_state2_reload",
["Shadow Wildcat|wildcat_state2_shoot1"]="wildcat_shadowwildcat_state1_shoot1",
["Shark Shotgun|shotgun_equip"]="shotgun_sharkshotgun_equip",
["Shark Shotgun|shotgun_inspect"]="shotgun_sharkshotgun_inspect",
["Shark Shotgun|shotgun_inspect_rare"]="shotgun_sharkshotgun_inspect",
["Shark Shotgun|shotgun_reload_empty_finish2"]="shotgun_sharkshotgun_reload_empty_finish2",
["Shark Shotgun|shotgun_reload_empty_start"]="shotgun_sharkshotgun_reload_empty_start",
["Shark Shotgun|shotgun_reload_finish"]="mute",
["Shark Shotgun|shotgun_reload_segment"]="shotgun_sharkshotgun_reload_segment",
["Shark Shotgun|shotgun_reload_start"]="shotgun_sharkshotgun_reload_start",
["Shark Shotgun|shotgun_shoot1"]="shotgun_sharkshotgun_shoot1",
["Sheriff|revolver_equip"]="revolver_sheriff_equip",
["Sheriff|revolver_inspect"]="revolver_sheriff_inspect",
["Sheriff|revolver_quickshot"]="revolver_sheriff_shoot1",
["Sheriff|revolver_reload"]="revolver_sheriff_reload",
["Sheriff|revolver_reload_empty"]="revolver_sheriff_reload_empty",
["Sheriff|revolver_shoot1"]="revolver_sheriff_shoot1",
["Shining Star|grenade_lob_start_pinpull"]="flashbang_shiningstar_throw_start",
["Shining Star|grenade_throw_start_pinpull"]="flashbang_shiningstar_throw_start",
["Ship In A Bottle|grenade_inspect"]="mute",
["Shotkey|shotgun_equip"]="assaultrifle_akey47_equip",
["Shotkey|shotgun_inspect"]="shotgun_shotkey_inspect",
["Shotkey|shotgun_inspect_rare"]="shotgun_shotkey_inspect",
["Shotkey|shotgun_reload_empty_finish2"]="mute",
["Shotkey|shotgun_reload_empty_start"]="shotgun_shotkey_reload_empty_start",
["Shotkey|shotgun_reload_finish"]="shotgun_shotkey_reload_segment",
["Shotkey|shotgun_reload_segment"]="shotgun_shotkey_reload_segment",
["Shotkey|shotgun_shoot1"]="shotgun_shotkey_shoot1",
["Shurikens|daggers_shoot1"]="daggers_shurikens_shoot1",
["Shurikens|daggers_shoot2"]="daggers_shurikens_shoot2",
["Singularity|exogun_equip"]="exogun_singularity_equip",
["Singularity|exogun_reload"]="exogun_singularity_reload",
["Singularity|exogun_shoot1"]="exogun_singularity_shoot1",
["Skull Launcher|grenadelauncher_shoot1"]="grenadelauncher_skulllauncher_shoot1",
["Skullbang|grenade_lob_start_pinpull"]="flashbang_skullbang_throw_start",
["Skullbang|grenade_throw_start_pinpull"]="flashbang_skullbang_throw_start",
["Sleigh Maul|maul_attack1"]="maul_sleighmaul_attack1",
["Sleigh Maul|maul_attack2"]="maul_sleighmaul_attack2",
["Slime Gun|paintballgun_shoot1"]="paintballgun_slimegun_shoot1",
["Slingshotula|slingshot_equip"]="knife_karambat_equip",
["Slingshotula|slingshot_shoot1"]="slingshot_slingshotula_shoot1",
["Snowball Gun|paintballgun_shoot1"]="paintballgun_snowballgun_shoot1",
["Snowball Launcher|grenadelauncher_equip"]="grenadelauncher_snowballlauncher_equip",
["Snowblower|flamethrower_inspect"]="flamethrower_snowblower_inspect",
["Snowglobe|grenade_lob_start_pinpull"]="mute",
["Snowglobe|grenade_throw_start_pinpull"]="mute",
["Sol Pistols|energypistols_shoot1"]="energypistols_solpistols_shoot1",
["Sol Rifle|energyrifle_shoot1"]="energyrifle_solrifle_shoot1",
["Sol|grenade_lob_start_pinpull"]="flashbang_sol_throw_start",
["Sol|grenade_throw_start_pinpull"]="flashbang_sol_throw_start",
["Soul Pistols|energypistols_equip"]="energypistols_soulpistols_equip",
["Soul Pistols|energypistols_shoot1"]="energypistols_soulpistols_shoot1",
["Soul Rifle|energyrifle_equip"]="energyrifle_soulrifle_equip",
["Soul Rifle|energyrifle_shoot1"]="energyrifle_soulrifle_shoot1",
["Spectral Burst|burstrifle_shoot1"]="burstrifle_spectralburst_shoot1",
["Spider Crossbow|crossbow_reload"]="crossbow_harpooncrossbow_reload",
["Spider Crossbow|crossbow_shoot1"]="crossbow_spidercrossbow_shoot1",
["Spider Ray|freezeray_equip"]="freezeray_spiderray_equip",
["Spider Ray|freezeray_inspect"]="freezeray_spiderray_inspect",
["Spider Ray|freezeray_shoot1"]="freezeray_spiderray_shoot1",
["Spray Bottle|spray_equip"]="spray_spraybottle_equip",
["Spray Bottle|spray_reload"]="mute",
["Spray Bottle|spray_reload_empty"]="mute",
["Spray Bottle|spray_shoot1"]="spray_spraybottle_shoot1",
["Spray Bottle|spray_shoot_final"]="spray_spraybottle_shoot1",
["Starforge Maul|maul_attack1"]="maul_starforgemaul_attack1",
["Starforge Maul|maul_attack2"]="maul_starforgemaul_attack2",
["Starforge Permafrost|permafrost_shoot1"]="permafrost_starforgepermafrost_shoot1",
["Stealth Handgun|handgun_shoot1"]="handgun_stealthhandgun_shoot1",
["Stealth Handgun|handgun_shoot_final"]="handgun_stealthhandgun_shoot_final",
["Suspicious Gift|satchel_equip"]="freezeray_wrappedfreezeray_equip",
["Teleport Disc|grenade_equip"]="warpstone_teleportdisc_equip",
["Teleport Disc|grenade_inspect"]="warpstone_teleportdisc_inspect",
["Teleport Disc|grenade_lob_finish"]="warpstone_teleportdisc_throw_finish",
["Teleport Disc|grenade_throw_finish"]="warpstone_teleportdisc_throw_finish",
["Temporal Permafrost|permafrost_equip"]="permafrost_temporalpermafrost_equip",
["Temporal Permafrost|permafrost_shoot1"]="permafrost_temporalpermafrost_shoot1",
["Temporal Ray|freezeray_shoot1"]="freezeray_temporalray_shoot1",
["The Shred|battleaxe_attack1"]="battleaxe_theshred_attack1",
["The Shred|battleaxe_attack2"]="battleaxe_theshred_attack2",
["The Shred|battleaxe_inspect"]="battleaxe_theshred_inspect",
["The Shred|battleaxe_spinattack"]="battleaxe_theshred_spinattack",
["Thunderpike|spear_attack1"]="spear_thunderpike_attack1",
["Thunderpike|spear_attack2"]="spear_thunderpike_attack1",
["Tiki Axe|battleaxe_attack1"]="battleaxe_tikiaxe_attack1",
["Tiki Axe|battleaxe_attack2"]="battleaxe_tikiaxe_attack2",
["Tiki Axe|battleaxe_equip"]="battleaxe_tikiaxe_equip",
["Tiki Axe|battleaxe_spinattack"]="battleaxe_tikiaxe_spinattack",
["Toaster|daggers_equip"]="daggers_toaster_equip",
["Toaster|daggers_inspect"]="daggers_toaster_inspect",
["Toaster|daggers_reload"]="daggers_toaster_equip",
["Toaster|daggers_shoot1"]="daggers_toaster_shoot1",
["Toaster|daggers_shoot2"]="daggers_toaster_shoot2",
["Toaster|fists_equip"]="daggers_toaster_equip",
["Toaster|fists_inspect"]="daggers_toaster_inspect_empty",
["Trumpet|warhorn_use"]="warhorn_trumpet_use",
["Violin Crossbow|crossbow_reload"]="crossbow_violincrossbow_reload",
["Violin Crossbow|crossbow_shoot1"]="crossbow_violincrossbow_shoot1",
["Void Pistols|energypistols_equip"]="energypistols_voidpistols_equip",
["Void Pistols|energypistols_inspect"]="energypistols_voidpistols_inspect",
["Void Pistols|energypistols_shoot1"]="energypistols_voidpistols_shoot1",
["Void Rifle|energyrifle_equip"]="energypistols_voidpistols_equip",
["Void Rifle|energyrifle_shoot1"]="energyrifle_voidrifle_shoot1",
["Warpeye|grenade_equip"]="warpstone_warpeye_equip",
["Warpeye|grenade_inspect"]="warpstone_warpeye_inspect",
["Warpeye|grenade_lob_finish"]="warpstone_warpeye_throw_finish",
["Warpeye|grenade_throw_finish"]="warpstone_warpeye_throw_finish",
["Warpstar|grenade_inspect"]="mute",
["Warpstar|grenade_lob_finish"]="grenade_cuddlebomb_lob_finish",
["Water Balloon|grenade_lob_start_pinpull"]="grenade_waterballoon_throw_start",
["Water Balloon|grenade_throw_start_pinpull"]="grenade_waterballoon_throw_start",
["Water Uzi|uzi_shoot1"]="uzi_wateruzi_shoot1",
["Web Shooters|grappler_inspect"]="grappler_webshooters_inspect",
["Whoopee Cushion|grenade_lob_start_pinpull"]="grenade_waterballoon_throw_start",
["Whoopee Cushion|grenade_throw_start_pinpull"]="grenade_waterballoon_throw_start",
["Wrapped Flare Gun|flaregun_equip"]="flaregun_wrappedflaregun_equip",
["Wrapped Freeze Ray|freezeray_equip"]="freezeray_wrappedfreezeray_equip",
["Wrapped Minigun|minigun_equip"]="minigun_wrappedminigun_equip",
["Wrapped Shorty|shorty_equip"]="freezeray_wrappedfreezeray_equip",
["Wrapped Shotgun|shotgun_equip"]="freezeray_wrappedfreezeray_equip",
}
SC_soundSeqLoop={["grenade_fizzbomb_throw_idle"]=0.8}
SC_soundSeqCD={["energypistols_enerkeypistols_shoot1"]=0.05,["energypistols_hydropistols_shoot1"]=0.05,["energypistols_hyperlaserguns_shoot1"]=0.05,["energypistols_solpistols_shoot1"]=0.05,["energypistols_soulpistols_shoot1"]=0.05,["energypistols_voidpistols_shoot1"]=0.05}
SC_universalClick={["rbxassetid://13158735106"]=true,["rbxassetid://13158734943"]=true,["rbxassetid://13158735037"]=true,["rbxassetid://13159969353"]=true}
SC_overridePrev={["Armature.001"]=true,["Balisong"]=true,["Keyblade"]=true,["Keylisong"]=true}
SC_emptyVariants={
["Arch Crossbow"]={inspect="crossbow_archcrossbow_inspect_empty"},
["Cruise Revolver"]={equip="revolver_cruiserevolver_equip_empty",idle="revolver_cruiserevolver_idle_empty",inspect="revolver_cruiserevolver_inspect_empty",sprint="revolver_cruiserevolver_sprint_empty"},
["Drum Gun"]={equip="assaultrifle_tommygun_equip_empty",idle="assaultrifle_tommygun_idle_empty",inspect="assaultrifle_tommygun_inspect_empty",sprint="assaultrifle_tommygun_sprint_empty"},
["Key Bow"]={inspect="bow_keybow_inspect_empty"},
["Keyvolver"]={equip="revolver_keyvolver_equip_empty",idle="revolver_keyvolver_idle_empty",inspect="revolver_keyvolver_inspect_empty",sprint="revolver_keyvolver_sprint_empty"},
["Peppergun"]={equip="revolver_peppergun_equip_empty",idle="revolver_peppergun_idle_empty",inspect="revolver_peppergun_inspect_empty",sprint="revolver_peppergun_sprint_empty"},
["Shotkey"]={inspect="shotgun_shotkey_inspect_empty"},
}
SC_emptySeq={["Arch Crossbow|crossbow_inspect"]="crossbow_archcrossbow_inspect_empty",["Cruise Revolver|revolver_equip"]="mute",["Cruise Revolver|revolver_idle"]="same",["Cruise Revolver|revolver_inspect"]="revolver_cruiserevolver_inspect_empty",["Cruise Revolver|revolver_sprint"]="same",["Drum Gun|assaultrifle_equip"]="same",["Drum Gun|assaultrifle_idle"]="same",["Drum Gun|assaultrifle_inspect"]="assaultrifle_tommygun_inspect",["Drum Gun|assaultrifle_sprint"]="same",["Key Bow|bow_inspect"]="bow_keybow_inspect_empty",["Keyvolver|revolver_equip"]="assaultrifle_akey47_equip",["Keyvolver|revolver_idle"]="same",["Keyvolver|revolver_inspect"]="revolver_keyvolver_inspect",["Keyvolver|revolver_sprint"]="same",["Peppergun|revolver_equip"]="revolver_peppergun_equip_empty",["Peppergun|revolver_idle"]="same",["Peppergun|revolver_inspect"]="revolver_peppergun_inspect",["Peppergun|revolver_sprint"]="same",["Shotkey|shotgun_inspect"]="shotgun_shotkey_inspect_empty"}
SC_sndSets={
["AKEY-47"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Arcade Claw"]={{trigger="rbxassetid://92178332551602",base={["rbxassetid://92178332551602"]=true},keepBase=false,skin={{id="rbxassetid://123453281089594",vol=1,pitch=0.9,pitchRand=0.2},{id="rbxassetid://88826254536827",vol=1.25,pitch=0.9,pitchRand=0.2}}},{trigger="rbxassetid://105623111691289",base={["rbxassetid://105623111691289"]=true},keepBase=false,skin={{id="rbxassetid://119983207340759",vol=1.25,pitch=0.9,pitchRand=0.2}}}},
["Arch Katana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://14776414133",vol=1.25,pitch=1.5,pitchRand=0.5},{id="rbxassetid://14776437962",vol=1,pitch=0.9,pitchRand=0.2},{id="rbxassetid://82797934287631",vol=1,pitch=0.9,pitchRand=0.2}}}},
["Bubblethrower"]={{trigger="rbxassetid://17209245422",base={["rbxassetid://17209245422"]=true},keepBase=false,skin={{id="rbxassetid://17209245422",vol=1,pitch=1},{id="rbxassetid://113753648748200",vol=1.125,pitch=1,pitchRand=0.1}}}},
["Crystal Katana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://14776414133",vol=1,pitch=1.5,pitchRand=0.5},{id="rbxassetid://14776437962",vol=0.875,pitch=0.9,pitchRand=0.2},{id="rbxassetid://76243116535648",vol=1.25,pitch=0.9,pitchRand=0.2}}}},
["Energy Shield"]={{trigger="rbxassetid://131693414206770",base={["rbxassetid://131693414206770"]=true},keepBase=false,skin={{id="rbxassetid://110086876051279",vol=1,pitch=0.9,pitchRand=0.2}}},{trigger="rbxassetid://113753363821942",base={["rbxassetid://113753363821942"]=true},keepBase=false,skin={{id="rbxassetid://127379863706205",vol=1,pitch=0.9,pitchRand=0.2}}}},
["Enerkey Pistols"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Enerkey Rifle"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Fishing Rod"]={{trigger="rbxassetid://92178332551602",base={["rbxassetid://92178332551602"]=true},keepBase=false,skin={{id="rbxassetid://71757681243259",vol=1.5,pitch=0.9,pitchRand=0.2}}},{trigger="rbxassetid://105623111691289",base={["rbxassetid://105623111691289"]=true},keepBase=false,skin={{id="rbxassetid://133299501943334",vol=1.5,pitch=0.9,pitchRand=0.2}}}},
["Genie Lamp"]={{trigger="rbxassetid://92178332551602",base={["rbxassetid://92178332551602"]=true},keepBase=false,skin={{id="rbxassetid://139881930563519",vol=1.5,pitch=1,pitchRand=0.1},{id="rbxassetid://119208207944073",vol=0.875,pitch=1,pitchRand=0.1}}},{trigger="rbxassetid://105623111691289",base={["rbxassetid://105623111691289"]=true},keepBase=false,skin={{id="rbxassetid://80351710007259",vol=1.5,pitch=1,pitchRand=0.1}}}},
["Key Spray"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Keyblade"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Keyshot"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Keyst Rifle"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Keytana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://14776414133",vol=1.25,pitch=1.5,pitchRand=0.5},{id="rbxassetid://14776437962",vol=1,pitch=0.9,pitchRand=0.2},{id="rbxassetid://110122962237431",vol=1.5,pitch=1.25,pitchRand=0.25}}}},
["Keyzi"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Lasso"]={{trigger="rbxassetid://92178332551602",base={["rbxassetid://92178332551602"]=true},keepBase=false,skin={{id="rbxassetid://125047201358688",vol=1.25,pitch=0.9,pitchRand=0.2}}},{trigger="rbxassetid://105623111691289",base={["rbxassetid://105623111691289"]=true},keepBase=false,skin={{id="rbxassetid://125047201358688",vol=1.25,pitch=1.4,pitchRand=0.2}}}},
["Lightning Bolt"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://18763556154",vol=1.25,pitch=1,pitchRand=0.25},{id="rbxassetid://14776437962",vol=1,pitch=0.9,pitchRand=0.2}}}},
["Masterpiece"]={{trigger="rbxassetid://131693414206770",base={["rbxassetid://131693414206770"]=true},keepBase=false,skin={{id="rbxassetid://134671375134755",vol=1,pitch=0.9,pitchRand=0.2}}}},
["New Year Katana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://14776414133",vol=0.75,pitch=1.5,pitchRand=0.5},{id="rbxassetid://14776437962",vol=0.75,pitch=0.9,pitchRand=0.2},{id="rbxassetid://76137984414279",vol=1.25,pitch=0.9,pitchRand=0.2}}}},
["Pixel Flamethrower"]={{trigger="rbxassetid://17209245422",base={["rbxassetid://17209245422"]=true},keepBase=false,skin={{id="rbxassetid://17772394926",vol=1,pitch=1}}}},
["Pixel Katana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://103220108305486",vol=1.25,pitch=1,pitchRand=0.25},{id="rbxassetid://127511989334071",vol=1,pitch=0.9,pitchRand=0.2}}}},
["RPKEY"]={{trigger="rbxassetid://13949557885",base={["rbxassetid://13949557885"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2.1}}},{trigger="rbxassetid://13949557844",base={["rbxassetid://13949557844"]=true},keepBase=true,skin={{id="rbxassetid://96253147006478",vol=0.375,pitch=2}}}},
["Riptide Katana"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://14776414133",vol=1,pitch=1.5,pitchRand=0.5},{id="rbxassetid://14776437962",vol=0.75,pitch=0.9,pitchRand=0.2},{ids={"rbxassetid://78366036290786","rbxassetid://94469349981552"},vol=1.25,pitch=1,pitchRand=0.25}}}},
["Saber"]={{trigger="rbxassetid://14776414133",base={["rbxassetid://14776414133"]=true,["rbxassetid://14776437962"]=true},keepBase=false,skin={{id="rbxassetid://17640978084",vol=1.75,pitch=0.9,pitchRand=0.2}}}},
["Tombstone Shield"]={{trigger="rbxassetid://131693414206770",base={["rbxassetid://131693414206770"]=true},keepBase=false,skin={{id="rbxassetid://126398565710312",vol=1,pitch=0.9,pitchRand=0.2}}},{trigger="rbxassetid://113753363821942",base={["rbxassetid://113753363821942"]=true},keepBase=false,skin={{id="rbxassetid://90752806876857",vol=1,pitch=0.9,pitchRand=0.2}}}},
["Web Shooters"]={{trigger="rbxassetid://92178332551602",base={["rbxassetid://92178332551602"]=true},keepBase=false,skin={{id="rbxassetid://100300369951636",vol=1.25,pitch=1,pitchRand=0.1},{id="rbxassetid://131248992892383",vol=1.25,pitch=1,pitchRand=0.1}}},{trigger="rbxassetid://105623111691289",base={["rbxassetid://105623111691289"]=true},keepBase=false,skin={{id="rbxassetid://97538682393106",vol=1.25,pitch=1,pitchRand=0.1}}}},
}
SC_loopSwaps={
["Bubblethrower"]={["rbxassetid://17209245734"]={{id="rbxassetid://100941596743597",vol=1.5,pitch=1}}},
["Extinguisher"]={["rbxassetid://17209245734"]={{id="rbxassetid://17209245734",vol=0.5,pitch=1.5}},__extra={{after="rbxassetid://17209245734",sounds={{id="rbxassetid://85294603652818",vol=1.5,pitch=1}}}}},
["Fighter Jet"]={["rbxassetid://17246880027"]={{id="rbxassetid://17246880027",vol=8.75,pitch=0.75}},["rbxassetid://17251084003"]={{id="rbxassetid://17251084003",vol=0.5,pitch=0.75}}},
["Glitterthrower"]={["rbxassetid://17209245734"]={{id="rbxassetid://17209245734",vol=1.25,pitch=1}},__extra={{after="rbxassetid://17209245734",sounds={{id="rbxassetid://129124742663895",vol=2,pitch=1.25}}}}},
["Keythrower"]={["rbxassetid://17209245734"]={{id="rbxassetid://17209245734",vol=1,pitch=1}},__extra={{after="rbxassetid://17209245734",sounds={{id="rbxassetid://129124742663895",vol=2.25,pitch=2}}}}},
["Lasergun 3000"]={["rbxassetid://17246880027"]={{id="rbxassetid://17722581026",vol=0.75,pitch=1}},__extra={{after="rbxassetid://17246880027",sounds={{id="rbxassetid://17722580791",vol=0.75,pitch=1},{id="rbxassetid://17722580585",vol=0.75,pitch=1}}}},["rbxassetid://17251084003"]={{id="rbxassetid://17722633119",vol=0.25,pitch=1}}},
["Mega Drill"]={["rbxassetid://16359327230"]={{id="rbxassetid://16359327230",vol=0.75,pitch=1.25,shift=0.625}},__extra={{after="rbxassetid://16359327230",sounds={{id="rbxassetid://16359327230",vol=0.5,pitch=1.2,shift=0.5}}}}},
["Pixel Flamethrower"]={["rbxassetid://17209245734"]={{id="rbxassetid://17772394725",vol=2,pitch=1.25}}},
["Pixel Minigun"]={["rbxassetid://17246880027"]={{id="rbxassetid://112116120783481",vol=8.75,pitch=1}},["rbxassetid://17251084003"]={{id="rbxassetid://111731354794881",vol=0.5,pitch=1}}},
["Snowblower"]={["rbxassetid://17209245734"]={{id="rbxassetid://89834210702442",vol=0.75,pitch=1}},__extra={{after="rbxassetid://17209245734",sounds={{id="rbxassetid://115412300262585",vol=1,pitch=1}}}}},
}
SC_chargeLayers={
["Balloon Bow"]={{id="rbxassetid://17803360572",vol=1,pitch=1,pitchRandPer=0.1}},
["Bat Bow"]={{id="rbxassetid://117872201487330",vol=0.5,pitch=0.5,pitchPer=0.1}},
["Beloved Bow"]={{id="rbxassetid://98081733365737",vol=0.5,pitch=1,pitchPer=0.1},{id="rbxassetid://106485622539697",vol=0.375,pitch=1.25,pitchRand=0.25,minLevel=4}},
["Key Bow"]={{id="rbxassetid://90757583550672",vol=0.5,pitch=1.25,pitchPer=0.25},{id="rbxassetid://90757583550672",vol=0.125,pitch=1}},
["Palm Bow"]={{id="rbxassetid://113094896439924",vol=1,pitch=1,pitchPer=0.1}},
}
SC_chargeColors={
["Key Bow"]={{191,191,191},{250,228,116},{248,214,44},{229,192,6}},
}
SC_tracerColors={
["AKEY-47"]={255,218,155},
["Aqua Burst"]={75,192,255},
["Arch Crossbow"]={8,255,152},
["Batblade"]={255,0,0},
["Blaster"]={83,255,137},
["Boneblade"]={255,255,255},
["Bubble Distortion"]={155,217,255},
["Bubble Shorty"]={155,217,255},
["Crossbone"]={255,255,255},
["Cruise Revolver"]={53,194,255},
["Cyber Distortion"]={112,222,255},
["Demon Shorty"]={255,0,0},
["Demon Uzi"]={255,0,0},
["Electro Rifle"]={123,215,255},
["Electro Uzi"]={123,215,255},
["Event Horizon"]={198,99,255},
["Exogourd"]={255,165,39},
["Experiment D15"]={208,255,0},
["Gumball Handgun"]={223,160,255},
["Key Spray"]={255,218,155},
["Keyblade"]={255,218,155},
["Keyst Rifle"]={255,218,155},
["Keyvolver"]={255,218,155},
["Keyzi"]={255,218,155},
["Lasergun 3000"]={255,0,0},
["Magma Distortion"]={255,109,24},
["Midnight Festive Exogun"]={22,5,255},
["Mimic Wildcat"]={255,255,255},
["Money Gun"]={0,255,0},
["Pearl Exogun"]={255,215,246},
["Pearl Rifle"]={255,215,246},
["Permasand"]={255,243,116},
["Plasma Distortion"]={119,29,255},
["Plasma Wildcat"]={149,43,255},
["Ray Gun"]={255,204,0},
["Repulsor"]={55,218,255},
["Sand Bullpup Burst"]={255,243,116},
["Sandgun"]={255,243,116},
["Shadow Wildcat"]={255,255,255},
["Shotkey"]={255,218,155},
["Singularity"]={190,99,255},
["Sleighstortion"]={255,208,39},
["Spectral Burst"]={56,255,112},
["Spider Crossbow"]={255,0,0},
["Spray Bottle"]={75,192,255},
["Starforge Permafrost"]={113,162,253},
["Temporal Permafrost"]={255,119,0},
["Water Uzi"]={20,161,255},
["Wondergun"]={55,218,255},
["Xenofrost"]={138,255,48},
}
SC_hitmarker={
["Boxing Gloves"]={mode="replaceNonHead",id="rbxassetid://17650289572",vol=1.5,pitch=1.25,pitchRand=0.25},
["Clown Hammer"]={mode="add",extra={{id="rbxassetid://84868739299715",vol=1.25,pitch=1,pitchRand=0.25}}},
["Cursed Daggers"]={mode="add",extra={{id="rbxassetid://96571931025850",vol=1.25,pitch=1,pitchRand=0.25},{id="rbxassetid://106523082492142",vol=1,pitch=1.75,pitchRand=0.25,headshot=true}}},
["Fists of Hurt"]={mode="replaceNonHead",id="rbxassetid://88497957004619",vol=1.5,pitch=0.75,pitchRand=0.25},
}
SC_SLAM={
["Ban Hammer"]={volScale=0.5,D={{"rbxassetid://10730819",2,0.25,0.9,0.2}}},
["Clown Hammer"]={volScale=1,D={{"rbxassetid://84868739299715",1.25,0.25,0.75,0.125}}},
["Starforge Maul"]={volScale=0.75,D={{"rbxassetid://122278439418848",1.25,0.125,0.9,0.2},{"rbxassetid://118428196202943",1.25,0.125,0.95,0.1}}},
}
SC_flashTbl={
["Camera"]={mode="add",id="rbxassetid://18763877246",vol=1.25},
["Disco Ball"]={mode="add",id="rbxassetid://17643323391",vol=1},
["Lightbulb"]={mode="add",id="rbxassetid://137109782386847",vol=2},
["Pixel Flashbang"]={mode="replace",id="rbxassetid://94088948330527",vol=1},
}
SC_worldSwapTbl={
["Snowball Gun"]={["rbxassetid://16835701807"]={id="rbxassetid://11800684590",vol=0.5,pitch=0.9,pitchRand=0.2}},
}
function SC_applySoundGroup(s)
-- every sound the game creates goes through Utility.CreateSound which assigns
-- SoundService.Master.Other (Utility.GetSoundGroup default). Without the group our
-- replayed sounds ignore the player's Master/SFX volume settings (5x too loud at Master=20%).
if not s or not s:IsA("Sound") or s.SoundGroup then return end
if SC_sgOther == nil then SC_sgOther = game:GetService("SoundService"):FindFirstChild("Other", true) or false end
if SC_sgOther then s.SoundGroup = SC_sgOther end
end
SC_sndSetLast={}
SC_loopSwapState={}
SC_ammoEmpty={}
-- ===== per-animation sound context (multi-sound skins, layered/extra sounds, muted leftovers) =====
local SC_animHist = {}
local SC_Debris = game:GetService("Debris")
-- looped idle callbacks (grenade_keynade_idle, knife_birthdaycandle_idle, ...) do `CreateSound(...).Looped = true`;
-- the game stops those by destroying the ClientItem's sound children on StopAnimation/unequip. our layered extras are
-- separate instances, so we track them per weapon+animation and stop them ourselves.
local SC_LOOPED_IDS = agl or {}  -- sound ids that skin callbacks mark Looped (gen from SoundCallbacks)
local SC_extraLive = {}   -- weapon -> { {snd=, key=} }
local function SC_stopExtras(ix, key)
local lst = SC_extraLive[ix]
if not lst then return end
for i = #lst, 1, -1 do
local e = lst[i]
if (not key or e.key == key) or not e.snd.Parent then
pcall(function() e.snd:Stop() e.snd:Destroy() end)
table.remove(lst, i)
end
end
end
local function SC_playExtra(template, id, parent, ix, key)
local c = template and template:Clone() or Instance.new("Sound")
c.SoundId = id
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
-- looped when the skin callback sets .Looped (known ids) or when it is an idle/loop/charge animation layer
-- (base idles are silent, so any play-on-anim sound for *_idle / *_loop / *_charge is a held loop by construction)
local looped = SC_LOOPED_IDS[id] == true or (key ~= nil and (key:match("_idle$") or key:match("_loop$") or key:match("_charge$")) ~= nil)
c.Looped = looped
c.Parent = parent
task.defer(function() pcall(function() c:Play() end) end)
if looped and ix then
SC_extraLive[ix] = SC_extraLive[ix] or {}
table.insert(SC_extraLive[ix], {snd = c, key = key})
else
SC_Debris:AddItem(c, 15)
end
end
SC_lastShotT = 0
local function SC_syncWeaponMap(ix)
if not ix then return end
as = ix
for k2 in next, az do az[k2] = nil end
local gx = ai.ActiveSkins[ix]
local gf = gx and ag[gx]
if gf then for base, fw in next, gf do az[base] = fw end end
end
function SC_noteAnim(ix, key, track)
if ix and key and (not key:match("_idle$") or not as) then
if as ~= ix then SC_syncWeaponMap(ix) end
end
if key:find("shoot", 1, true) and ix == as then SC_lastShotT = tick() end
local h = SC_animHist[ix]
if not h then h = {}; SC_animHist[ix] = h end
local entry = {key = key, t = tick(), track = track, played = {}}
h[#h + 1] = entry
if #h > 12 then table.remove(h, 1) end
-- ViewModelAnimator.PlayAnimation never stops the idle track for sprint/shoot (only "last action" tracks), so a
-- held loop keeps humming through those like the game; we only restart it when the SAME animation replays.
SC_stopExtras(ix, key)
local gx = ai.ActiveSkins[ix]
local pl = gx and agp[gx] and agp[gx][key]
if pl then
local parent = workspace.CurrentCamera or workspace
for _, id in ipairs(pl) do
local c = Instance.new("Sound")
c.Volume = SC_LOOPED_IDS[id] and 0.1 or 0.6
SC_playExtra(c, id, parent, ix, key)
c:Destroy()
end
if track then
track.Stopped:Once(function() SC_stopExtras(ix, key) end)
end
end
return entry
end
function SC_stopAllExtras(ix) SC_stopExtras(ix, nil) end
local function SC_lookupSound(ix, gx, soundId)
local per = ags[gx]
local h = SC_animHist[ix]
local now = tick()
if h then
-- Pass 1: currently playing or just-started non-idle/non-sprint action tracks
for i = #h, 1, -1 do
local e = h[i]
if now - e.t > 6 then break end
local k2 = e.key
local isPassive = k2 and (k2:match("_idle$") or k2:match("_sprint$"))
local alive = (not e.track) or e.track.IsPlaying or (now - e.t < 0.2)
if not isPassive and alive then
if e.muteAllBase then
local set = k2 and SC_baseAnimSounds and SC_baseAnimSounds[k2]
if not set or set[soundId] then return "", nil, e end
end
local mp = per and per[k2]
if mp then
local adds = mp.__add and mp.__add[soundId]
local rep = mp[soundId]
if rep ~= nil or adds then return rep, adds, e end
end
end
end
-- Pass 2: any recent history entry whose track has not been superseded
for i = #h, 1, -1 do
local e = h[i]
if now - e.t > 6 then break end
local alive = (not e.track) or e.track.IsPlaying or (now - e.t < 0.25)
if alive then
local mp = per and per[e.key]
if mp then
local adds = mp.__add and mp.__add[soundId]
local rep = mp[soundId]
if rep ~= nil or adds then return rep, adds, e end
end
end
end
end
-- Pass 3: fallback when ChildAdded fires on frame 0 before AnimationPlayed pushes to SC_animHist
if per then
for k2, mp in pairs(per) do
if k2:find("shoot", 1, true) or k2:find("attack", 1, true) or k2:find("quickshot", 1, true) then
local adds = mp.__add and mp.__add[soundId]
local rep = mp[soundId]
if rep ~= nil or adds then return rep, adds, {key = k2, t = now, played = {}} end
end
end
for k2, mp in pairs(per) do
local adds = mp.__add and mp.__add[soundId]
local rep = mp[soundId]
if rep ~= nil or adds then return rep, adds, {key = k2, t = now, played = {}} end
end
end
return nil, nil, nil
end
function SC_onSound(fc, ix, flat)
if fc:GetAttribute("SC_Extra") then return end
if SC_syncFromAnimators then pcall(SC_syncFromAnimators, fc.SoundId) end
ix = as or ix
if not ix then return end
local gx = ai.ActiveSkins[ix]
if not gx then return end
flat = ag[gx] or flat
local id = fc.SoundId
-- (2026 patch) module-level skin sounds: positional loop swaps (flamethrower/minigun/chainsaw)
do
local swAll = SC_loopSwaps and SC_loopSwaps[gx]
local sw = swAll and swAll[id]
if sw then
local ck = gx .. "|" .. id
local now = tick()
local stt = SC_loopSwapState[ck]
if not stt or now - (stt.t or 0) > 1.5 then stt = {cnt = 0, t = now}; SC_loopSwapState[ck] = stt end
stt.cnt = stt.cnt + 1
stt.t = now
local e = sw[stt.cnt]
if e then
fc.SoundId = e.id
if e.vol then fc.Volume = e.vol + (e.volRand or 0) * math.random() end
if e.pitch and e.pitch ~= 1 then fc.PlaybackSpeed = fc.PlaybackSpeed * (e.pitch + (e.pitchRand or 0) * math.random()) end
if e.shift then local ps = Instance.new("PitchShiftSoundEffect") ps.Octave = e.shift ps.Parent = fc end
if stt.cnt == 1 and swAll.__extra then
for _, ex in ipairs(swAll.__extra) do
if ex.after == id then
for _, xv in ipairs(ex.sounds) do
local c = Instance.new("Sound")
c.SoundId = xv.id
c.Looped = true
c.PlaybackSpeed = xv.pitch or 1
if xv.shift then local ps2 = Instance.new("PitchShiftSoundEffect") ps2.Octave = xv.shift ps2.Parent = c end
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
c.Parent = fc.Parent
local ratio = (xv.vol or 1) / (e.vol or 1)
local pratio = (xv.pitch or 1) / (e.pitch or 1)
task.defer(function() pcall(function() c:Play() end) end)
task.spawn(function()
while fc and fc.Parent and c and c.Parent do
c.Volume = fc.Volume * ratio
c.PlaybackSpeed = fc.PlaybackSpeed * pratio
if not fc.IsPlaying and tick() - now > 0.6 then break end
task.wait(0.08)
end
pcall(function() c:Stop() c:Destroy() end)
end)
end
end
end
end
else
fc.Volume = 0
pcall(function() fc:Stop() end)
end
return
end
end
-- (2026 patch) module-level one-shot sets (grappler / katana deflect / shields / airblast / key aim jingle)
do
local sets = SC_sndSets and SC_sndSets[gx]
if sets then
for _, st in ipairs(sets) do
if st.base[id] then
if st.trigger == id then
local key = gx .. "|" .. id
local now = tick()
if now - (SC_sndSetLast[key] or 0) > 0.25 then
SC_sndSetLast[key] = now
for _, e in ipairs(st.skin) do
local c = Instance.new("Sound")
c.SoundId = e.ids and e.ids[math.random(#e.ids)] or e.id
c.Volume = (e.vol or 1) + (e.volRand or 0) * math.random()
c.PlaybackSpeed = (e.pitch or 1) + (e.pitchRand or 0) * math.random()
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
c.Parent = fc.Parent
task.defer(function() pcall(function() c:Play() end) end)
SC_Debris:AddItem(c, 10)
end
end
end
if not st.keepBase then
fc.Volume = 0
pcall(function() fc:Stop() end)
end
return
end
end
end
end
-- (2026 patch) bow charge-level layers + Key Bow charge color (base ding pitch encodes level)
if id == "rbxassetid://13744359504" then
local level = math.clamp(math.floor((fc.PlaybackSpeed - 0.75) / 0.25 + 0.5), 0, 4)
local layers = SC_chargeLayers and SC_chargeLayers[gx]
if layers then
for _, L in ipairs(layers) do
if not L.minLevel or level >= L.minLevel then
local c = Instance.new("Sound")
c.SoundId = L.id
c.Volume = L.vol or 1
c.PlaybackSpeed = (L.pitch or 1) + (L.pitchPer or 0) * level + ((L.pitchRand or 0) + (L.pitchRandPer or 0) * level) * math.random()
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
c.Parent = fc.Parent
task.defer(function() pcall(function() c:Play() end) end)
SC_Debris:AddItem(c, 10)
end
end
end
local cols = SC_chargeColors and SC_chargeColors[gx]
if cols then
local cc2 = cols[level + 1] or cols[#cols]
if cc2 and SC_vmsGlobal and SC_vmsGlobal[ix] and SC_vmsGlobal[ix].ew then
local em = SC_vmsGlobal[ix].ew:FindFirstChild("_bow_charge", true)
if em then
for _, d in ipairs(em:GetDescendants()) do
if d:IsA("ParticleEmitter") then d.Color = ColorSequence.new(Color3.fromRGB(cc2[1], cc2[2], cc2[3])) end
end
if em:IsA("ParticleEmitter") then em.Color = ColorSequence.new(Color3.fromRGB(cc2[1], cc2[2], cc2[3])) end
end
end
end
end
local rep, adds, entry = SC_lookupSound(ix, gx, id)
if rep == nil and not adds then
rep = flat and flat[id]
end
local animKey = entry and entry.key
if adds then
local isShoot = (animKey == nil) or (animKey:find("shoot", 1, true) ~= nil) or (animKey:find("attack", 1, true) ~= nil) or (animKey:find("quickshot", 1, true) ~= nil)
for _, extra in ipairs(adds) do
if isShoot or not entry or not entry.played[extra] then
if entry and not isShoot then entry.played[extra] = true end
SC_playExtra(fc, extra, fc.Parent, ix, animKey)
end
end
end
if rep == "" then
fc.Volume = 0
pcall(function() fc:Stop() end)
elseif rep then
fc.SoundId = rep
end
end
local SC_COS = {Skin = {}, Charm = {}, Wrap = {}}
do local S, C, W = SC_COS.Skin, SC_COS.Charm, SC_COS.Wrap
-- (2026 patch) new cosmetics from live CosmeticLibrary
S["Elf's Gunblade"]={I="Gunblade"}
S["Bag o' Money"]={I="Satchel"}
S["Towerstone Wildcat"]={I="Wildcat"}
S["Towerstone Fists"]={I="Fists"}
S["Gravelight"]={I="Spear"}
S["Jack O'Thrower"]={I="Flamethrower"}
S["Xenofrost"]={I="Permafrost"}
S["Mimic Wildcat"]={I="Wildcat"}
S["Don't Press"]={I="Subspace Tripmine"}
S["Pot o' Keys"]={I="Subspace Tripmine"}
S["Karambat"]={I="Knife"}
S["Batnade"]={I="Grenade"}
S["Slingshotula"]={I="Slingshot"}
S["Batblade"]={I="Gunblade"}
S["Cursed Daggers"]={I="Daggers"}
S["Jeremiah"]={I="Maul"}
S["Web Shooters"]={I="Grappler"}
S["Spider Crossbow"]={I="Crossbow"}
S["Shadow Wildcat"]={I="Wildcat"}
C["RIA25 Best Shooter"]={}
C["RIA26 Best Shooter"]={}
C["Incublox"]={}
C["RODNY"]={}
C["Gargoyle Head"]={}
C["Jerm"]={}
C["Bat Wing"]={}
W["Conduction"]={}
W["Nightmare"]={}
W["Brewery"]={}
W["Ravensoul"]={}
W["Bat Flock"]={}
W["Red Moon"]={}
W["Rivalry"]={}
W["Scribble"]={}
W["Net"]={}
W["Egg Fried Rice"]={}
W["Only Six"]={}
W["Accretion"]={}
W["Eruption"]={}
W["Ultrablue"]={}
W["Arcane"]={}
W["Invisible"]={}
W["Limefire"]={}
W["Peridot"]={}
W["Pixel Light"]={}
W["Ultra Zed"]={}
W["Virus"]={}
W["Chromatic"]={}
W["TV Static"]={}
S["10B Visits"]={I="Assault Rifle"}
S["AK-47"]={I="Assault Rifle"}
S["AKEY-47"]={I="Assault Rifle"}
S["Augmented Rifle"]={I="Assault Rifle"}
S["Aces"]={I="Daggers"}
S["Advanced Satchel"]={I="Satchel"}
S["Air Horn"]={I="War Horn"}
S["Anchor"]={I="Scythe"}
S["Apex Pistols"]={I="Energy Pistols"}
S["Apex Rifle"]={I="Energy Rifle"}
S["Aqua Burst"]={I="Burst Rifle"}
S["Arcane Warper"]={I="Warper"}
S["Arch Crossbow"]={I="Crossbow"}
S["Arch Katana"]={I="Katana"}
S["Arch Molotov"]={I="Molotov"}
S["Arch Uzi"]={I="Uzi",H=true}
S["Armature.001"]={I="Knife",H=true}
S["Bag o\\' Money"]={I="Satchel"}
S["Balance"]={I="Smoke Grenade"}
S["Balisong"]={I="Knife"}
S["Balloon Axe"]={I="Battle Axe"}
S["Balloon Bow"]={I="Bow"}
S["Balloon Launcher"]={I="Grenade Launcher"}
S["Balloon Shorty"]={I="Shorty"}
S["Balloon Shotgun"]={I="Shotgun"}
S["Ban Axe"]={I="Battle Axe"}
S["Ban Hammer"]={I="Maul"}
S["Banana Flare"]={I="Flare Gun"}
S["Bat Bow"]={I="Bow"}
S["Bat Daggers"]={I="Daggers"}
S["Bat Scythe"]={I="Scythe"}
S["Beach Ball"]={I="Smoke Grenade"}
S["Beloved Bow"]={I="Bow"}
S["Birthday Candle"]={I="Knife"}
S["Blaster"]={I="Handgun"}
S["Blobsaw"]={I="Chainsaw"}
S["Boba Gun"]={I="Paintball Gun"}
S["Boneblade"]={I="Gunblade"}
S["Boneclaw Horn"]={I="War Horn"}
S["Boneclaw Revolver"]={I="Revolver"}
S["Boneclaw Rifle"]={I="Assault Rifle"}
S["Boneclaw Spray"]={I="Spray"}
S["Boneshot"]={I="Slingshot"}
S["Bounce House"]={I="Jump Pad"}
S["Box of Chocolates"]={I="Medkit"}
S["Boxing Gloves"]={I="Fists"}
S["Brain Gun"]={I="Paintball Gun"}
S["Brass Knuckles"]={I="Fists"}
S["Briefcase"]={I="Medkit"}
S["Broken Hearts"]={I="Daggers"}
S["Broken Surfboard"]={I="Riot Shield"}
S["Broomstick"]={I="Shotgun"}
S["Bubble Distortion"]={I="Distortion"}
S["Bubble Ray"]={I="Freeze Ray"}
S["Bubble Shorty"]={I="Shorty"}
S["Bubbler"]={I="Warper"}
S["Bubblethrower"]={I="Flamethrower"}
S["Bucket of Candy"]={I="Medkit"}
S["Bug Net"]={I="Scythe",H=true}
S["Buzzsaw"]={I="Chainsaw"}
S["Cactus Shotgun"]={I="Shotgun"}
S["Caladbolg"]={I="Knife"}
S["Camera"]={I="Flashbang"}
S["Campfire Crossbow"]={I="Crossbow"}
S["Campfire Sniper"]={I="Sniper"}
S["Campfire Spray"]={I="Spray"}
S["Campfire Stick"]={I="Molotov"}
S["Candy Cane"]={I="Knife"}
S["Cannon Shorty"]={I="Shorty"}
S["Cerulean Axe"]={I="Battle Axe"}
S["Chancla"]={I="Knife"}
S["Chark Kebab"]={I="Spear"}
S["Coconut Launcher"]={I="Grenade Launcher"}
S["Coffee"]={I="Molotov"}
S["Compound Bow"]={I="Bow"}
S["Cookies"]={I="Daggers"}
S["Cooler"]={I="Freeze Ray"}
S["Crab Claws"]={I="Fists"}
S["Crossbone"]={I="Crossbow"}
S["Crude Gunblade"]={I="Gunblade"}
S["Cruise Revolver"]={I="Revolver"}
S["Cryo Scythe"]={I="Scythe"}
S["Crystal Daggers"]={I="Daggers"}
S["Crystal Katana"]={I="Katana"}
S["Crystal Scythe"]={I="Scythe"}
S["Cuddle Bomb"]={I="Grenade"}
S["Cupcake Launcher"]={I="RPG"}
S["Cutlass"]={I="Katana"}
S["Cyber Distortion"]={I="Distortion"}
S["Cyber Warpstone"]={I="Warpstone"}
S["DIY Tripmine"]={I="Subspace Tripmine"}
S["Demon Shorty"]={I="Shorty"}
S["Demon Uzi"]={I="Uzi"}
S["Desert Eagle"]={I="Revolver"}
S["Dev-in-the-Box"]={I="Subspace Tripmine"}
S["Disco Ball"]={I="Flashbang"}
S["Don\\'t Press"]={I="Subspace Tripmine"}
S["Door"]={I="Riot Shield"}
S["Dream Bow"]={I="Bow"}
S["Ducky Uzi"]={I="Uzi"}
S["Dynamite"]={I="Grenade"}
S["Dynamite Gun"]={I="Flare Gun"}
S["Electro Rifle"]={I="Burst Rifle"}
S["Electro Uzi"]={I="Uzi"}
S["Electropunk Distortion"]={I="Distortion"}
S["Electropunk Warper"]={I="Warper"}
S["Electropunk Warpstone"]={I="Warpstone"}
S["Elf\\'s Gunblade"]={I="Gunblade"}
S["Emoji Cloud"]={I="Smoke Grenade"}
S["Energy Shield"]={I="Riot Shield"}
S["Event Horizon"]={I="Sniper"}
S["Evil Trident"]={I="Katana"}
S["Exogourd"]={I="Exogun"}
S["Experiment D15"]={I="Distortion"}
S["Experiment W4"]={I="Warper"}
S["Extinguisher"]={I="Flamethrower"}
S["Eyeball"]={I="Smoke Grenade"}
S["Eyething Sniper"]={I="Sniper"}
S["Bullpup Burst"]={I="Burst Rifle"}
S["Festive Buzzsaw"]={I="Chainsaw"}
S["Festive Fists"]={I="Fists"}
S["Fighter Jet"]={I="Minigun"}
S["Firework Gun"]={I="Flare Gun"}
S["Firework Launcher"]={I="RPG"}
S["Fist"]={I="Fists"}
S["Fists of Hurt"]={I="Fists"}
S["Fizz Bomb"]={I="Grenade"}
S["Flamingo Floatie"]={I="Jump Pad"}
S["Frost Warper"]={I="Warper"}
S["Frostbite Bow"]={I="Bow"}
S["Frostbite Crossbow"]={I="Crossbow"}
S["Frozen Grenade"]={I="Grenade"}
S["Garden Shovel"]={I="Trowel"}
S["Gearnade Launcher"]={I="Grenade Launcher"}
S["Giant Pencil"]={I="Spear"}
S["Giant Popsicle"]={I="Maul"}
S["Gingerbread Augmented Rifle"]={I="Assault Rifle"}
S["Gingerbread Handgun"]={I="Handgun"}
S["Gingerbread Sniper"]={I="Sniper"}
S["Glitter Warper"]={I="Warper"}
S["Glitterthrower"]={I="Flamethrower"}
S["Glorious Assault Rifle"]={I="Assault Rifle"}
S["Glorious Battle Axe"]={I="Battle Axe"}
S["Glorious Bow"]={I="Bow"}
S["Glorious Burst Rifle"]={I="Burst Rifle"}
S["Glorious Chainsaw"]={I="Chainsaw"}
S["Glorious Crossbow"]={I="Crossbow"}
S["Glorious Daggers"]={I="Daggers"}
S["Glorious Distortion"]={I="Distortion"}
S["Glorious Energy Pistols"]={I="Energy Pistols"}
S["Glorious Energy Rifle"]={I="Energy Rifle"}
S["Glorious Exogun"]={I="Exogun"}
S["Glorious Fists"]={I="Fists"}
S["Glorious Flamethrower"]={I="Flamethrower"}
S["Glorious Flare Gun"]={I="Flare Gun"}
S["Glorious Flashbang"]={I="Flashbang"}
S["Glorious Freeze Ray"]={I="Freeze Ray"}
S["Glorious Grappler"]={I="Grappler"}
S["Glorious Grenade"]={I="Grenade"}
S["Glorious Grenade Launcher"]={I="Grenade Launcher"}
S["Glorious Gunblade"]={I="Gunblade"}
S["Glorious Handgun"]={I="Handgun"}
S["Glorious Jump Pad"]={I="Jump Pad"}
S["Glorious Katana"]={I="Katana"}
S["Glorious Knife"]={I="Knife"}
S["Glorious Maul"]={I="Maul"}
S["Glorious Medkit"]={I="Medkit"}
S["Glorious Minigun"]={I="Minigun"}
S["Glorious Molotov"]={I="Molotov"}
S["Glorious Paintball Gun"]={I="Paintball Gun"}
S["Glorious Permafrost"]={I="Permafrost"}
S["Glorious RPG"]={I="RPG"}
S["Glorious Revolver"]={I="Revolver"}
S["Glorious Riot Shield"]={I="Riot Shield"}
S["Glorious Satchel"]={I="Satchel"}
S["Glorious Scythe"]={I="Scythe"}
S["Glorious Shorty"]={I="Shorty"}
S["Glorious Shotgun"]={I="Shotgun"}
S["Glorious Slingshot"]={I="Slingshot"}
S["Glorious Smoke Grenade"]={I="Smoke Grenade"}
S["Glorious Sniper"]={I="Sniper"}
S["Glorious Spear"]={I="Spear"}
S["Glorious Spray"]={I="Spray"}
S["Glorious Subspace Tripmine"]={I="Subspace Tripmine"}
S["Glorious Trowel"]={I="Trowel"}
S["Glorious Uzi"]={I="Uzi"}
S["Glorious War Horn"]={I="War Horn"}
S["Glorious Warper"]={I="Warper"}
S["Glorious Warpstone"]={I="Warpstone"}
S["Goalpost"]={I="Slingshot"}
S["Gum Ray"]={I="Freeze Ray"}
S["Gumball Handgun"]={I="Handgun"}
S["Gunsaw"]={I="Gunblade"}
S["Hacker Pistols"]={I="Energy Pistols"}
S["Hacker Rifle"]={I="Energy Rifle"}
S["Hand Gun"]={I="Handgun"}
S["Handsaws"]={I="Chainsaw"}
S["Harp"]={I="Slingshot"}
S["Harpoon Crossbow"]={I="Crossbow"}
S["Hazard Sign"]={I="Subspace Tripmine"}
S["Hot Coals"]={I="Molotov"}
S["Hotel Bell"]={I="Warper"}
S["Hourglass"]={I="Smoke Grenade"}
S["Hydro Pistols"]={I="Energy Pistols"}
S["Hydro Rifle"]={I="Energy Rifle"}
S["Hyper Gunblade"]={I="Gunblade"}
S["Hyper Shotgun"]={I="Shotgun"}
S["Hyper Sniper"]={I="Sniper"}
S["Hyperlaser Guns"]={I="Energy Pistols"}
S["Ice Cream"]={I="Medkit"}
S["Ice Maul"]={I="Maul"}
S["Ice Permafrost"]={I="Permafrost"}
S["Jack O\\'Thrower"]={I="Flamethrower"}
S["Jingle Grenade"]={I="Grenade"}
S["Jolly Man"]={I="Jump Pad"}
S["Karambit"]={I="Knife"}
S["Ketchup Gun"]={I="Paintball Gun"}
S["Key Bow"]={I="Bow"}
S["Key Spray"]={I="Spray"}
S["Keyblade"]={I="Gunblade"}
S["Keylisong"]={I="Knife"}
S["Keynade"]={I="Grenade"}
S["Keynais"]={I="Daggers"}
S["Keyper"]={I="Sniper"}
S["Keyrambit"]={I="Knife"}
S["Keyshot"]={I="Slingshot"}
S["Keyst Rifle"]={I="Burst Rifle"}
S["Keytana"]={I="Katana"}
S["Keythe"]={I="Scythe"}
S["Keythrower"]={I="Flamethrower"}
S["Keyttle Axe"]={I="Battle Axe"}
S["Keyvolver"]={I="Revolver"}
S["Keyzi"]={I="Uzi"}
S["Kraken Sniper"]={I="Sniper"}
S["Lamethrower"]={I="Flamethrower"}
S["Laptop"]={I="Medkit"}
S["Lasergun 3000"]={I="Minigun"}
S["Lasso"]={I="Grappler"}
S["Lava Lamp"]={I="Molotov"}
S["Lemonade Gun"]={I="Paintball Gun"}
S["Lifeguard Grappler"]={I="Grappler"}
S["Lifeguard Satchel"]={I="Satchel"}
S["Lifeguard Whistle"]={I="War Horn"}
S["Lightbulb"]={I="Flashbang"}
S["Lightning Bolt"]={I="Katana"}
S["Linked Sword"]={I="Katana"}
S["Lovely Shorty"]={I="Shorty"}
S["Lovely Spray"]={I="Spray"}
S["Lucky Horseshoe"]={I="Slingshot"}
S["MISSING_SKIN"]={I="MISSING_WEAPON",H=true}
S["Machete"]={I="Knife"}
S["Magma Distortion"]={I="Distortion"}
S["Mammoth Horn"]={I="War Horn"}
S["Masterpiece"]={I="Riot Shield"}
S["Medkitty"]={I="Medkit"}
S["Mega Drill"]={I="Chainsaw"}
S["Megaphone"]={I="War Horn"}
S["Midnight Festive Exogun"]={I="Exogun"}
S["Milk & Cookies"]={I="Medkit"}
S["Mimic Axe"]={I="Battle Axe"}
S["Money Gun"]={I="Uzi"}
S["Nail Gun"]={I="Spray"}
S["New Year Energy Pistols"]={I="Energy Pistols"}
S["New Year Energy Rifle"]={I="Energy Rifle"}
S["New Year Katana"]={I="Katana"}
S["Nordic Axe"]={I="Battle Axe"}
S["Not So Shorty"]={I="Shorty"}
S["Notebook Satchel"]={I="Satchel"}
S["Nuke Launcher"]={I="RPG"}
S["Paintballoon Gun"]={I="Paintball Gun"}
S["Paintbrush"]={I="Trowel"}
S["Palm Bow"]={I="Bow"}
S["Palm Scythe"]={I="Scythe"}
S["Palmshot"]={I="Slingshot"}
S["Paper Planes"]={I="Daggers"}
S["Pearl Exogun"]={I="Exogun"}
S["Pearl Rifle"]={I="Assault Rifle"}
S["Pencil"]={I="Knife"}
S["Pencil Launcher"]={I="RPG"}
S["Peppergun"]={I="Revolver"}
S["Peppermint Sheriff"]={I="Revolver"}
S["Permasand"]={I="Permafrost"}
S["Phoenix Rifle"]={I="Assault Rifle"}
S["Pine Burst"]={I="Burst Rifle"}
S["Pine Spray"]={I="Spray"}
S["Pine Uzi"]={I="Uzi"}
S["Pirate Hook"]={I="Fists"}
S["Pixel Burst"]={I="Burst Rifle"}
S["Pixel Crossbow"]={I="Crossbow"}
S["Pixel Flamethrower"]={I="Flamethrower"}
S["Pixel Flashbang"]={I="Flashbang"}
S["Pixel Handgun"]={I="Handgun"}
S["Pixel Katana"]={I="Katana"}
S["Pixel Minigun"]={I="Minigun"}
S["Pixel Sniper"]={I="Sniper"}
S["Pizza Box"]={I="Satchel"}
S["Plasma Distortion"]={I="Distortion"}
S["Plastic Flamingo"]={I="Scythe"}
S["Plastic Shovel"]={I="Trowel"}
S["Pocket Volcano"]={I="Flare Gun"}
S["Pot o\\' Keys"]={I="Subspace Tripmine"}
S["Potion Satchel"]={I="Satchel"}
S["Pumpkin Carver"]={I="Trowel"}
S["Pumpkin Claws"]={I="Fists"}
S["Pumpkin Handgun"]={I="Handgun"}
S["Pumpkin Launcher"]={I="RPG"}
S["Pumpkin Minigun"]={I="Minigun"}
S["RPKEY"]={I="RPG"}
S["Rainbowthrower"]={I="Flamethrower"}
S["Raven Bow"]={I="Bow"}
S["Ray Gun"]={I="Exogun"}
S["Reindeer Slingshot"]={I="Slingshot"}
S["Repulsor"]={I="Exogun"}
S["Riptide Katana"]={I="Katana"}
S["Rocket Launcher"]={I="RPG"}
S["Saber"]={I="Katana"}
S["Sakura Scythe"]={I="Scythe"}
S["Sand Bullpup Burst"]={I="Burst Rifle"}
S["Sandgun"]={I="Handgun"}
S["Sandwich"]={I="Medkit"}
S["Scooper"]={I="Trowel"}
S["Scythe of Death"]={I="Scythe"}
S["Shady Chicken Sandwich"]={I="Jump Pad"}
S["Shark Minigun"]={I="Minigun"}
S["Shark Shotgun"]={I="Shotgun"}
S["Shark Tooth"]={I="Knife"}
S["Sharkbite"]={I="Gunblade"}
S["Sharksaw"]={I="Chainsaw"}
S["Sheriff"]={I="Revolver"}
S["Shining Star"]={I="Flashbang"}
S["Ship In A Bottle"]={I="Molotov"}
S["Shotkey"]={I="Shotgun"}
S["Shurikens"]={I="Daggers"}
S["Singularity"]={I="Exogun"}
S["Skull Launcher"]={I="Grenade Launcher"}
S["Skullbang"]={I="Flashbang"}
S["Sled"]={I="Riot Shield"}
S["Sleigh Maul"]={I="Maul"}
S["Sleighstortion"]={I="Distortion"}
S["Slime Gun"]={I="Paintball Gun"}
S["Snow Shovel"]={I="Trowel"}
S["Snowball Gun"]={I="Paintball Gun"}
S["Snowball Launcher"]={I="Grenade Launcher"}
S["Snowblower"]={I="Flamethrower"}
S["Snowglobe"]={I="Smoke Grenade"}
S["Snowman Permafrost"]={I="Permafrost"}
S["Sol"]={I="Flashbang"}
S["Sol Pistols"]={I="Energy Pistols"}
S["Sol Rifle"]={I="Energy Rifle"}
S["Soul Grenade"]={I="Grenade"}
S["Soul Pistols"]={I="Energy Pistols"}
S["Soul Rifle"]={I="Energy Rifle"}
S["Spaceship Launcher"]={I="RPG"}
S["Spectral Burst"]={I="Burst Rifle"}
S["Spider Ray"]={I="Freeze Ray"}
S["Spider Web"]={I="Jump Pad"}
S["Spray Bottle"]={I="Spray"}
S["Spring"]={I="Subspace Tripmine"}
S["Spy Gloves"]={I="Fists"}
S["Squid Launcher"]={I="RPG"}
S["Starfish"]={I="Daggers"}
S["Stealth Handgun"]={I="Handgun",H=true}
S["Stellar Katana"]={I="Katana"}
S["Stick"]={I="Slingshot"}
S["Street Sign"]={I="Battle Axe"}
S["Studio Light"]={I="Spear"}
S["Sundae Launcher"]={I="RPG"}
S["Suspicious Gift"]={I="Satchel"}
S["Swashbuckler"]={I="Grenade Launcher"}
S["Swordfish"]={I="Katana"}
S["Teleport Disc"]={I="Warpstone"}
S["Temporal Ray"]={I="Freeze Ray"}
S["The Shred"]={I="Battle Axe"}
S["Tiki Axe"]={I="Battle Axe"}
S["Toaster"]={I="Daggers"}
S["Tombstone Shield"]={I="Riot Shield"}
S["Drum Gun"]={I="Assault Rifle"}
S["Too Shorty"]={I="Shorty"}
S["Torch"]={I="Molotov"}
S["Towerstone Handgun"]={I="Handgun"}
S["Trampoline"]={I="Jump Pad"}
S["Trick or Treat"]={I="Subspace Tripmine"}
S["Trumpet"]={I="War Horn"}
S["Unstable Warpstone"]={I="Warpstone"}
S["Uranium Launcher"]={I="Grenade Launcher"}
S["Vexed Candle"]={I="Molotov"}
S["Vexed Flare Gun"]={I="Flare Gun"}
S["Violin Crossbow"]={I="Crossbow"}
S["Void Pistols"]={I="Energy Pistols"}
S["Void Rifle"]={I="Energy Rifle"}
S["Warp Handgun"]={I="Handgun"}
S["Warp Juice"]={I="Warpstone"}
S["Warpbone"]={I="Warpstone"}
S["Warpeye"]={I="Warpstone"}
S["Warpstar"]={I="Warpstone"}
S["Water Balloon"]={I="Grenade"}
S["Water Uzi"]={I="Uzi"}
S["Whoopee Cushion"]={I="Grenade"}
S["Wondergun"]={I="Exogun"}
S["Wrapped Flare Gun"]={I="Flare Gun"}
S["Wrapped Freeze Ray"]={I="Freeze Ray"}
S["Wrapped Minigun"]={I="Minigun"}
S["Wrapped Shorty"]={I="Shorty"}
S["Wrapped Shotgun"]={I="Shotgun"}
S["p3"]={I="p2"}
S["Arcade Claw"]={I="Grappler"}
S["Clown Hammer"]={I="Maul"}
S["Enerkey Pistols"]={I="Energy Pistols"}
S["Enerkey Rifle"]={I="Energy Rifle"}
S["Excalibur"]={I="Maul"}
S["Fishing Rod"]={I="Grappler"}
S["Fork"]={I="Spear"}
S["Genie Lamp"]={I="Grappler"}
S["Glorious Wildcat"]={I="Wildcat"}
S["Light Fifty"]={I="Sniper"}
S["Permafrost.rbxm"]={I="Permafrost"}
S["Plasma Wildcat"]={I="Wildcat"}
S["Plunger"]={I="Spear"}
S["Starforge Maul"]={I="Maul"}
S["Starforge Permafrost"]={I="Permafrost"}
S["Temporal Permafrost"]={I="Permafrost"}
S["Thunderpike"]={I="Spear"}
S["Trophy Knife"]={I="Knife",H=true}
C["10 Gallon Hat"]=1
C["100M Visits"]=1
C["1st Birthday Cake"]=1
C["2nd Birthday Cake"]=1
C["3D Glasses"]=1
C["8sty"]=1
C["Alien Head"]=1
C["Alpha Coin"]=1
C["Ancient Stool"]=1
C["Anvil"]=1
C["Applino"]=1
C["Armchair"]=1
C["Balloon Dog"]=1
C["Bandites"]=1
C["Basketball"]=1
C["Bell"]=1
C["Bitster"]=1
C["Black Cat"]=1
C["Blizmid"]=1
C["Blobfish"]=1
C["BobbVX"]=1
C["Bone"]=1
C["Bowling Pin"]=1
C["Box TV"]=1
C["Brian1KB"]=1
C["Bungeoppang"]=1
C["Cactus Buddy"]=1
C["Cage"]=1
C["Candy"]=1
C["Candy Bucket"]=1
C["Candy Corn"]=1
C["Caramel Apple"]=1
C["CarbonMeister"]=1
C["Cauldron"]=1
C["Chex"]=1
C["Chibi Assault Rifle"]=1
C["Chibi Battle Axe"]=1
C["Chibi Bow"]=1
C["Chibi Burst Rifle"]=1
C["Chibi Chainsaw"]=1
C["Chibi Crossbow"]=1
C["Chibi Daggers"]=1
C["Chibi Distortion"]=1
C["Chibi Energy Pistols"]=1
C["Chibi Energy Rifle"]=1
C["Chibi Exogun"]=1
C["Chibi Fists"]=1
C["Chibi Flamethrower"]=1
C["Chibi Flare Gun"]=1
C["Chibi Flashbang"]=1
C["Chibi Freeze Ray"]=1
C["Chibi Grappler"]=1
C["Chibi Grenade"]=1
C["Chibi Grenade Launcher"]=1
C["Chibi Gunblade"]=1
C["Chibi Handgun"]=1
C["Chibi Jump Pad"]=1
C["Chibi Katana"]=1
C["Chibi Knife"]=1
C["Chibi Maul"]=1
C["Chibi Medkit"]=1
C["Chibi Minigun"]=1
C["Chibi Molotov"]=1
C["Chibi Paintball Gun"]=1
C["Chibi Permafrost"]=1
C["Chibi RPG"]=1
C["Chibi Revolver"]=1
C["Chibi Riot Shield"]=1
C["Chibi Satchel"]=1
C["Chibi Scythe"]=1
C["Chibi Shorty"]=1
C["Chibi Shotgun"]=1
C["Chibi Slingshot"]=1
C["Chibi Smoke Grenade"]=1
C["Chibi Sniper"]=1
C["Chibi Spear"]=1
C["Chibi Spray"]=1
C["Chibi Subspace Tripmine"]=1
C["Chibi Trowel"]=1
C["Chibi Uzi"]=1
C["Chibi War Horn"]=1
C["Chibi Warper"]=1
C["Chibi Warpstone"]=1
C["Chillman"]=1
C["Chocolate Scoop"]=1
C["Chombie Head"]=1
C["Cobweb"]=1
C["Coconut"]=1
C["Cog"]=1
C["Coinbama"]=1
C["Cookie"]=1
C["Cruz"]=1
C["Cryo Capsule"]=1
C["Crystal"]=1
C["Crystal Heart"]=1
C["Cupcake"]=1
C["DV"]=1
C["D_reamz"]=1
C["Darktru"]=1
C["Day 1"]=1
C["Decorated Tree"]=1
C["Devious Pumpkin"]=1
C["Dice"]=1
C["Diorama Arena"]=1
C["Diorama Backrooms"]=1
C["Diorama Battleground"]=1
C["Diorama Big Arena"]=1
C["Diorama Big Backrooms"]=1
C["Diorama Big Crossroads"]=1
C["Diorama Big Graveyard"]=1
C["Diorama Big Onyx"]=1
C["Diorama Big Splash"]=1
C["Diorama Big Station"]=1
C["Diorama Bridge"]=1
C["Diorama Chess"]=1
C["Diorama Construction"]=1
C["Diorama Crossroads"]=1
C["Diorama Dimension"]=1
C["Diorama Docks"]=1
C["Diorama Graveyard"]=1
C["Diorama Iceberg"]=1
C["Diorama Museum"]=1
C["Diorama Onyx"]=1
C["Diorama Playground"]=1
C["Diorama Sandbox"]=1
C["Diorama Shooting Range"]=1
C["Diorama Splash"]=1
C["Diorama Station"]=1
C["Diorama Studio"]=1
C["Diorama Village"]=1
C["Diorama Westown"]=1
C["Duely Award"]=1
C["Dumbkin"]=1
C["EZ"]=1
C["Elf Hat"]=1
C["Emoji: Hot"]=1
C["Emoji: Imp"]=1
C["Emoji: Nauseated"]=1
C["Emoji: Nerd"]=1
C["Emoji: Weary"]=1
C["Energy Cell"]=1
C["Explosion"]=1
C["Eyeclipse"]=1
C["Fame Star"]=1
C["Fedora Stack"]=1
C["Festive Light"]=1
C["Fireplace"]=1
C["Firework"]=1
C["First Aid"]=1
C["Flip Flop"]=1
C["Football"]=1
C["Four-Leaf Clover"]=1
C["Frankenblob"]=1
C["Frozen Gaming Chair"]=1
C["Gaming Headset"]=1
C["Ghost"]=1
C["Gingerbread Cat"]=1
C["Gingerbread Man"]=1
C["Glory Coin"]=1
C["Golf Ball"]=1
C["Gravestone"]=1
C["GreatGuyBoom"]=1
C["Hammer"]=1
C["Happy Gingerbread"]=1
C["Happy Home"]=1
C["Heart"]=1
C["Hidden Pearl"]=1
C["Hook"]=1
C["Hoopie"]=1
C["Horseshoe"]=1
C["Hot Chocolate"]=1
C["Hotdog"]=1
C["Hunt Token"]=1
C["I Survived Season 0"]=1
C["Ice Cube"]=1
C["Jellyfish"]=1
C["Jingle Bell"]=1
C["Jolly Chair"]=1
C["Jolly Hat"]=1
C["KaiM"]=1
C["Karful"]=1
C["Kashy"]=1
C["Kaye"]=1
C["Keycard 3"]=1
C["Khayri"]=1
C["Lemon Juice"]=1
C["Lemon Slice"]=1
C["Life Buoy"]=1
C["Long Lost Treasure"]=1
C["MISSING_CHARM"]=1
C["Magnet"]=1
C["Mega Token"]=1
C["Melonkin"]=1
C["Milo"]=1
C["Mini Ban Hammer"]=1
C["Mini Beach Ball"]=1
C["Mini Candy Cane"]=1
C["Mini Disco Ball"]=1
C["Mini Flamingo Floatie"]=1
C["Mini Key"]=1
C["Mini Portal"]=1
C["Mini Present"]=1
C["Mini Shining Star"]=1
C["Mini Snowglobe"]=1
C["Mini Starfish"]=1
C["Mini Unstable Portal"]=1
C["MiniBloxia"]=1
C["Mixedify"]=1
C["Moai"]=1
C["Money Bag"]=1
C["Money Duffle"]=1
C["Mud"]=1
C["Mystery Block"]=1
C["Ninja Star"]=1
C["Nosniy"]=1
C["Nosniy Games"]=1
C["Ornament"]=1
C["Paparazzi Camera"]=1
C["Pawn"]=1
C["Penguin"]=1
C["Peppermint Candy"]=1
C["Pierced Heart"]=1
C["Police Siren"]=1
C["Potion"]=1
C["Potted Cactus"]=1
C["Potted Flower"]=1
C["Pufferfish"]=1
C["Pumpkin Cat"]=1
C["RIA25 Award"]=1
C["RIVALS"]=1
C["Rainbow"]=1
C["Rocket Popsicle"]=1
C["Rocket Ship"]=1
C["Rubber Duck"]=1
C["Rune Ring"]=1
C["Runes"]=1
C["Sand Bucket"]=1
C["Sand Castle"]=1
C["Season 0"]=1
C["Season 1"]=1
C["Season 2"]=1
C["Season 3"]=1
C["SenseiWarrior"]=1
C["ShadowTrojan"]=1
C["Shark"]=1
C["SharkTactics"]=1
C["Shiny Pearl"]=1
C["Ship Wheel"]=1
C["Shooting Star"]=1
C["Shredding Artwork"]=1
C["Skull"]=1
C["Skullgourd"]=1
C["Sneaker"]=1
C["Snorkel Goggles"]=1
C["Snowblob"]=1
C["Snowflake"]=1
C["Snowflake Ring"]=1
C["Snowflakes"]=1
C["Snowman"]=1
C["Soda Can"]=1
C["Spider"]=1
C["Star"]=1
C["Stefan"]=1
C["Stocking"]=1
C["Streamer Microphone"]=1
C["Summer Cooler"]=1
C["Surfboard"]=1
C["Table Lamp"]=1
C["TanqR"]=1
C["Team Crown"]=1
C["Tennis Ball"]=1
C["The Head of Nosniy Bot"]=1
C["The Head of Sensei Bot"]=1
C["Thorn Circle"]=1
C["Traffic Cone"]=1
C["UFO"]=1
C["WE1RD"]=1
C["Warp Disc"]=1
C["Watermelon Slice"]=1
C["Witch Hat"]=1
C["Wreath"]=1
C["Yeti"]=1
C["atorix"]=1
C["elixir"]=1
C["enriquebruv"]=1
C["hoppy819"]=1
C["nekoanims"]=1
C["oPixel"]=1
C["p2"]=1
C["philhood"]=1
C["viecti"]=1
C["Chibi Wildcat"]=1
C["Participation Trophy"]=1
C["Season 3 Stomp"]=1
C["SlingshotBwai"]=1
C["TinyDude"]=1
W[".dll"]=1
W[".exe"]=1
W["1B Visits"]=1
W["2025 Wrapping"]=1
W["2026 Wrapping"]=1
W["A5"]=1
W["Accretion"]=2
W["Aegis"]=1
W["Amber"]=1
W["Ancient"]=1
W["Antimatter"]=1
W["Arabesque"]=1
W["Arbiter"]=1
W["Arcane"]=2
W["Arctic Camo"]=1
W["Arena"]=1
W["Aurora"]=1
W["Aurum"]=1
W["Beach"]=1
W["Bee"]=1
W["Beggar"]=1
W["Beige"]=1
W["Birthday Wrapping"]=1
W["Black"]=1
W["Black Damascus"]=1
W["Black Glass"]=1
W["Black Granite"]=1
W["Black Opal"]=1
W["Blaze"]=1
W["Bliss"]=1
W["Blizzard"]=1
W["Blue"]=1
W["Bluesteel"]=1
W["Blush"]=1
W["Blush Wrapping"]=1
W["Bombastic"]=1
W["Boomore"]=1
W["Borealis"]=1
W["Brain"]=1
W["Brianore"]=1
W["Bright"]=1
W["Brimstone"]=1
W["Brown"]=1
W["Bubbles"]=1
W["Bunsen"]=1
W["Cactus"]=1
W["Candlelight"]=1
W["Candy Apple"]=1
W["Caned Wrapping"]=1
W["Carbon Fiber"]=1
W["Carbon Wrapping"]=1
W["Cardboard"]=1
W["Cardinal"]=1
W["Carmine"]=1
W["Carpet"]=1
W["Cartoony Paint"]=1
W["Cashmere Wrapping"]=1
W["Celestial"]=1
W["Celtic"]=1
W["Cerulean"]=1
W["Cheese"]=1
W["Chilled Wrapping"]=1
W["Chromatic"]=2
W["Chrome"]=1
W["Chrome Webs"]=1
W["Circuit"]=1
W["Clamshell"]=1
W["Classic"]=1
W["Clouds"]=1
W["Clovers"]=1
W["Cold Metal"]=1
W["Community"]=1
W["Confetti Cake"]=1
W["Cool"]=1
W["Cool Crochet"]=1
W["Copper"]=1
W["Cork"]=1
W["Cream"]=1
W["Creamsicle"]=1
W["Creme Wrapping"]=1
W["Crime Scene"]=1
W["Crimson"]=1
W["Crimson Art"]=1
W["Crossed"]=1
W["Crystallized"]=1
W["Cursed"]=1
W["Damascus"]=1
W["Danger"]=1
W["Dark"]=1
W["Dark Arena"]=1
W["Dark Matter"]=1
W["Dawn"]=1
W["Desert Camo"]=1
W["Devourer"]=1
W["Diamond"]=1
W["Digital Camo"]=1
W["Disco"]=1
W["Dunes"]=1
W["Dusky Wrapping"]=1
W["Dutchman"]=1
W["Eco"]=1
W["Egg Fried Rice"]=2
W["Empress"]=1
W["Encroached"]=1
W["Encrypt"]=1
W["Eruption"]=2
W["Evergreen Wrapping"]=1
W["Experience"]=1
W["Facility"]=1
W["Fame Stars"]=1
W["Festive Lights"]=1
W["Fiery"]=1
W["Fire"]=1
W["Fire Horse"]=1
W["Fish Scales"]=1
W["Forest Camo"]=1
W["Forest Wrapping"]=1
W["Fortune Wrapping"]=1
W["Fracture"]=1
W["Frankenstein"]=1
W["Frigid"]=1
W["Frostbite"]=1
W["Frosted"]=1
W["Frosty Wrapping"]=1
W["Galvanized"]=1
W["Geometric"]=1
W["Gingerbread"]=1
W["Glacier"]=1
W["Glamour"]=1
W["Glass"]=1
W["Glisten"]=1
W["Glorious"]=1
W["Glossy"]=1
W["Gold"]=1
W["Grass"]=1
W["Green"]=1
W["Green Goo"]=1
W["Green Sparkle"]=1
W["Greenflame"]=1
W["Groove"]=1
W["Gunmetal"]=1
W["Hallow"]=1
W["Hammered Copper"]=1
W["Haunted"]=1
W["Heartfelt"]=1
W["Heatwave"]=1
W["Heirloom"]=1
W["Hesper"]=1
W["Highlighter"]=1
W["Holly Wrapping"]=1
W["Hologram"]=1
W["Hologram Arena"]=1
W["Honey"]=1
W["Honeycomb"]=1
W["Hot Cocoa"]=1
W["Hyperdrive"]=1
W["Hypnotic"]=1
W["Ice Queen"]=1
W["Igneous"]=1
W["Indigo Sparkle"]=1
W["Indigo Wrapping"]=1
W["Inlets"]=1
W["Insidious"]=1
W["Insignia"]=1
W["Invisible"]=2
W["Iridescent"]=1
W["Jean"]=1
W["Jolly Wrapping"]=1
W["Ladybug"]=1
W["Lapis"]=1
W["Lavish Crystal"]=1
W["Leafy Grass"]=1
W["Lemon"]=1
W["Lemonade"]=1
W["Lighthouse"]=1
W["Lightning"]=1
W["Limefire"]=2
W["Liquid Chrome"]=1
W["Liquid Gold"]=1
W["Lovely Leopard"]=1
W["Lucid Halftone"]=1
W["Lucre"]=1
W["Lumber"]=1
W["Luxe"]=1
W["Luxurious"]=1
W["Luxury Wrapping"]=1
W["MISSING_WRAP"]=1
W["MaGGenta"]=1
W["Machine"]=1
W["Magma"]=1
W["Magnetite"]=1
W["Mahogany"]=1
W["Mainframe"]=1
W["Maize"]=1
W["Malachite"]=1
W["Malevolent"]=1
W["Maroon"]=1
W["Medium stone grey"]=1
W["Merlot Wrapping"]=1
W["Mesa"]=1
W["Mesh"]=1
W["Messis"]=1
W["Midnight"]=1
W["Mint"]=1
W["Mint Choco Chip"]=1
W["Mintbread"]=1
W["Minty Wrapping"]=1
W["Mischief"]=1
W["Mocha Wrapping"]=1
W["Model"]=1
W["Money"]=1
W["Moonstone"]=1
W["Mossy Stone"]=1
W["Mousse Wrapping"]=1
W["Mummy"]=1
W["Mustard"]=1
W["Navy"]=1
W["Neapolitan"]=1
W["Nebula"]=1
W["Necromancer"]=1
W["Nekore"]=1
W["Neo"]=1
W["Neon Lights"]=1
W["Net"]=2
W["Noir"]=1
W["Normal"]=1
W["Nosnite"]=1
W["Nova"]=1
W["Obsidian"]=1
W["Ocean Camo"]=1
W["Olive"]=1
W["Olo"]=1
W["Omnisand"]=1
W["Only Six"]=2
W["OranGG"]=1
W["Orange"]=1
W["Orichalcum"]=1
W["Ornamented"]=1
W["Ornate"]=1
W["PB & J"]=1
W["Paint"]=1
W["Paparazzi"]=1
W["Patriot"]=1
W["Pearlescent"]=1
W["Pearly Wrapping"]=1
W["Peppermint"]=1
W["Peppermint Wrapping"]=1
W["Peridot"]=2
W["Peril"]=1
W["Periwinkle Wrapping"]=1
W["Pine"]=1
W["Pink"]=1
W["Pink Crochet"]=1
W["Pink Glitter"]=1
W["Pink Lemonade"]=1
W["Pixel Blight"]=1
W["Pixel Light"]=2
W["Plaid Pajama"]=1
W["Plasma"]=1
W["Plastic"]=1
W["Playful"]=1
W["Polar Wrapping"]=1
W["Polaris"]=1
W["Popcorn"]=1
W["Popsicle"]=1
W["Portal"]=1
W["Purple"]=1
W["Purple Goo"]=1
W["Purpleize"]=1
W["Quartz"]=1
W["Quasar"]=1
W["RIVALS Wrapping"]=1
W["Rage"]=1
W["Red"]=1
W["Red Carpet"]=1
W["Red Rubber"]=1
W["Regal"]=1
W["Regal Wrapping"]=1
W["Reptile"]=1
W["Resolute"]=1
W["Rift"]=1
W["Rivalry"]=2
W["Rug"]=1
W["Ruined Pillars"]=1
W["Rust"]=1
W["Rustic"]=1
W["Salmon"]=1
W["Scales"]=1
W["Scorched"]=1
W["Scourge"]=1
W["Scribble"]=2
W["Sea Glass"]=1
W["Sensite"]=1
W["Sentinel"]=1
W["Serenity"]=1
W["Shadore"]=1
W["Shadow Halftone"]=1
W["Shadow Ink"]=1
W["Shore"]=1
W["Simulation"]=1
W["Sky"]=1
W["Sleet"]=1
W["Slime"]=1
W["Slush"]=1
W["Snowfall"]=1
W["Snowy Night"]=1
W["Solar"]=1
W["Soul Scourge"]=1
W["Spartan"]=1
W["Spectral"]=1
W["Speed"]=1
W["Spellslinger"]=1
W["Spiral"]=1
W["Stained"]=1
W["Starblaze"]=1
W["Starfall"]=1
W["Steel"]=1
W["Stocking Fur"]=1
W["Storm"]=1
W["Street Camo"]=1
W["Strobe"]=1
W["Studded"]=1
W["Studs"]=1
W["Sunset"]=1
W["Sunset Sparkle"]=1
W["Supernova"]=1
W["Surge"]=1
W["Swirls"]=1
W["Synthwave"]=1
W["TIX"]=1
W["TV Error"]=1
W["TV Static"]=2
W["Tawny"]=1
W["Teal"]=1
W["Tealur"]=1
W["Tempest"]=1
W["Termination"]=1
W["The Heights"]=1
W["Thunderburst"]=1
W["Tidal"]=1
W["Tiger"]=1
W["Titanium"]=1
W["Toy"]=1
W["Triplaser"]=1
W["Trophy"]=1
W["Tungsten"]=1
W["Tusky"]=1
W["Ugly Sweater"]=1
W["Ultra Zed"]=2
W["Ultrablue"]=2
W["Universal"]=1
W["Urban Camo"]=1
W["Venom"]=1
W["Vexed"]=1
W["Vigor"]=1
W["Vile"]=1
W["Violet"]=1
W["Virus"]=2
W["Voltaic"]=1
W["Waffle Cone"]=1
W["Waste"]=1
W["Water"]=1
W["Water Blaster"]=1
W["Watermelon"]=1
W["Wealth"]=1
W["Webbed"]=1
W["Well Done"]=1
W["Werewolf Fur"]=1
W["White"]=1
W["Winter Solstice"]=1
W["Winter Wrapping"]=1
W["Wintergreen"]=1
W["Wintry"]=1
W["Woven"]=1
W["Yang"]=1
W["Yellow"]=1
W["Yin"]=1
W["Zombie"]=1
W["p2"]=1
W["Overseer"]=1
W["Rafflesia"]=1
W["Splattered"]=1
W["Toxin"]=1
end
local SC_EXPL = {}
do local E = SC_EXPL
E["Advanced Satchel"]={B="Satchel",S=24,E="AdvancedExplosionParticles",M="attachment",D={{"rbxassetid://95273034622404",1,0,1,0.2}}}
E["Arch Molotov"]={B="Molotov",S=24,D={{"rbxassetid://72790275842437",0.5,0,1,0.25}}}
E["Bag o' Money"]={B="Satchel",S=5,E="MoneyExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.75,0,0.9,0.2},{"rbxassetid://84305904579250",0.75,0,0.9,0.2},{"rbxassetid://136485588193503",0.75,0,1,0.1}}}
E["Balloon Launcher"]={B="Grenade Launcher",S=12,E="BalloonExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.375,0,0.75,0.15},{"rbxassetid://101824947434055",1.25,0,0.9,0.2}}}
E["Batnade"]={B="Grenade",S=6,E="BatExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.75,0.05},{"rbxassetid://93904235161979",1,0,0.9,0.2}}}
E["Bubble Distortion"]={B="Distortion",S=4,E="BubbleDistortionExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Bubble Ray"]={B="Freeze Ray",S=8,E="BubbleRayExplosionEffect",M="part",P={"rbxassetid://6928709440","rbxassetid://6928709814","rbxassetid://6928710129","rbxassetid://6928710411","rbxassetid://6928710904","rbxassetid://6928711244"},PC=8,PV=0.75,PP={1,0.2}}
E["Coconut Launcher"]={B="Grenade Launcher",S=12,E="CoconutExplosionEffect",M="children",O=true,D={{"rbxassetid://13455969017",0.375,0,0.75,0.15},{"rbxassetid://109294645108023",1.25,0,0.9,0.2}}}
E["Cuddle Bomb"]={B="Grenade",S=12,E="CuddleExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://80879521066420",0.75,0,0.9,0.2}}}
E["Cupcake Launcher"]={B="RPG",S=16,E="CupcakeExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://121017531909847",1.25,0,0.9,0.2}}}
E["Cyber Distortion"]={B="Distortion",S=24,E="CyberExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Dev-in-the-Box"]={B="Subspace Tripmine",E="Dev-in-the-Box",M="part",D={{"rbxassetid://86639533276627",0.875,0,1,0.1},{"rbxassetid://121003602924254",1.25,0,1,0.1}}}
E["Don't Press"]={B="Subspace Tripmine",S=24,N=true}
E["Exogourd"]={B="Exogun",S=24,E="ExogourdExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.375,0,1,0.5}}}
E["Experiment D15"]={B="Distortion",S=4,E="ExperimentD15ExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Firework Launcher"]={B="RPG",S=8,E="2025ExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.375,0,0.9,0.2},{"rbxassetid://121650992045064",1,0,0.9,0.2},{"rbxassetid://101905653148428",1,0,0.9,0.2}}}
E["Fizz Bomb"]={B="Grenade",S=10,E="SodaExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://114857730839982",0.75,0,0.9,0.2}}}
E["Frozen Grenade"]={B="Grenade",S=24,DV=true,D={{"rbxassetid://99261833097954",0.5,0,0.9,0.2}}}
E["Gearnade Launcher"]={B="Grenade Launcher",S=6,E="GearnadeExplosionEffect",M="children",D={{"rbxassetid://13455969017",0.375,0,0.75,0.15},{"rbxassetid://125833319793316",1.5,0,0.9,0.2}}}
E["Gum Ray"]={B="Freeze Ray",S=6,E="GumRayExplosionEffect",M="part",R=4,RD=0.1,D={{"rbxassetid://94915446476512",0.5,0.25,1,0.2}}}
E["Hazard Sign"]={B="Subspace Tripmine",S=6,E="HazardSignExplosionEffect",M="children",O=true,D={{"rbxassetid://17812496122",1,0,0.9,0.2}}}
E["Jingle Grenade"]={B="Grenade",S=10,E="JingleGrenadeExplosionEffect",M="attachment",D={{"rbxassetid://107245532094231",0.5,0,0.9,0.2}}}
E["Keynade"]={B="Grenade",S=10,E="KeynadeExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://18179281854",2,0,0.9,0.2}}}
E["Lava Lamp"]={B="Molotov",S=24,D={{"rbxassetid://100889848836357",1,0,1,0.25}}}
E["Magma Distortion"]={B="Distortion",S=4,E="MagmaDistortionExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Midnight Festive Exogun"]={B="Exogun",S=24,E="MidnightFestiveExogunExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.375,0,1,0.5}}}
E["Notebook Satchel"]={B="Satchel",S=5,E="PaperExplosionEffect",M="attachment",D={{"rbxassetid://135595627084798",1,0,1,0.2},{"rbxassetid://13455969017",0.75,0,0.9,0.2}}}
E["Nuke Launcher"]={B="RPG",S=24,N=true}
E["Pearl Exogun"]={B="Exogun",S=24,E="PearlExogunExplosionParticles",M="part",D={{"rbxassetid://121938614359106",1,0,1,0.25}}}
E["Permasand"]={B="Permafrost",S=4,E="SandFreezeExplosionEffect",M="part",D={{"rbxassetid://18429092842",0.4,0,1,0.2},{"rbxassetid://87740786635301",1,0,0.9,0.4}}}
E["Pizza Box"]={B="Satchel",S=8,E="PizzaExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.4,0,0.9,0.2},{"rbxassetid://74472565321499",1.2,0,1,0.2}}}
E["Plasma Distortion"]={B="Distortion",S=4,E="PlasmaDistortionExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Pot o' Keys"]={B="Subspace Tripmine",S=6,E="PotoKeysExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",1,0,0.9,0.2},{"rbxassetid://127191726448786",1,0,0.9,0.2}}}
E["Potion Satchel"]={B="Satchel",S=4,E="PotionSatchelExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.75,0,0.9,0.2},{"rbxassetid://137173314712923",1,0,1,0.2}}}
E["Pumpkin Launcher"]={B="RPG",S=16,E="PumpkinLauncherExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://88695956388556",1,0,1,0.25}}}
E["RPKEY"]={B="RPG",S=20,E="RPKEYExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://18179281854",2,0,0.9,0.2}}}
E["Ray Gun"]={B="Exogun",S=24,E="RayGunExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.375,0,1,0.5}}}
E["Repulsor"]={B="Exogun",S=6,E="RepulsorExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.125,0,1,0.5},{"rbxassetid://103974521039631",0.375,0,1,0.25}}}
E["Rocket Launcher"]={B="RPG",S=24,RX=true,D={{"rbxasset://sounds/collide.wav",0.5,0,0.9,0.2}}}
E["Singularity"]={B="Exogun",S=24,E="SingularityExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.375,0,1,0.5}}}
E["Skull Launcher"]={B="Grenade Launcher",S=24,E="SkullLauncherExplosionEffect",M="children",D={{"rbxassetid://13455969017",0.25,0,0.75,0.15},{"rbxassetid://117341396180451",0.625,0,0.9,0.1}}}
E["Sleighstortion"]={B="Distortion",S=4,E="SleighstortionExplosionParticles",M="part",D={{"rbxassetid://97822830667649",0.375,0,0.75,1.25}}}
E["Snowball Launcher"]={B="Grenade Launcher",S=4,E="SnowballLauncherExplosionEffect",M="children",D={{"rbxassetid://83153525996638",1,0,0.9,0.2}}}
E["Soul Grenade"]={B="Grenade",S=24,E="SoulGrenadeExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://127850886014523",1,0,1,0.2}}}
E["Spaceship Launcher"]={B="RPG",S=12,E="SpaceExplosionEffect",M="attachment",D={{"rbxassetid://18764626145",1.25,0,0.9,0.2}}}
E["Spider Ray"]={B="Freeze Ray",S=8,E="SpiderRayExplosionEffect",M="part",D={{"rbxassetid://97679859406914",0.75,0,1,0.2}}}
E["Spring"]={B="Subspace Tripmine",S=24,E="SpringExplosionEffect",M="part",D={{"rbxassetid://18763806953",1.75,0,0.9,0.2},{"rbxassetid://105724753475729",1.5,0,0.9,0.2}}}
E["Squid Launcher"]={B="RPG",S=8,E="InkExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.5,0,0.9,0.2},{"rbxassetid://114039798459762",1,0,0.9,0.2}}}
E["Starforge Permafrost"]={B="Permafrost",S=4,E="FreezeRayExplosionEffect",M="part",D={{"rbxassetid://18429092842",0.2,0,1,0.2},{"rbxassetid://72853520461207",1.25,0,1,0.1}}}
E["Sundae Launcher"]={B="RPG",S=12,E="SundaeExplosionEffect",M="attachment",D={{"rbxassetid://13455969017",0.375,0,0.75,0.15},{"rbxassetid://123346592580793",1.25,0,0.9,0.2}}}
E["Suspicious Gift"]={B="Satchel",S=16,E="SuspiciousGiftExplosionEffect",M="attachment",D={{"rbxassetid://135595627084798",1,0,1,0.2},{"rbxassetid://13455969017",0.5,0,1.4,0.2}}}
E["Swashbuckler"]={B="Grenade Launcher",S=9,E="SwashbucklerExplosion",M="children",O=true,D={{"rbxassetid://17812496122",1,0,0.9,0.2}}}
E["Temporal Permafrost"]={B="Permafrost",S=4,E="TemporalRayExplosionEffect",M="part",D={{"rbxassetid://18431054727",0.75,0,1,0.2}}}
E["Temporal Ray"]={B="Freeze Ray",S=4,E="TemporalRayExplosionEffect",M="part",D={{"rbxassetid://18431054727",0.75,0,1,0.2}}}
E["Trick or Treat"]={B="Subspace Tripmine",S=24,DV=true}
E["Uranium Launcher"]={B="Grenade Launcher",S=10,E="UraniumExplosionEffect",M="children",D={{"rbxassetid://13455969017",0.375,0,0.75,0.15},{"rbxassetid://18763746452",1.5,0,0.9,0.2}}}
E["Water Balloon"]={B="Grenade",S=8,E="WaterBalloonEffect",M="attachment",D={{"rbxassetid://17812496122",1,0,1.5,0.25}}}
E["Whoopee Cushion"]={B="Grenade",S=24,E="FartEffect",M="attachment",D={{"rbxassetid://16924073325",1,0,1,0.2}}}
E["Wondergun"]={B="Exogun",S=24,E="WondergunExplosionParticles",M="part",D={{"rbxassetid://17245106793",0.375,0,1,0.5}}}
E["Wrapped Freeze Ray"]={B="Freeze Ray",S=4,E="WrappedFreezeRayExplosionEffect",M="part",D={{"rbxassetid://18429092842",0.4,0,1,0.2}}}
E["Xenofrost"]={B="Permafrost",S=4,E="XenofrostExplosionEffect",M="part",D={{"rbxassetid://18429092842",0.4,0,1,0.2},{"rbxassetid://88982903431410",0.75,0,1.25,0.25}}}
end
do -- SC ui_logic scope (register limit)
-- ===== SC: built-in game UI cosmetics changer (skins / charms / wraps), collection, in-match charm+wrap, explosions =====
local SC_CS = game:GetService("CollectionService")
local SC_RS = game:GetService("RunService")
local SC_GEN_ATTR = "SC_Gen"
ai.Charms = type(ai.Charms) == "table" and ai.Charms or {}
ai.Wraps = type(ai.Wraps) == "table" and ai.Wraps or {}
ai.Finishers = type(ai.Finishers) == "table" and ai.Finishers or {}
local SC_TYPE_ICON = {Charm = "rbxassetid://133391928250838", Wrap = "rbxassetid://112715941288555", Skin = "rbxassetid://133714697763365"}
local SC_uiFolder = k.PlayerScripts:FindFirstChild("UserInterface")
local SC_charmsFolder = SC_assets and SC_assets:FindFirstChild("Charms")
local SC_wrapPreview = SC_misc and SC_misc:FindFirstChild("Wrap")
local SC_cvfTemplate = SC_uiFolder and SC_uiFolder:FindFirstChild("CosmeticViewportFrame")
local SC_viewModelsAssets = al
-- rotating preview cameras (same math as the game's ViewportCameras)
local SC_camCharm, SC_camWrap = Instance.new("Camera"), Instance.new("Camera")
SC_camCharm.FieldOfView = 25
SC_camWrap.FieldOfView = 25
SC_camWrap.CFrame = CFrame.Angles(0, 3.490658503988659, 0) * CFrame.Angles(-0.2617993877991494, 0, 0) * CFrame.new(0, 0, 1)
local SC_charmPreviewCount = 0
SC_RS.RenderStepped:Connect(function()
if SC_charmPreviewCount > 0 then
SC_camCharm.CFrame = CFrame.Angles(0, tick() * 0.5 % 6.283185307179586, 0) * CFrame.Angles(-0.2617993877991494, 0, 0) * CFrame.new(0, 0, 0.3)
end
end)
local function SC_mainFrame()
local pg = k:FindFirstChild("PlayerGui")
local mg = pg and pg:FindFirstChild("MainGui")
return mg and mg:FindFirstChild("MainFrame")
end
-- ---------- local equip store ----------
local function SC_getEquipped(weapon, ctype)
if ctype == "Skin" then return ai.ActiveSkins[weapon]
elseif ctype == "Charm" then return ai.Charms[weapon]
elseif ctype == "Wrap" then return ai.Wraps[weapon]
elseif ctype == "Finisher" then return ai.Finishers and ai.Finishers[weapon] end
end
local SC_applyCharmAll, SC_applyWrapAll, SC_refreshLobbyButtons, SC_refreshFloating
local SC_registerLazy
local function SC_setEquipped(weapon, ctype, name)
if ctype == "Skin" then
if name then bj(weapon, name, true) else bj(weapon, ai.ActiveSkins[weapon], false) end
elseif ctype == "Charm" then
ai.Charms[weapon] = name
go()
SC_applyCharmAll()
elseif ctype == "Wrap" then
ai.Wraps[weapon] = name
go()
SC_applyWrapAll()
elseif ctype == "Finisher" then
ai.Finishers[weapon] = name
go()
end
task.delay(0.1, function() if SC_refreshLobbyButtons then SC_refreshLobbyButtons() end if SC_refreshFloating then SC_refreshFloating() end end)
end
-- ---------- cosmetic slot dressing (Customize list, Collection, NameDisplay) ----------
local function SC_makeViewport(name, ctype)
if not SC_cvfTemplate then return nil end
local fr = SC_cvfTemplate:Clone()
fr.ImageColor3 = Color3.fromRGB(255, 255, 255)
fr.ImageTransparency = 0
fr:SetAttribute(SC_GEN_ATTR, true)
if ctype == "Charm" then
local src = SC_charmsFolder and SC_charmsFolder:FindFirstChild(name)
if not src then fr:Destroy() return nil end
local mdl = src:Clone()
local prim = mdl:FindFirstChild("Primary")
if prim then mdl.PrimaryPart = prim end
mdl:PivotTo(CFrame.identity)
local hook = mdl:FindFirstChild("Hook")
if hook then hook:Destroy() end
mdl.Parent = fr
fr.CurrentCamera = SC_camCharm
SC_charmPreviewCount = SC_charmPreviewCount + 1
fr.Destroying:Connect(function() SC_charmPreviewCount = SC_charmPreviewCount - 1 end)
elseif ctype == "Wrap" then
if not SC_wrapPreview then fr:Destroy() return nil end
local mdl = SC_wrapPreview:Clone()
mdl:PivotTo(CFrame.identity)
mdl:SetAttribute("WrapName", name)
mdl.Parent = fr
SC_CS:AddTag(mdl, "WrapThis")
fr.CurrentCamera = SC_camWrap
end
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 8)
uc.Parent = fr
return fr
end
-- ---------- lazy viewport manager: only slots visible inside their ScrollingFrame get a live preview ----------
local SC_lazy = {}  -- [ScrollingFrame] = {slots = {[slot] = info}, scheduled = false}
local function SC_rectVisible(slot, sf)
local sp, ss = slot.AbsolutePosition, slot.AbsoluteSize
local fp, fs = sf.AbsolutePosition, sf.AbsoluteSize
local mx, my = ss.X * 1.5 + 10, ss.Y * 1.5 + 10
return sp.X + ss.X > fp.X - mx and sp.X < fp.X + fs.X + mx and sp.Y + ss.Y > fp.Y - my and sp.Y < fp.Y + fs.Y + my
end
local function SC_lazyUpdate(sf)
local rec = SC_lazy[sf]
if not rec then return end
local shown = sf.Visible and sf.AbsoluteSize.X > 0
for slot, info in pairs(rec.slots) do
if not slot.Parent then
rec.slots[slot] = nil
elseif shown and slot.Visible and SC_rectVisible(slot, sf) then
if not info.frame then
local fr = SC_makeViewport(info.name, info.ctype)
if fr then fr.Parent = info.button end
info.frame = fr or false
end
elseif info.frame then
info.frame:Destroy()
info.frame = nil
end
end
end
local function SC_lazySchedule(sf)
local rec = SC_lazy[sf]
if not rec or rec.scheduled then return end
rec.scheduled = true
task.delay(0.08, function() rec.scheduled = false SC_lazyUpdate(sf) end)
end
SC_registerLazy = function(slot, button, name, ctype)
local sf = slot:FindFirstAncestorOfClass("ScrollingFrame")
if not sf then
local fr = SC_makeViewport(name, ctype)
if fr then fr.Parent = button end
return
end
local rec = SC_lazy[sf]
if not rec then
rec = {slots = setmetatable({}, {__mode = "k"}), scheduled = false}
SC_lazy[sf] = rec
sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function() SC_lazySchedule(sf) end)
sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() SC_lazySchedule(sf) end)
sf:GetPropertyChangedSignal("Visible"):Connect(function() SC_lazySchedule(sf) end)
local anc = sf
while anc and anc ~= game do
if anc:IsA("GuiObject") then anc:GetPropertyChangedSignal("Visible"):Connect(function() SC_lazySchedule(sf) end) end
anc = anc.Parent
end
end
rec.slots[slot] = {button = button, name = name, ctype = ctype, frame = nil}
slot:GetPropertyChangedSignal("Visible"):Connect(function() SC_lazySchedule(sf) end)
slot:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() SC_lazySchedule(sf) end)
SC_lazySchedule(sf)
end
SC_COS.Finisher = {["Jolly Judgement"]={}, ["5B Visits"]={}, ["Director's Cut"]={}, ["Elfify"]={}, ["Yoink"]={}, ["Confetti"]={}, ["Hacked"]={}, ["Petrify"]={}, ["Flop"]={}, ["Toot"]={}, ["Spooky Confetti"]={}, ["Batsplosion"]={}, ["Bite"]={}, ["Festive Confetti"]={}, ["Wrapped"]={}, ["Delete"]={}, ["Squawk"]={}, ["Digitize"]={}, ["Chalked"]={}, ["Folded"]={}, ["Very Tragic Banana Peel Accident"]={}, ["For Glory"]={}, ["Warped Away"]={}, ["Blip"]={}, ["Faceplant"]={}, ["Northern Light Show"]={}, ["Coalify"]={}, ["Chill Out"]={}, ["Paparazzi Flash"]={}, ["Spotlight"]={}, ["Sun Rays"]={}, ["Water Balloons"]={}, ["Sizzled"]={}, ["Caked"]={}, ["Freeze"]={}, ["High Gravity"]={}, ["Collapse"]={}, ["Splatter"]={}, ["Tremble"]={}, ["Rush"]={}, ["Midas Touch"]={}, ["Bonesplosion"]={}, ["Lost Soul"]={}, ["Reaper"]={}, ["Frozen"]={}, ["Gingerbreadify"]={}, ["Flick"]={}, ["Heavy Head"]={}, ["Bad Mood"]={}, ["Ascend"]={}, ["Roadrunner"]={}, ["Hooked"]={}, ["Bogey"]={}, ["Warp Sickness"]={}, ["Decorated Player"]={}, ["Snowmanify"]={}, ["Grapple Hooked"]={}, ["Curtain Call"]={}, ["Tumbleweed"]={}, ["Impact Frame"]={}, ["Rising Star"]={}, ["Swept Away"]={}, ["Kiddie Pool"]={}, ["Beach Day"]={}, ["OOF"]={}, ["Ignite"]={}, ["Boogie"]={}, ["Low Gravity"]={}, ["Stiff"]={}, ["Heartbeat"]={}, ["Pixel Coins"]={}, ["Beacon"]={}, ["Erased"]={}, ["Opulent"]={}, ["Orbital Strike"]={}, ["Tough Crowd"]={}, ["BONK!"]={}, ["Darkheart"]={}, ["Balloons"]={}, ["Electrocute"]={}, ["Diamond Hands"]={}, ["RIP"]={}, ["Disintegrate"]={}, ["Broom Ride"]={}, ["Zombified"]={}, ["DRIP"]={}, ["Snowballed"]={}, ["David"]={}, ["Giant Ice Spike"]={}, ["Falling Icicles"]={}, ["Chark Attack"]={}, ["GOOAAALLLL"]={}, ["Crushed"]={}, ["Clapped"]={}, ["Enlightened"]={}, ["Rainbow Barf"]={}, ["Impaled"]={}, ["Spaghettified"]={}, ["Instability"]={}, ["Those Who Know"]={}, ["Sleigh Away"]={}, ["Giant Snowball"]={}, ["Firework Show"]={}, ["Inflate"]={}, ["Dematerialize"]={}, ["Poof"]={}, ["Leprechaunify"]={}, ["Plushify"]={}, ["BANG!"]={}, ["Goofy Brawl"]={}, ["Standing Ovation"]={}, ["Whack A Mole"]={}, ["Spectralized"]={}, ["Loose Coconut"]={}, ["Mow Them Down"]={}, ["Bubble Ball"]={}, ["Whirlpool"]={}, ["Clammed"]={}, ["Acid Splash"]={}, ["Become Bat"]={}, ["Ragdoll"]={}, ["Fall Apart"]={}, ["Every Finisher Ever"]={}, ["Bubblegum"]={}, ["MISSING_FINISHER"]={}}
local function SC_cosmeticType(name)
if SC_COS.Skin[name] then return "Skin" elseif SC_COS.Charm[name] then return "Charm" elseif SC_COS.Wrap[name] then return "Wrap" elseif SC_COS.Finisher[name] then return "Finisher" end
end
-- makes a locked CosmeticSlot look unlocked (icon, title, viewport). returns cosmetic type
local function SC_unlockSlot(slot)
local bw = slot:FindFirstChild("Button")
if not bw then return end
local title = bw:FindFirstChild("Title")
local name = title and title.Text
if not name or name == "" or name == "None" or name == "Random" then return end
local ctype = SC_cosmeticType(name)
if not ctype then return end
local locked = bw:FindFirstChild("Locked")
local wasLocked = locked and locked.Visible
if locked then locked.Visible = false end
title.TextTransparency = 0
local icon = bw:FindFirstChild("Icon")
if icon then
if ctype == "Skin" then
local img = af[name]
if img then icon.Image = img end
icon.ZIndex = 3
icon.Size = UDim2.new(2.25, 0, 2.25, 0)
icon.ImageTransparency = 0
icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
elseif ctype == "Finisher" then
local img = SCF_finisherIcons and SCF_finisherIcons[name]
if img then icon.Image = img end
icon.ImageTransparency = 0
icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
else
-- charm/wrap: game shows a viewport; hide the type icon
icon.ImageTransparency = 1
if wasLocked and not bw:FindFirstChild("CosmeticViewportFrame") then
SC_registerLazy(slot, bw, name, ctype)
end
end
end
return ctype, name
end
-- ---------- Customize list (Equipment.Customize.Bottom.Container.List.Container) ----------
local SC_curWeapon, SC_curType
local function SC_detailsWeapon()
local mf = SC_mainFrame()
local eq = mf and mf:FindFirstChild("Equipment")
local right = eq and eq:FindFirstChild("Right")
local det = right and right:FindFirstChild("List")
det = det and det:FindFirstChild("Container")
det = det and det:FindFirstChild("Details")
det = det and det:FindFirstChild("Container")
local t = det and det:FindFirstChild("Title")
local txt = t and t.Text
if txt and ao[txt] then return txt end
return nil
end
local function SC_updateEquippedMarks(list)
local weapon = SC_curWeapon
if not weapon then return end
for _, slot in ipairs(list:GetChildren()) do
local bw = slot:FindFirstChild("Button")
local title = bw and bw:FindFirstChild("Title")
local eqm = bw and bw:FindFirstChild("Equipped")
if title and eqm then
local nm = title.Text
local ctype = SC_cosmeticType(nm)
if nm == "None" then
if SC_curType then eqm.Visible = (SC_getEquipped(weapon, SC_curType) == nil) end
elseif ctype then
eqm.Visible = (SC_getEquipped(weapon, ctype) == nm)
end
end
end
end
local SC_hooked = setmetatable({}, {__mode = "k"})
local function SC_hookSlot(slot, list)
if SC_hooked[slot] then return end
SC_hooked[slot] = true
local bw = slot:FindFirstChild("Button")
if not bw then return end
local title = bw:FindFirstChild("Title")
if not title then return end
local function dress()
local ctype, name = SC_unlockSlot(slot)
if ctype then SC_curType = ctype end
end
dress()
title:GetPropertyChangedSignal("Text"):Connect(dress)
local locked = bw:FindFirstChild("Locked")
if locked then locked:GetPropertyChangedSignal("Visible"):Connect(function() if locked.Visible then dress() end end) end
bw.MouseButton1Click:Connect(function()
local nm = title.Text
local weapon = SC_detailsWeapon() or SC_curWeapon
if not weapon then return end
SC_curWeapon = weapon
if nm == "None" then
if SC_curType then SC_setEquipped(weapon, SC_curType, nil) end
else
local ctype = SC_cosmeticType(nm)
if not ctype then return end
if ctype == "Skin" and not table.find(ao[weapon] or {}, nm) then return end
SC_curType = ctype
SC_setEquipped(weapon, ctype, nm)
end
task.defer(SC_updateEquippedMarks, list)
task.delay(0.1, SC_updateEquippedMarks, list)
end)
end
local function SC_watchCustomizeList(list)
local function onChild(slot)
if not slot:IsA("GuiObject") then return end
task.defer(function()
SC_curWeapon = SC_detailsWeapon() or SC_curWeapon
SC_hookSlot(slot, list)
SC_updateEquippedMarks(list)
end)
end
for _, s in ipairs(list:GetChildren()) do onChild(s) end
list.ChildAdded:Connect(onChild)
end
-- ---------- Collection page: move everything into the unlocked section ----------
local function SC_watchCollection(container)
local slots = container:FindFirstChild("Slots")
local lockedSlots = container:FindFirstChild("LockedSlots")
local sc = slots and slots:FindFirstChild("Container")
local lc = lockedSlots and lockedSlots:FindFirstChild("Container")
if not sc or not lc then return end
local fixed = setmetatable({}, {__mode = "k"})
local function fix(slot)
if not slot:IsA("GuiObject") then return end
task.defer(function()
if not slot.Parent then return end
local ctype = SC_unlockSlot(slot)
if ctype and slot.Parent == lc then
slot.LayoutOrder = slot.LayoutOrder - 9999999
slot.Parent = sc
end
if not fixed[slot] then
fixed[slot] = true
local bw = slot:FindFirstChild("Button")
local title = bw and bw:FindFirstChild("Title")
local locked = bw and bw:FindFirstChild("Locked")
if title then title:GetPropertyChangedSignal("Text"):Connect(function() fix(slot) end) end
if locked then locked:GetPropertyChangedSignal("Visible"):Connect(function() if locked.Visible then fix(slot) end end) end
if bw then
bw.MouseButton1Click:Connect(function()
local nm = title and title.Text
local ct = nm and SC_cosmeticType(nm)
if (ct == "Wrap" or ct == "Charm" or ct == "Finisher") and SC_openInspectCosmetic then SC_openInspectCosmetic(slot, nm, ct) end
end)
end
end
end)
end
for _, s in ipairs(lc:GetChildren()) do fix(s) end
lc.ChildAdded:Connect(fix)
for _, s in ipairs(sc:GetChildren()) do fix(s) end
sc.ChildAdded:Connect(fix)
end
-- ---------- InspectCosmetic prompt (1:1 replica of Modules.Prompts.InspectCosmetic + Prompt/PromptSystem/ButtonEffect, local store) ----------
-- native flow: Collection slot click (owned Wrap/Charm) -> PromptSystem:Open("InspectCosmetic", name):
-- a dimmed prompt titled "<name> <Type>" listing every (alphabetical) weapon as
-- UnlockedCosmeticWeaponSlot; greyed slot = cosmetic not owned for that weapon, lock = weapon not
-- owned at all; clicking an available weapon toggles the cosmetic on it; Equipped check shows state.
-- fake cosmetics are all "owned" here, so every weapon is available; state lives in ai.Charms/ai.Wraps.
-- animations below are ports of the game's own code (Utility.RenderstepForLoop background fades,
-- Prompt slide-in, ButtonEffect hover/press/release) - see comments marking each piece.
SC_RS2 = game:GetService("RunService")
SC_UIS2 = game:GetService("UserInputService")
SC_Players2 = game:GetService("Players")
-- SC_curPrompt is a plain global (register budget)
-- port of ReplicatedStorage.Modules.Utility.RenderstepForLoop
function SC_renderstepLoop(p1, p2, p3, p4, p5, p6)
local isFn = typeof(p3) == "function"
p6 = p6 or 1
local v15 = p1
while true do
local v16 = nil
if isFn then v16 = p3() end
local v17 = p3
if isFn and v16 then v17 = v16 end
if (v17 > 0 and p2 < v15) or (v17 < 0 and v15 < p2) then break end
if p4(v15) then return end
local v18 = tick()
for _ = 1, p6 do SC_RS2.Heartbeat:Wait() end
v15 += v17 * (tick() - v18) * 60 / p6
end
if not p5 then p4(p2) end
end
-- port of Modules.ButtonEffect:ClickSound (Utility:CreateSound with 4s debris)
function SC_clickSound(parentInst)
local s = Instance.new("Sound")
s.SoundId = "rbxassetid://177266782"
s.Volume = 0.5
s.PlaybackSpeed = 1
s:SetAttribute("SC_Extra", true)
SC_applySoundGroup(s)
s.Parent = parentInst
pcall(function() s:Play() end)
SC_Debris:AddItem(s, 4)
end
-- port of Modules.ButtonEffect.Add(el) with its defaults (Press 0.875 / Hover 1.125 / Release 1.125)
function SC_buttonEffect(el)
if not (el:IsA("ImageButton") or el:IsA("TextButton")) then return {} end
local PressRatio, HoverRatio, ReleaseRatio = 0.875, 1.125, 1.125
local origSize, pressSize, hoverSize, releaseSize
local function updateOriginalSize(p6)
origSize = p6
pressSize = UDim2.new(p6.X.Scale * PressRatio, p6.X.Offset * PressRatio, p6.Y.Scale * PressRatio, p6.Y.Offset * PressRatio)
hoverSize = UDim2.new(p6.X.Scale * HoverRatio, p6.X.Offset * HoverRatio, p6.Y.Scale * HoverRatio, p6.Y.Offset * HoverRatio)
releaseSize = UDim2.new(p6.X.Scale * ReleaseRatio, p6.X.Offset * ReleaseRatio, p6.Y.Scale * ReleaseRatio, p6.Y.Offset * ReleaseRatio)
end
updateOriginalSize(el.Size)
local v18 = false
local function inTree() return el:IsDescendantOf(workspace) or el:IsDescendantOf(SC_Players2) end
local function release()
v18 = false
if inTree() then
el.Size = releaseSize
el:TweenSize(origSize, "Out", "Back", 0.25, true)
else
el.Size = origSize
end
end
local function hover()
if inTree() then
el:TweenSize(hoverSize, "Out", "Quint", 0.25, true)
else
el.Size = hoverSize
end
end
local function press()
v18 = true
if inTree() then
el:TweenSize(pressSize, "Out", "Quint", 0.25, true)
else
el.Size = pressSize
end
SC_clickSound(el)
end
local cx = {
el.MouseButton1Up:Connect(release),
el.MouseLeave:Connect(release),
el.SelectionLost:Connect(release),
el.MouseEnter:Connect(hover),
el.SelectionGained:Connect(hover),
el.MouseButton1Down:Connect(press),
}
local v22 = 0.5 - el.AnchorPoint.X
local v23 = 0.5 - el.AnchorPoint.Y
el.Position += UDim2.new(el.Size.X.Scale * v22, el.Size.X.Offset * v22, el.Size.Y.Scale * v23, el.Size.Y.Offset * v23)
el.AnchorPoint = Vector2.new(0.5, 0.5)
return cx
end
-- matches PromptSystem:Close: p9=true (switching prompts) skips the fade and leaves the frame visible
function SC_closeInspectCosmetic(instant)
local P = SC_curPrompt
if not P then return end
SC_curPrompt = nil
for _, c in ipairs(P.conns) do pcall(function() c:Disconnect() end) end
if P.frame then P.frame:Destroy() end
if instant then return end
local pr, bg = P.prompts, P.bg
task.spawn(function()
if bg then
SC_renderstepLoop(bg.BackgroundTransparency * 100, 100, 10, function(p10)
if SC_curPrompt then return true end
bg.BackgroundTransparency = 0.333 + 0.667 * (p10 / 100)
end)
end
if pr then pr.Visible = SC_curPrompt ~= nil end
end)
end
function SC_openInspectCosmetic(slot, name, ctype)
local page = slot
while page and not (page:FindFirstChild("Prompts") and page:FindFirstChild("List")) do page = page.Parent end
if not page then return end
local prompts = page:FindFirstChild("Prompts")
-- the real game prompt already opened (actually-owned cosmetic): let the game handle it
for _, c in ipairs(prompts:GetChildren()) do
if c.Name == "InspectCosmetic" and not c:GetAttribute(SC_GEN_ATTR) then return end
end
-- native closes description bubbles before opening the prompt
task.defer(function()
for _, dscr in ipairs(slot:GetDescendants()) do
if dscr.Name == "CosmeticSlotBubble" then dscr:Destroy() end
end
slot.ZIndex = 0
end)
SC_closeInspectCosmetic(true)
local uiPrompts = SC_uiFolder and SC_uiFolder:FindFirstChild("Prompts")
local tpl = uiPrompts and uiPrompts:FindFirstChild("InspectCosmetic")
local slotTpl = SC_uiFolder and SC_uiFolder:FindFirstChild("UnlockedCosmeticWeaponSlot")
if not tpl or not slotTpl then return end
local frame = tpl:Clone()
frame:SetAttribute(SC_GEN_ATTR, true)
local P = {frame = frame, prompts = prompts, bg = prompts:FindFirstChild("Background"), conns = {}, slots = {}}
SC_curPrompt = P
local titleLbl = frame:FindFirstChild("Title")
if titleLbl then titleLbl.Text = name .. " " .. ctype end
local list = frame:FindFirstChild("List")
local container = list and list:FindFirstChild("Container")
local layout = container and container:FindFirstChild("Layout")
local function isEq(w) return SC_getEquipped(w, ctype) == name end
local function updateEquipped()
for w, sl in pairs(P.slots) do
local b2 = sl:FindFirstChild("Button")
local eqimg = b2 and b2:FindFirstChild("Equipped")
if eqimg then eqimg.Visible = isEq(w) end
end
end
if container then
local weapons = {}
for w in pairs(ao) do if ctype ~= "Finisher" or (SCF_canElim and SCF_canElim[w]) then table.insert(weapons, w) end end
table.sort(weapons)
for idx, w in ipairs(weapons) do
local clone = slotTpl:Clone()
clone.LayoutOrder = idx
local btn = clone:FindFirstChild("Button")
local icon = btn and btn:FindFirstChild("Icon")
if icon then icon.Image = af[w] or "" icon.ImageColor3 = Color3.fromRGB(255, 255, 255) end
local ttl = btn and btn:FindFirstChild("Title")
if ttl then ttl.Visible = true ttl.Text = w ttl.TextTransparency = 0 end
local lk = btn and btn:FindFirstChild("Locked")
if lk then lk.Visible = false end
clone.ZIndex = 2
clone.Parent = container
P.slots[w] = clone
if btn then
for _, c in ipairs(SC_buttonEffect(btn)) do table.insert(P.conns, c) end
table.insert(P.conns, btn.MouseButton1Click:Connect(function()
SC_setEquipped(w, ctype, isEq(w) and nil or name)
updateEquipped()
end))
local hovered = false
table.insert(P.conns, btn.MouseEnter:Connect(function() if not hovered then hovered = true clone.ZIndex += 10 end end))
table.insert(P.conns, btn.MouseLeave:Connect(function() if hovered then hovered = false clone.ZIndex -= 10 end end))
end
end
end
updateEquipped()
if layout and list then
local function upd() list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y) end
table.insert(P.conns, layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(upd))
upd()
end
local closeBtn = frame:FindFirstChild("Close")
if closeBtn then
table.insert(P.conns, closeBtn.MouseButton1Click:Connect(function() SC_closeInspectCosmetic(false) end))
for _, c in ipairs(SC_buttonEffect(closeBtn)) do table.insert(P.conns, c) end
end
table.insert(P.conns, prompts.MouseButton1Click:Connect(function()
local mp = SC_UIS2:GetMouseLocation()
local ap, asz = frame.AbsolutePosition, frame.AbsoluteSize
if mp.X < ap.X or mp.X > ap.X + asz.X or mp.Y < ap.Y or mp.Y > ap.Y + asz.Y then SC_closeInspectCosmetic(false) end
end))
-- Prompt:Open presentation + PromptSystem background fade (both ported exactly)
frame.Parent = prompts
frame.Position = UDim2.new(0.5, 0, 0.625, 0)
frame:TweenPosition(UDim2.new(0.5, 0, 0.5, 0), "Out", "Back", 0.25, true)
prompts.Visible = true
if P.bg then
local myP = P
task.spawn(function()
SC_renderstepLoop((1 - P.bg.BackgroundTransparency) * 100, 100, 4, function(p7)
if SC_curPrompt ~= myP then return true end
local v14 = 1 - (1 - p7 / 100) ^ 5
P.bg.BackgroundTransparency = 1 - 0.667 * v14
end)
end)
end
end
-- ===== Finishers (2026 patch): local 1:1 port of Modules.Finisher + Modules.Finishers.* =====

-- victim body is cloned locally (original hidden via LocalTransparencyModifier) so ragdoll/

-- anchor/knockback physics render exactly like native; sounds route via the Finisher group.


SCF_CONSTANTS = {IS_CLIENT = true, IS_SERVER = false, IS_STUDIO = false,
    HEADSHOT_IMAGE = "https://www.roblox.com/headshot-thumbnail/image?userId=%s&width=420&height=420&format=png"}
SCF_CosmeticLibrary = {}
SCF_utilScript = ReplicatedStorage :WaitForChild("Modules"):FindFirstChild("Utility")
SCF_Collisions = {
    SetDescendants = function(_, inst, group)
        if not inst then return end
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("BasePart") then d.CollisionGroup = group end
        end
        if inst:IsA("BasePart") then inst.CollisionGroup = group end
    end,
    ClearSetDescendantsLogic = function() end,
}
SCF_DuelLibrary = {
    EMPTY_TEAM_COLOR = Color3.fromRGB(127, 127, 127),
    GetTeamColor = function(_, _, fallback)
        return fallback or Color3.fromRGB(127, 127, 127)
    end,
}
SCF_FighterController = {
    GetFighter = function()
        return {Get = function() return true end}
    end,
}
SCF_CameraController = {_off = {}}
function SCF_CameraController:SetExternalFOVOffset(key, val)
    if val == 0 then self._off[key] = nil else self._off[key] = val end
    local total = 0
    for _, v in pairs(self._off) do total = total + v end
    self._total = total
end
pcall(function() game:GetService("RunService"):UnbindFromRenderStep("SCF_FOV") end)
game:GetService("RunService"):BindToRenderStep("SCF_FOV", Enum.RenderPriority.Camera.Value + 1, function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local total = SCF_CameraController._total or 0
    if total ~= 0 then
        if not SCF_CameraController._baseFov then SCF_CameraController._baseFov = cam.FieldOfView end
        cam.FieldOfView = SCF_CameraController._baseFov + total
    elseif SCF_CameraController._baseFov then
        cam.FieldOfView = SCF_CameraController._baseFov
        SCF_CameraController._baseFov = nil
    end
end)
function SCF_setNetOwner(part, owner)
    pcall(function() part:SetNetworkOwner(owner) end)
end

SCF_BetterDebris = (function()
local RunService = game:GetService("RunService")
local t1 = {}

t1.__index = t1

function t1._new() -- line: 6
    -- upvalues: t1 (copy)
    local self = setmetatable({}, t1)

    self._items = {}
    self:_Init()

    return self
end

function t1.AddItem(p1, p2, p3) -- line: 20
    if p2 then
        p1._items[p2] = tick() + p3
    end
end

function t1._Init(p4) -- line: 30
    -- upvalues: RunService (copy)
    RunService.Heartbeat:Connect(function() -- line: 31
        -- upvalues: p4 (copy)
        local t3 = {}

        for v2, v3 in pairs(p4._items) do
            if v3 < tick() then
                v2:Destroy()
                t3[v2] = true
            end
        end

        for v4 in pairs(t3) do
            p4._items[v4] = nil
        end
    end)
end

return t1._new()
end)()

SCF_Spring = (function()
local t1 = {}

function t1.new(p1, p2, p3, p4) -- line: 38
    -- upvalues: t1 (copy)
    p1 = p1 or 0
    p4 = p4 or os.clock

    return (setmetatable({
        _clock = p4,
        _time0 = p4(),
        _position0 = p1,
        _velocity0 = 0 * p1,
        _target = p1,
        _damper = p2 or 1,
        _speed = p3 or 1
    }, t1))
end

function t1.Impulse(p5, p6) -- line: 58
    p5.Velocity += p6
end

function t1.TimeSkip(p7, p8) -- line: 67
    local v3 = p7._clock()
    local v4, v5 = p7:_positionVelocity(v3 + p8)

    p7._position0 = v4
    p7._velocity0 = v5
    p7._time0 = v3
end

function t1.__index(p9, p10) -- line: 143
    -- upvalues: t1 (copy)
    if t1[p10] then
        return t1[p10]
    end

    if p10 == "Value" or p10 == "Position" or p10 == "p" then
        return (p9:_positionVelocity(p9._clock()))
    end

    if p10 == "Velocity" or p10 == "v" then
        local _, v6 = p9:_positionVelocity(p9._clock())

        return v6
    end

    if p10 == "Target" or p10 == "t" then
        return p9._target
    end

    if p10 == "Damper" or p10 == "d" then
        return p9._damper
    end

    if p10 == "Speed" or p10 == "s" then
        return p9._speed
    end

    if p10 == "Clock" then
        return p9._clock
    end

    error(("%q is not a valid member of Spring"):format((tostring(p10))), 2)
end

function t1.__newindex(p11, p12, p13) -- line: 165
    local v7 = p11._clock()

    if p12 ~= "Value" and p12 ~= "Position" and p12 ~= "p" then
        if p12 == "Velocity" or p12 == "v" then
            p11._position0 = p11:_positionVelocity(v7)
            p11._velocity0 = p13
            p11._time0 = v7
        elseif p12 == "Target" or p12 == "t" then
            local v8, v9 = p11:_positionVelocity(v7)

            p11._position0 = v8
            p11._velocity0 = v9
            p11._target = p13
            p11._time0 = v7
        elseif p12 == "Damper" or p12 == "d" then
            local v10, v11 = p11:_positionVelocity(v7)

            p11._position0 = v10
            p11._velocity0 = v11
            p11._damper = p13
            p11._time0 = v7
        elseif p12 == "Speed" or p12 == "s" then
            local v12, v13 = p11:_positionVelocity(v7)

            p11._position0 = v12
            p11._velocity0 = v13

            if p13 < 0 then
                p11._speed = 0
            else
                p11._speed = p13
            end

            p11._time0 = v7
        elseif p12 == "Clock" then
            local v14, v15 = p11:_positionVelocity(v7)

            p11._position0 = v14
            p11._velocity0 = v15
            p11._clock = p13
            p11._time0 = p13()
        else
            error(("%q is not a valid member of Spring"):format((tostring(p12))), 2)
        end
    else
        local _, v16 = p11:_positionVelocity(v7)

        p11._position0 = p13
        p11._velocity0 = v16
        p11._time0 = v7
    end
end

function t1._positionVelocity(p14, p15) -- line: 207
    local _position0, _velocity0, _target, _damper = p14._position0, p14._velocity0, p14._target, p14._damper
    local _speed = p14._speed
    local v17 = _speed * (p15 - p14._time0)
    local v18 = _damper * _damper
    local v19, v20, v21

    if v18 < 1 then
        v19 = math.sqrt(1 - v18)

        local v24 = math.exp(-_damper * v17) / v19

        v20 = v24 * math.cos(v19 * v17)
        v21 = v24 * math.sin(v19 * v17)
    elseif v18 == 1 then
        v20 = math.exp(-_damper * v17) / 1
        v19 = 1
        v21 = v20 * v17
    else
        v19 = math.sqrt(v18 - 1)

        local v30 = math.exp((-_damper + v19) * v17) / (2 * v19)
        local v32 = math.exp((-_damper - v19) * v17) / (2 * v19)

        v20 = v30 + v32
        v21 = v30 - v32
    end

    local v33 = v19 * v20 + _damper * v21
    local v34 = 1 - (v19 * v20 + _damper * v21)
    local v35 = v21 / _speed
    local v36 = -_speed * v21
    local v37 = _speed * v21
    local v38 = v19 * v20 - _damper * v21

    return v33 * _position0 + v34 * _target + v35 * _velocity0, v36 * _position0 + v37 * _target + v38 * _velocity0
end

return t1
end)()

SCF_Utility = {_particle_hashes = {}, _cached_sound_groups = {}}

function SCF_Utility.GetSoundGroup(p134, p135) -- line: 827
    -- upvalues: SoundService (copy)
    p135 = p135 or "Other"

    if not p134._cached_sound_groups[p135] then
        p134._cached_sound_groups[p135] = game:GetService("SoundService"):FindFirstChild(p135, true)
    end

    return p134._cached_sound_groups[p135]
end

function SCF_Utility.PlayParticles(p107, p108) -- line: 607
    if p108 then
        assert(typeof(p108) == "Instance" or typeof(p108) == "table", "Argument 1 invalid, expected an Instance or table")

        local v105 = typeof(p108) == "Instance"
        local v106 = v105 and not p108:IsDescendantOf(workspace)
        local v107

        if v105 and not v106 then
            if not p107._particle_hashes[p108] then
                p107._particle_hashes[p108] = 0

                local connection

                connection = p108.AncestryChanged:Connect(function() -- line: 625
                    -- upvalues: p107 (copy), p108 (copy), connection (ref)
                    if p108:IsDescendantOf(workspace) then
                        return
                    end

                    connection:Disconnect()
                    p107._particle_hashes[p108] = nil
                end)
            end

            p107._particle_hashes[p108] += 1
            v107 = p107._particle_hashes[p108]
        end

        local Descendants

        if v105 then
            Descendants = p108:GetDescendants()
            table.insert(Descendants, p108)
        else
            Descendants = {}

            for _, v108 in pairs(p108) do
                table.insert(Descendants, v108)

                for _, descendant in pairs(v108:GetDescendants()) do
                    table.insert(Descendants, descendant)
                end
            end
        end

        for _, v109 in pairs(Descendants) do
            if v109:IsA("ParticleEmitter") then
                local v110 = v109:GetAttribute("EmitCount") or 0
                local v111 = v109:GetAttribute("EmitDelay") or 0
                local v112 = v109:GetAttribute("EmitDuration") or 0

                if v111 > 0 then
                    task.delay(v111, v109.Emit, v109, v110)
                else
                    task.spawn(v109.Emit, v109, v110)
                end

                if v112 > 0 then
                    task.defer(function() -- line: 667
                        -- upvalues: v109 (copy), v112 (copy)
                        v109.Enabled = true
                        task.wait(v112)
                        v109.Enabled = false
                    end)
                end
            elseif v109:IsA("Light") then
                local v113 = v109:GetAttribute("Brightness") or 0
                local v114 = v109:GetAttribute("DecaySpeed") or 1

                if not v106 then
                    task.spawn(function() -- line: 678
                        -- upvalues: p107 (copy), p108 (copy), v105 (copy), v107 (ref), v109 (copy), v113 (copy), v114 (copy)
                        v109.Brightness = v113
                        v109.Enabled = true
                        p107:RenderstepForLoop(0, 100, 10 * v114, function(p109) -- line: 682
                            -- upvalues: p107 (copy), p108 (copy), v105 (copy), v107 (ref), v109 (copy), v113 (copy)
                            if v105 and p107._particle_hashes[p108] ~= v107 then
                                return true
                            end

                            v109.Brightness = v113 * (1 - p109 / 100)
                        end)

                        if not p107._particle_hashes[p108] then
                            v109.Brightness = 0
                            v109.Enabled = false
                        end
                    end)
                end
            end
        end
    end
end

function SCF_Utility.ScaleParticleEmitter(_, p89, p90) -- line: 523
    local v87 = if p89:IsA("ParticleEmitter") then {} else p89:GetDescendants()

    table.insert(v87, p89)

    for _, v88 in pairs(v87) do
        if v88:IsA("ParticleEmitter") then
            local t9 = {}

            for _, v89 in pairs(v88.Size.Keypoints) do
                table.insert(t9, NumberSequenceKeypoint.new(v89.Time, v89.Value * p90, v89.Envelope * p90))
            end

            v88.Size = NumberSequence.new(t9)
            v88.Speed = NumberRange.new(v88.Speed.Min * p90, v88.Speed.Max * p90)
            v88.Acceleration *= p90 ^ 2
        end
    end
end

function SCF_Utility.StringLessThan(_, p111, p112) -- line: 701
    if p111 == p112 then
        return false
    end

    for i = 1, math.min(#p111, #p112) do
        local v118 = string.byte((string.sub(p111, i, i)))
        local v120 = string.byte((string.sub(p112, i, i)))

        if v118 ~= v120 then
            return v118 < v120
        end
    end

    return #p111 < #p112
end

function SCF_Utility.CloneTable(p113, p114, p115) -- line: 720
    local t14 = {}

    for v121, v122 in pairs(p114) do
        if p115 then
            t14[v121] = v122
        elseif typeof(v122) == "table" then
            t14[v121] = p113:CloneTable(v122)
        else
            t14[v121] = v122
        end
    end

    return t14
end

function SCF_Utility.MakeSafeRaycastResult(_, p119, p120, p121, p122) -- line: 751
    return {
        Position = p119 and p119.Position or p120 + p121 * p122,
        Distance = p119 and p119.Distance or p122,
        Instance = p119 and p119.Instance or nil,
        Material = p119 and p119.Material or nil,
        Normal = p119 and p119.Normal or nil
    }
end

function SCF_Utility.Raycast(p123, p124, p125, p126, p127, p128, p129) -- line: 767
    -- upvalues: BetterDebris (copy)
    assert(typeof(p124) == "Vector3", "Argument 1 invalid, expected a Vector3")
    assert(typeof(p125) == "Vector3", "Argument 2 invalid, expected a Vector3")
    assert(typeof(p126) == "number", "Argument 3 invalid, expected a number")
    assert(not p127 or typeof(p127) == "table", "Argument 4 invalid, expected a table or nil")
    assert(not p128 or typeof(p128) == "EnumItem", "Argument 5 invalid, expected a RaycastFilterType")
    assert(not p129 or typeof(p129) == "boolean", "Argument 6 invalid, expected a boolean or nil")
    p127 = p127 or {}
    p128 = p128 or Enum.RaycastFilterType.Exclude

    local v136 = (p125 - p124).Unit * p126
    local v137 = RaycastParams.new()

    v137.FilterDescendantsInstances = p127
    v137.FilterType = p128
    v137.IgnoreWater = true

    local v138 = p123:MakeSafeRaycastResult(workspace:Raycast(p124, v136, v137), p124, (p125 - p124).Unit, p126)

    if p129 then
        local Magnitude = (p124 - v138.Position).Magnitude
        local Part = Instance.new("Part")

        Part.Color = Color3.fromHSV(math.random(), 1, 1)
        Part.Material = Enum.Material.Neon
        Part.Anchored = true
        Part.CanCollide = false
        Part.Size = Vector3.new(0.01, 0.01, Magnitude)
        Part.CFrame = CFrame.new(p124, v138.Position) * CFrame.new(0, 0, -Magnitude / 2)
        Part.Parent = workspace
        SCF_BetterDebris:AddItem(Part, 10)
    end

    return v138
end

function SCF_Utility.Knockback(_, p77, p78, p79) -- line: 435
    -- upvalues: BetterDebris (copy)
    p77.Velocity = Vector3.new(0, 0, 0)

    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(if math.abs(p78.X) > 0.1 then 1 else 0, if math.abs(p78.Y) > 0.1 then 1 else 0, math.abs(p78.Z) > 0.1 and 1 or 0) * 100000
    BodyVelocity.Velocity = p78
    BodyVelocity.Parent = p77
    SCF_BetterDebris:AddItem(BodyVelocity, 0.2)

    if p79 then
        SCF_BetterDebris:AddItem(BodyVelocity, p79)
        task.delay(p79, function() -- line: 447
            -- upvalues: p77 (copy)
            p77.Velocity = Vector3.new(0, 0, 0)
        end)
    end

    return BodyVelocity
end

function SCF_Utility.CreateSound(p136, p137, p138, p139, p140, p141, p142, p143, p144, p145, p146)
    local Part
    if typeof(p140) == "Vector3" then
        Part = Instance.new("Part")
        Part.CFrame = CFrame.new(p140)
        Part.Size = Vector3.new(1, 1, 1)
        Part.Transparency = 1
        Part.CastShadow = false
        Part.CanCollide = false
        Part.CanTouch = false
        Part.CanQuery = false
        Part.Anchored = true
        Part.Parent = workspace
        SCF_BetterDebris:AddItem(Part, p142 or 60)
    elseif p140 == "script" then
        Part = SCF_utilScript or game:GetService("SoundService")
    else
        Part = p140
    end
    local Sound = Instance.new("Sound")
    Sound.SoundId = p137
    Sound.Volume = p138 or 1
    Sound.PlaybackSpeed = p139 or 1
    Sound.RollOffMinDistance = p143 or 50
    Sound.RollOffMaxDistance = p144 or 400
    Sound.RollOffMode = Enum.RollOffMode.Inverse
    Sound.SoundGroup = p136:GetSoundGroup(p145)
    pcall(function() Sound:AddTag("AudioVisualizer") end)
    for v157, v158 in pairs(p146 or {}) do
        Sound[v157] = v158
    end
    Sound.Parent = Part
    if p141 then
        Sound:Play()
    end
    if p142 then
        SCF_BetterDebris:AddItem(Sound, p142)
    end
    return Sound
end

function SCF_Utility.RenderstepForLoop(_, ...)
    return SC_renderstepLoop(...)
end

SCF_Finisher = (function()
local Utility = SCF_Utility
local t1 = {}

t1.__index = t1

function t1.new(p1, p2, p3) -- line: 21
    -- upvalues: t1 (copy)
    assert(typeof(p1) == "Instance" and (p1:IsA("Humanoid") or p1:IsA("BasePart")), "Argument 1 invalid, expected a Humanoid or BasePart")

    local self = setmetatable({}, t1)

    self._subject = p1
    self._is_humanoid = self._subject:IsA("Humanoid")
    self._is_final_finisher = p2
    self._eliminator = p3
    self._anchor_model_hash = 0
    self._destroy_these = {}
    self._connections = {}
    self._threads = {}
    self._destroyed = false
    self._serial = nil
    self._seed = math.random(1, 1E+06)
    self._original_collision_groups = {}
    self._ragdolled = false
    self:_Init()

    return self
end

function t1:CreateSound(p5, p6, p7, p8, p9, p10, p11, p12, _, p14) -- line: 49
    -- upvalues: Utility (copy)
    local v6 = Utility:CreateSound(p5, p6, p7, p8 or self._is_humanoid and self._subject.RootPart, p9, p10, p11, p12, self:_GetSoundGroup(), p14)

    table.insert(self._destroy_these, v6)

    return v6
end

function t1:Simulate(p16) -- line: 58
    -- upvalues: StudioPing (copy), IS_STUDIO (copy)
    local BindableEvent = Instance.new("BindableEvent")

    table.insert(self._destroy_these, BindableEvent)

    local n1 = 0

    task.spawn(function() -- line: 64
        -- upvalues: self (copy), p16 (copy), BindableEvent (copy), n1 (ref), IS_STUDIO (copy)
        local PlayServer = self.PlayServer
        local ok, result = pcall(PlayServer, self, true)

        if not ok then
            if p16 then
                p16(result)
            end

            if IS_STUDIO then
                error(result)
            end
        end

        n1 += 1
        BindableEvent:Fire()
    end)
    task.spawn(function() -- line: 79
        -- upvalues: self (copy), p16 (copy), BindableEvent (copy), n1 (ref), StudioPing (copy), IS_STUDIO (copy)
        if StudioPing and StudioPing > 0 then
            wait(StudioPing / 1000)
        end

        local PlayClient = self.PlayClient
        local ok, result = pcall(PlayClient, self, true)

        if not ok then
            if p16 then
                p16(result)
            end

            if IS_STUDIO then
                error(result)
            end
        end

        n1 += 1
        BindableEvent:Fire()
    end)

    while n1 < 2 do
        BindableEvent.Event:Wait()
    end
end

function t1.PlayServer(_, _) -- line: 103
end

function t1.PlayClient(_, _) -- line: 107
end

function t1:SetSerial(p22) -- line: 111
    self._serial = p22
end

function t1:Serialize() -- line: 115
    return {
        Seed = self._seed
    }
end

function t1:Destroy() -- line: 123
    self._destroyed = true

    for _, v7 in pairs(self._connections) do
        v7:Disconnect()
    end

    for _, v8 in pairs(self._destroy_these) do
        v8:Destroy()
    end

    for _, v9 in pairs(self._threads) do
        local cancel = task.cancel

        pcall(cancel, v9)
    end
end

function t1:_SetupProp(p26) -- line: 143
    if self._is_humanoid then
        local function get_motor6d(p27) -- line: 148
            -- upvalues: p26 (copy)
            for _, child in pairs(p26:GetChildren()) do
                if child.Name == p27 and child:IsA("Motor6D") then
                    return child
                end
            end
        end

        local t3 = {}

        for _, child in pairs(p26:GetChildren()) do
            if child:IsA("BasePart") then
                local clone = child:Clone()

                table.insert(self._destroy_these, clone)

                local clone2 = get_motor6d(clone.Name):Clone()

                table.insert(self._destroy_these, clone2)
                clone2.Part1 = clone
                clone2.Part0 = self._subject.RootPart
                clone2.Parent = self._subject.RootPart

                local function format(p28) -- line: 173
                    if not p28:IsA("BasePart") then
                        return
                    end

                    p28.CanCollide = false
                    p28.CanTouch = false
                    p28.CanQuery = false
                    p28.Massless = true
                end

                for _, descendant in pairs(clone:GetDescendants()) do
                    if descendant:IsA("BasePart") then
                        descendant.CanCollide = false
                        descendant.CanTouch = false
                        descendant.CanQuery = false
                        descendant.Massless = true
                    end
                end

                if clone:IsA("BasePart") then
                    clone.CanCollide = false
                    clone.CanTouch = false
                    clone.CanQuery = false
                    clone.Massless = true
                end

                clone:PivotTo(self._subject.RootPart.CFrame)
                clone.Parent = self._subject.Parent

                for _, descendant in pairs(clone:GetDescendants()) do
                    if descendant:IsA("ParticleEmitter") then
                        descendant:SetAttribute("IgnoreVisibilityCheck", true)
                    end
                end

                table.insert(t3, clone)
            end
        end

        return table.unpack(t3)
    end
end

function t1:_GetSoundGroup()
    return "Finisher"
end

function t1._GetGroundPosition(_, p31, p32) -- line: 212
    -- upvalues: Utility (copy)
    return Utility:Raycast(p31, p31 + Vector3.new(0, -100, 0), 100, p32, Enum.RaycastFilterType.Exclude).Position
end

function t1:_HideBody(p34) -- line: 216
    for _, v12 in pairs(self:_GetObjects(true)) do
        if not p34 or not table.find(p34, v12) then
            if v12:IsA("BasePart") then
                v12.Transparency = 1
                v12.Size = Vector3.new(0, 0, 0)
            elseif v12 ~= self._subject then
                v12:Destroy()
            end
        end
    end
end

function t1:_GetObjects(p36) -- line: 231
    local v13, v14

    if self._is_humanoid then
        if self._subject.Parent then
            local v15 = self._subject.Parent[if p36 then "GetDescendants" else "GetChildren"](self._subject.Parent)

            if v15 then
                v13 = v15
                v14 = true
            else
                v14 = false
            end
        else
            local t4 = {}

            if t4 then
                v13 = t4
                v14 = true
            else
                local v16 = self._subject.Parent[if p36 then "GetDescendants" else "GetChildren"](self._subject.Parent)

                if v16 then
                    v13 = v16
                    v14 = true
                else
                    v14 = false
                end
            end
        end
    else
        v14 = false
    end

    if not v14 then
        v13 = { self._subject }
    end

    return v13
end

function t1:_BreakJoints() -- line: 235
    if self._is_humanoid and self._subject.Parent then
        for _, descendant in pairs(self._subject.Parent:GetDescendants()) do
            if descendant:IsA("Motor6D") then
                descendant.Part0 = nil
                descendant.Part1 = nil
                descendant:Destroy()
            elseif descendant:IsA("MeshPart") then
                descendant.AssemblyLinearVelocity = self._subject.RootPart.AssemblyLinearVelocity
                descendant.AssemblyAngularVelocity = self._subject.RootPart.AssemblyAngularVelocity

                if descendant.Name == "Head" and descendant.Parent == self._subject.Parent then
                    descendant.CanCollide = true
                end
            end
        end

        self._subject.Parent.DescendantAdded:Connect(function(p38) -- line: 255
            if not p38:IsA("Motor6D") then
                return
            end

            p38.Part0 = nil
            p38.Part1 = nil
            task.defer(p38.Destroy, p38)
        end)
    end
end

function t1:_AnchorModel(p40, p41) -- line: 266
    -- upvalues: v1 (copy)
    self._anchor_model_hash += 1

    local _anchor_model_hash = self._anchor_model_hash

    if self._is_humanoid then
        local v17 = p40 or 3
        local v18 = p41 == nil or p41

        local function anchor() -- line: 277
            -- upvalues: self (copy), _anchor_model_hash (copy), v18 (copy), v1 (copy)
            if self._subject.Parent and _anchor_model_hash == self._anchor_model_hash then
                for _, descendant in pairs(self._subject.Parent:GetDescendants()) do
                    if descendant:IsA("BasePart") then
                        if false then end

                        self._original_collision_groups[descendant] = self._original_collision_groups[descendant] or descendant.CollisionGroup

                        if v18 then
                            descendant.CollisionGroup = "Noclip"
                        else
                            descendant.CollisionGroup = self._original_collision_groups[descendant] or descendant.CollisionGroup
                        end

                        descendant.Anchored = v18
                    end
                end
            end
        end

        if v17 <= 0 then
            task.spawn(anchor)
        else
            task.delay(v17 or 3, anchor)
        end
    end
end

function t1:_Ragdoll() -- line: 304
    if not (self._is_humanoid and self._subject.Parent) then
        return
    end

    self._ragdolled = true

    for _, descendant in pairs(self._subject.Parent:GetDescendants()) do
        if descendant:IsA("AnimationConstraint") then
            descendant.Enabled = false
        elseif descendant:IsA("Motor6D") then
            local Attachment = Instance.new("Attachment")

            Attachment.CFrame = descendant.C0
            Attachment.Name = descendant.Name .. " - A0"
            Attachment.Parent = descendant.Part0

            local Attachment2 = Instance.new("Attachment")

            Attachment2.CFrame = descendant.C1
            Attachment2.Name = descendant.Name .. " - A1"
            Attachment2.Parent = descendant.Part1

            local BallSocketConstraint = Instance.new("BallSocketConstraint")

            BallSocketConstraint.Attachment0 = Attachment
            BallSocketConstraint.Attachment1 = Attachment2
            BallSocketConstraint.Name = "RagdollBSC"
            BallSocketConstraint.LimitsEnabled = true
            BallSocketConstraint.TwistLimitsEnabled = true
            BallSocketConstraint.MaxFrictionTorque = 10
            BallSocketConstraint.Parent = descendant.Part0
            descendant:Destroy()
        end
    end

    self._subject.Parent.DescendantAdded:Connect(function(p43) -- line: 343
        if p43:IsA("Motor6D") then
            task.defer(p43.Destroy, p43)
        end
    end)
end

function t1:_InternalThread(p45, ...) -- line: 350
    -- upvalues: IS_STUDIO (copy)
    local v19

    if IS_STUDIO then
        v19 = p45(...)
    else
        local function v20(...) -- line: 356
            -- upvalues: p45 (copy), v19 (ref)
            v19 = p45(...)
        end

        pcall(v20, ...)
    end

    table.insert(self._threads, v19)

    return v19
end

function t1:_Setup() -- line: 366
    -- upvalues: CONSTANTS (copy)
    if self._is_humanoid and false then
        for _, child in pairs(self._subject:GetChildren()) do
            if child:IsA("NumberValue") then
                task.defer(child.Destroy, child)
            end
        end
    end
end

function t1:_Init() -- line: 378
    self._subject.Destroying:Connect(function() -- line: 379
        -- upvalues: self (copy)
        self:Destroy()
    end)
    self:_Setup()
end

return t1
end)()

SCF_Finishers = {}

SCF_FinishersFolder = ReplicatedStorage :WaitForChild("Modules"):WaitForChild("Finishers")

function SCF_module(name) return SCF_FinishersFolder:FindFirstChild(name) end

SCF_Finishers["MISSING_FINISHER"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(_) -- line: 20
end

function self.PlayClient(_) -- line: 24
end

function self._Init(_) -- line: 32
end

return self
end)(SCF_module("MISSING_FINISHER"))

SCF_Finishers["Ragdoll"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(_) -- line: 25
end

function self._Init(_) -- line: 33
end

return self
end)(SCF_module("Ragdoll"))
SCF_Ragdoll = SCF_Finishers["Ragdoll"]

SCF_Finishers["Stiff"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    p1:_AnchorModel()
end

function self.PlayClient(_) -- line: 24
end

function self._Init(_) -- line: 32
end

return self
end)(SCF_module("Stiff"))

SCF_Finishers["5B Visits"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local v1 = CFrame.Angles(0, 3.141592653589793, 0) * CFrame.Angles(1.5707963267948966, 0, 1.5707963267948966) * CFrame.Angles(0, -1.5707963267948966, 0)
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Finisher (copy), self (copy)
    local v4 = setmetatable(Finisher.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayServer(p1, ...) -- line: 27
    -- upvalues: Finisher (copy)
    Finisher.PlayServer(p1, ...);
    (p1._is_humanoid and p1._subject.RootPart or p1._subject).Anchored = true
    wait(3.15)

    for _, v5 in pairs(p1:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Anchored = true
            v5.CanCollide = false
            v5.CollisionGroup = "Noclip"
        end
    end
end

function self.PlayClient(p2) -- line: 45
    -- upvalues: RunService (copy), Players (copy), Utility (copy), v1 (copy)
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject

    if p2._is_humanoid then
        local function v6() -- line: 49
            -- upvalues: p2 (copy)
            local Animation = Instance.new("Animation")

            Animation.AnimationId = "rbxassetid://102021872417441"
            p2._subject:LoadAnimation(Animation):Play()
        end

        pcall(v6)
    end

    local clone
    local clone2 = script:WaitForChild("Sign"):Clone()

    clone2.Parent = workspace
    table.insert(p2._destroy_these, clone2)
    p2:CreateSound("rbxassetid://8970814778", 1, 0.9, nil, true, 5)

    local v7 = CFrame.new(0, 256, 0)
    local identity = CFrame.identity
    local _ = clone2.Size
    local v8 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 72
        -- upvalues: RootPart (copy), clone (ref), clone2 (copy), v7 (copy), identity (copy), v8 (copy), v1 (copy)
        local v10 = math.clamp((tick() - v8) / 3.15, 0, 1) ^ 2
        local _ = math.clamp((tick() - (v8 + 3.15)) / 4, 0, 1) ^ 2
        local Position = clone and clone.Position or RootPart.Position
        local v14 = CFrame.new(Position) * v7:Lerp(identity, v10) + Vector3.new(0, clone2.Size.X / 2, 0)
        local v15 = CFrame.new(v14.Position * Vector3.new(1, 0, 1), workspace.CurrentCamera.CFrame.Position * Vector3.new(1, 0, 1))

        clone2:PivotTo(v14 * (v15.LookVector == v15.LookVector and v15.Rotation or CFrame.identity) * v1)
    end)

    table.insert(p2._connections, connection)
    wait(3.15)
    p2:CreateSound("rbxassetid://105824621418784", 1.25, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://89635888410432", 1.25, 1, nil, true, 5)

    local Camera = Instance.new("Camera")

    clone = script.Flattened:Clone()

    local v16 = CFrame.new(RootPart.Position)

    clone.CFrame = v16
    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(descendant, 3)
        end
    end

    Utility:PlayParticles(clone)

    local SurfaceGui = clone.SurfaceGui

    SurfaceGui.ViewportFrame.CurrentCamera = Camera
    SurfaceGui.Adornee = clone
    SurfaceGui.Parent = Players.LocalPlayer.PlayerGui
    table.insert(p2._destroy_these, SurfaceGui)

    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

    Parent.Archivable = true

    local clone3 = Parent:Clone()

    clone3:PivotTo(clone3:GetPivot().Rotation)
    clone3.Parent = SurfaceGui.ViewportFrame
    Camera.CFrame = CFrame.new(Vector3.new(0, 15, 0), (Vector3.new(0, 0, 0))) * CFrame.Angles(0, 0, 3.141592653589793)
    Camera.FieldOfView = 30
    Camera.Parent = SurfaceGui.ViewportFrame

    for _, descendant in pairs(Parent:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Transparency = 1
        elseif descendant:IsA("ParticleEmitter") then
            descendant:Destroy()
        elseif descendant:IsA("Beam") then
            descendant:Destroy()
        elseif descendant:IsA("Trail") then
            descendant:Destroy()
        elseif descendant:IsA("Decal") then
            descendant:Destroy()
        end
    end

    wait(2)
    clone.CanCollide = false
    wait(2)
    connection:Disconnect()
    clone2:Destroy()
end

function self._Init(_) -- line: 144
end

return self
end)(SCF_module("5B Visits"))

SCF_Finishers["Acid Splash"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(255, 255, 255)
            v4.Material = Enum.Material.SmoothPlastic
            v4.MaterialVariant = ""

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic")
            or v4:IsA("Accessory") then
            v4:Destroy()
        end
    end

    local clone = script.Particles.Attachment:Clone()

    clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
    table.insert(p1._destroy_these, clone)
    Utility:PlayParticles(clone)

    if p1._is_humanoid then
        local clone = script.Face:Clone()

        clone.Parent = p1._subject.Parent and p1._subject.Parent:FindFirstChild("Head")
        table.insert(p1._destroy_these, clone)
    end

    p1:CreateSound("rbxassetid://79150386787758", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
    p1:CreateSound("rbxassetid://125902611007483", 1.25, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 58
end

return self
end)(SCF_module("Acid Splash"))

SCF_Finishers["Ascend"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    (p1._is_humanoid and p1._subject.RootPart or p1._subject).Anchored = true
end

function self.PlayClient(p2) -- line: 30
    -- upvalues: RunService (copy), Utility (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://134648473605383"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Explosion.Attachment:Clone()

    clone.Parent = RootPart
    Utility:PlayParticles(clone)
    script.Idle.Attachment:Clone().Parent = p2._is_humanoid and p2._subject.Parent.UpperTorso or p2._subject
    p2:CreateSound("rbxassetid://86210336908274", 1, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://112056531317514", 1, 1, nil, true, 5)
    wait(1)

    local t2 = {}

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart")
            or v4:IsA("Decal")
            or v4:IsA("Texture")
            or v4:IsA("Beam")
            or v4:IsA("ParticleEmitter")
            or v4:IsA("Trail") then
            t2[v4] = true
        end
    end

    local v5 = tick()

    while tick() < v5 + 0.3333333333333333 do
        local v7 = 1 - (1 - math.clamp((tick() - v5) / 0.3333333333333333, 0, 1)) ^ 3

        for v8 in pairs(t2) do
            v8.LocalTransparencyModifier = v7
        end

        RunService.RenderStepped:Wait()
    end

    p2:_HideBody()
end

function self._Init(_) -- line: 84
end

return self
end)(SCF_module("Ascend"))

SCF_Finishers["BANG!"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 27
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 4)

        local BodyVelocity = Instance.new("BodyVelocity")

        BodyVelocity.MaxForce = Vector3.new(1E+05, 0, 1E+05)
        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        BodyVelocity.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 4)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://139485945992954"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.95)
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 63
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://139485945992954"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 4)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 77
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.95)
        p2:CreateSound("rbxassetid://137835445333923", 1, 1.25 + 0.25 * math.random(), nil, true, 10)
    end
end

function self._Init(_) -- line: 102
end

return self
end)(SCF_module("BANG!"))

SCF_Finishers["BONK!"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 24
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)
    wait(1.0833333333333333)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Anchored = true
            v4.CanCollide = false
            v4.CollisionGroup = "Noclip"
        end
    end
end

function self.PlayClient(p2, ...) -- line: 38
    -- upvalues: RunService (copy), Players (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v5 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 48
        -- upvalues: RootPart (copy), v5 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v5 - Vector3.new(0, 1.5, 0))
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://85156927480464", 2, 0.75, nil, true, 5)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        wait(1.0833333333333333)
        p2:CreateSound("rbxassetid://4164190231", 1, 1 + 0.1 * math.random(), nil, true, 5)

        local Camera = Instance.new("Camera")
        local clone2 = script.Flattened:Clone()

        clone2.CFrame = CFrame.new(RootPart.Position)
        clone2.Parent = workspace
        table.insert(p2._destroy_these, clone2)

        for _, descendant in pairs(clone2:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                Utility:ScaleParticleEmitter(descendant, 2)
            end
        end

        Utility:PlayParticles(clone2)

        local SurfaceGui = clone2.SurfaceGui

        SurfaceGui.ViewportFrame.CurrentCamera = Camera
        SurfaceGui.Adornee = clone2
        SurfaceGui.Parent = Players.LocalPlayer.PlayerGui
        table.insert(p2._destroy_these, SurfaceGui)

        local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

        Parent.Archivable = true

        local clone3 = Parent:Clone()

        clone3:PivotTo(clone3:GetPivot().Rotation)
        clone3.Parent = SurfaceGui.ViewportFrame
        Camera.CFrame = CFrame.new(Vector3.new(0, 15, 0), (Vector3.new(0, 0, 0))) * CFrame.Angles(0, 0, 3.141592653589793)
        Camera.FieldOfView = 30
        Camera.Parent = SurfaceGui.ViewportFrame

        for _, descendant in pairs(Parent:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 1
            elseif descendant:IsA("ParticleEmitter") then
                descendant:Destroy()
            elseif descendant:IsA("Beam") then
                descendant:Destroy()
            elseif descendant:IsA("Trail") then
                descendant:Destroy()
            elseif descendant:IsA("Decal") then
                descendant:Destroy()
            end
        end

        if result.IsPlaying then
            result.Stopped:Wait()
        end

        clone:Destroy()
        wait(3)
    end

    connection:Disconnect()
end

function self._Init(_) -- line: 121
end

return self
end)(SCF_module("BONK!"))

SCF_Finishers["Bad Mood"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local v1 = Color3.fromRGB(221, 221, 221)
local v2 = Color3.fromRGB(27, 42, 53)
local Utility = SCF_Utility
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v5 = setmetatable(Ragdoll.new(...), self)

    v5:_Init()

    return v5
end

function self.PlayClient(p1, ...) -- line: 27
    -- upvalues: RunService (copy), v1 (copy), v2 (copy), Utility (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v6 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local connection = RunService.Heartbeat:Connect(function() -- line: 37
        -- upvalues: clone (copy), RootPart (copy), v6 (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v6)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        wait(1.375)
        clone.Cloud.vfx.water1.Enabled = true
        clone.Cloud.vfx2.water2.Enabled = true
        clone.Cloud.ground.ring1.Enabled = true
        clone.Cloud.ground.splash1.Enabled = true
        p1:_InternalThread(task.spawn, Utility.RenderstepForLoop, Utility, 0, 100, 2, function(p2) -- line: 55
            -- upvalues: clone (copy), v1 (copy), v2 (copy)
            local v7 = 1 - (1 - p2 / 100) ^ 2

            clone.Cloud.Color = v1:Lerp(v2, v7)
        end)
        p1:_InternalThread(task.defer, function() -- line: 61
            -- upvalues: p1 (copy), clone (copy), Utility (copy)
            wait(0.5)
            Utility:PlayParticles(clone.Cloud.Thunder)
            p1:CreateSound("rbxassetid://79197041664081", 1.5, 0.75 + 0.25 * math.random(), nil, true, 5)
            wait(1)
            Utility:PlayParticles(clone.Cloud.Thunder)
            p1:CreateSound("rbxassetid://79197041664081", 1.5, 0.75 + 0.25 * math.random(), nil, true, 5)
            wait(0.3)
            Utility:PlayParticles(clone.Cloud.Thunder)
            p1:CreateSound("rbxassetid://79197041664081", 1.5, 0.75 + 0.25 * math.random(), nil, true, 5)
        end)
        p1:CreateSound("rbxassetid://114760171297145", 2, 1, nil, true, 5)
        wait(2.75)
        clone.Cloud.vfx.water1.Enabled = false
        clone.Cloud.vfx2.water2.Enabled = false
        clone.Cloud.ground.ring1.Enabled = false
        clone.Cloud.ground.splash1.Enabled = false
        p1:_InternalThread(task.spawn, Utility.RenderstepForLoop, Utility, 0, 100, 2, function(p3) -- line: 87
            -- upvalues: clone (copy), v1 (copy), v2 (copy)
            local v8 = (p3 / 100) ^ 2

            clone.Cloud.Color = v2:Lerp(v1, v8)
        end)
        wait(1)
    end

    clone:Destroy()
end

function self._Init(_) -- line: 103
end

return self
end)(SCF_module("Bad Mood"))

SCF_Finishers["Balloons"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CONSTANTS = SCF_CONSTANTS
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    -- upvalues: CONSTANTS (copy)
    p1:_AnchorModel(0, false)
    p1:_Ragdoll()

    local t2 = {}

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") and v4.Name ~= "Head" and v4.Name ~= "UpperTorso" then
            table.insert(t2, v4)
        end
    end

    local v5 = t2[math.random(#t2)]

    if not v5 then
        return
    end

    p1:CreateSound("rbxassetid://130365736768706", 1.25, 1, nil, true, 5)
    p1:CreateSound("rbxassetid://95957584341529", 1.25, 2 + 0.25 * math.random(), nil, true, 5)

    local Attachment = Instance.new("Attachment")

    Attachment.Parent = v5
    table.insert(p1._destroy_these, Attachment)

    for _ = 1, 3 do
        local v6 = Random.new():NextUnitVector() * Vector3.new(1, 0, 1)
        local clone = script.Balloon:Clone()

        clone.Color = Color3.fromHSV(math.random(), 1, 1)
        clone.CFrame = v5.CFrame + Vector3.new(0, 4, 0) + v6 * 2
        clone.RopeConstraint.Attachment1 = Attachment
        clone.Parent = v5
        table.insert(p1._destroy_these, clone)

        if CONSTANTS.IS_SERVER then
            SCF_setNetOwner(clone, nil)
        end

        wait(0.1)
    end
end

function self._Init(_) -- line: 71
end

return self
end)(SCF_module("Balloons"))

SCF_Finishers["Batsplosion"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://102781997362313", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Batsplosion"))

SCF_Finishers["Beach Day"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 22
    if p1._is_humanoid then
        p1:_AnchorModel(false, 0)

        local clone = script.Model:Clone()

        clone:SetPrimaryPartCFrame(p1._subject.RootPart.CFrame)
        clone.PrimaryPart.Anchored = true
        clone.Parent = p1._subject
        table.insert(p1._destroy_these, clone)

        local WeldConstraint = Instance.new("WeldConstraint")

        WeldConstraint.Part0 = clone.PrimaryPart
        WeldConstraint.Part1 = p1._subject.RootPart
        WeldConstraint.Parent = clone
        clone.PrimaryPart.Anchored = false

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://72904319869602"
        table.insert(p1._destroy_these, Animation)

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            table.insert(p1._destroy_these, result)
            result:Play(0)
        end

        p1._subject.RootPart.Velocity = Random.new():NextUnitVector() * (24 + 8 * math.random())
        p1._subject.RootPart.RotVelocity = Vector3.new(0, 1, 0) * (0 + 36 * math.random())
    end
end

function self.PlayClient(p2) -- line: 57
    if p2._is_humanoid then
        p2:CreateSound("rbxassetid://88366458741976", 1, 1 + 0.25 * math.random(), p2._subject.RootPart, true, 10)
    end
end

function self._Init(_) -- line: 69
end

return self
end)(SCF_module("Beach Day"))

SCF_Finishers["Beacon"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

game:GetService("RunService")

local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local BodyAngularVelocity = Instance.new("BodyAngularVelocity")

    BodyAngularVelocity.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
    BodyAngularVelocity.AngularVelocity = Random.new():NextUnitVector() * 10
    BodyAngularVelocity.Parent = RootPart
    BetterDebris:AddItem(BodyAngularVelocity, 3)

    local BodyVelocity

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") then
            local BodyVelocity2 = Instance.new("BodyVelocity")

            BodyVelocity2.MaxForce = Vector3.new(1, 1, 1) * (v4 == RootPart and 10000 or 500)
            BodyVelocity2.Velocity = Vector3.new(0, 2, 0)
            BodyVelocity2.Parent = v4
            BetterDebris:AddItem(BodyVelocity2, 3)

            if v4 == RootPart then
                BodyVelocity = BodyVelocity2
            end
        end
    end

    wait(0.25)

    if BodyVelocity then
        BodyVelocity.Velocity *= 150
    end
end

function self.PlayClient(p2, ...) -- line: 57
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Particles:Clone()

    clone.CFrame = CFrame.new(RootPart.Position) * CFrame.Angles(0, 0, 1.5707963267948966) - Vector3.new(0, 2, 0)
    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    p2:CreateSound("rbxassetid://116502031018076", 1.5, 0.95 + 0.1 * math.random(), clone, true, 10)
    p2:_InternalThread(task.delay, 0.1, p2.CreateSound, p2, "rbxassetid://76502718325596", 1.5, 0.95 + 0.1 * math.random(), clone, true, 10)

    local t2 = {}

    Utility:RenderstepForLoop(0, 100, 4, function(p3) -- line: 72
        -- upvalues: clone (copy), t2 (copy)
        local v5 = 1 - (p3 / 100) ^ 3

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
                local v6 = t2[descendant]

                v6 = v6 or descendant.Width1
                t2[descendant] = v6
                descendant.Width1 = t2[descendant] * v5
            elseif descendant:IsA("Light") then
                t2[descendant] = t2[descendant] or descendant.Brightness
                descendant.Brightness = t2[descendant] * v5
            end
        end
    end)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            descendant.Enabled = false
        end
    end

    Utility:RenderstepForLoop(0, 100, 4, function(p4) -- line: 92
        -- upvalues: p2 (copy)
        local v7 = 1 - (1 - p4 / 100) ^ 3

        for _, v8 in pairs(p2:_GetObjects(true)) do
            if v8:IsA("BasePart") then
                v8.LocalTransparencyModifier = v7
            end
        end
    end)

    for _, v9 in pairs(p2:_GetObjects(true)) do
        if v9:IsA("BasePart") and v9 ~= RootPart then
            v9:Destroy()
        end
    end

    clone:Destroy()
end

function self._Init(_) -- line: 115
end

return self
end)(SCF_module("Beacon"))

SCF_Finishers["Become Bat"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local t1 = {
    0.542, 0.867, 1.117, 1.383, 1.691, 2, 2.275, 2.575,
    2.891
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 22
    -- upvalues: t1 (copy)
    p1:_SetupProp(script.WingsProp)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = p1._subject.Parent and p1._subject.Parent:FindFirstChild("UpperTorso")

    RootPart.Anchored = true

    local result

    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://126992668612776"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result2 = pcall(LoadAnimation, _subject, Animation)

        result = result2

        if ok then
            result2:Play(0)
        end
    end

    p1:CreateSound("rbxassetid://113079133719959", 1 + 0.25 * math.random(), 1.5 + 0.25 * math.random(), nil, true, 5)
    p1:_InternalThread(task.spawn, function() -- line: 47
        -- upvalues: p1 (copy), t1 (copy)
        for v5, v6 in pairs(t1) do
            wait(v6 - (t1[v5 - 1] or 0))
            p1:CreateSound("rbxassetid://103418064116555", 0.75 + 0.25 * math.random(), 1 + 0.25 * math.random(), nil, true, 5)
        end
    end)
    wait(3)

    local _ = v4.Position

    if result then
        result:Stop(0)
    end

    RootPart.Anchored = false
    p1:_Ragdoll()
end

function self._Init(_) -- line: 71
end

return self
end)(SCF_module("Become Bat"))

SCF_Finishers["Bite"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Particles:Clone()

    clone.CFrame = RootPart.CFrame
    clone.Parent = p1._subject
    table.insert(p1._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = RootPart
    WeldConstraint.Part1 = clone
    WeldConstraint.Parent = clone
    Utility:PlayParticles(clone)
    p1:CreateSound("rbxassetid://119051363107007", 1.25, 1 + 0.2 * math.random(), nil, true, 5)
    p1:CreateSound("rbxassetid://70929054322985", 1.25, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 46
end

return self
end)(SCF_module("Bite"))

SCF_Finishers["Blip"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 25
    -- upvalues: BetterDebris (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayServer(p1, ...)

    if p1._is_humanoid then
        local clone = script.Part:Clone()

        clone.CFrame = p1._subject.RootPart.CFrame
        clone.Parent = workspace
        Utility:PlayParticles(clone)
        BetterDebris:AddItem(clone, 10)
        table.insert(p1._destroy_these, clone)

        local v4 = Random.new():NextUnitVector()
        local v6 = (v4 * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0) * math.abs(v4.Y)) * (16 + 16 * math.random())
        local Position = p1._subject.Parent:GetPivot().Position
        local v7 = Utility:Raycast(Position, Position + v6, v6.Magnitude, { p1._subject.Parent }, Enum.RaycastFilterType.Exclude)

        p1._subject.Parent:PivotTo(CFrame.new(v7.Position) * CFrame.Angles(math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2))
    end
end

function self.PlayClient(p2, ...) -- line: 47
    -- upvalues: Ragdoll (copy)
    p2:CreateSound("rbxassetid://77408061407414", 1, 1 + 0.1 * math.random(), nil, true, 5)
    Ragdoll.PlayClient(p2, ...)
end

function self._Init(_) -- line: 56
end

return self
end)(SCF_module("Blip"))

SCF_Finishers["Bogey"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 1.25)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://134297251758422"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.25)
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 57
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://134297251758422"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 71
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        wait(0.45)
        p2:CreateSound("rbxassetid://7127702569", 1, 1.2, nil, true, 5)
        wait(0.35)
        p2:CreateSound("rbxassetid://5269180135", 1.25, 1 + 0.2 * math.random(), nil, true, 5)
        wait(0.4)
        p2:CreateSound("rbxassetid://138311549816447", 1.25, 1 + 0.2 * math.random(), nil, true, 5)
        wait(0.8)
        p2:CreateSound("rbxassetid://7127702569", 1, 0.8, nil, true, 5)
    end
end

function self._Init(_) -- line: 108
end

return self
end)(SCF_module("Bogey"))

SCF_Finishers["Bonesplosion"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Finisher = SCF_Finisher
local v1 = TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local v2 = TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v5 = setmetatable(Finisher.new(...), self)

    v5:_Init()

    return v5
end

function self.PlayClient(p1) -- line: 24
    -- upvalues: TweenService (copy), v1 (copy), v2 (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    for _, v6 in pairs(p1:_GetObjects(true)) do
        if v6:IsA("BasePart") and v6 ~= RootPart then
            v6:Destroy()
        end
    end

    RootPart.Size = Vector3.new(0, 0, 0)

    for _ = 1, math.random(5, 10) do
        local v9 = Random.new():NextUnitVector() * Vector3.new(1, 0, 1) + Vector3.new(0, 0.5 + 0.5 * math.random(), 0)
        local clone = script.Bone:Clone()

        clone.CFrame = RootPart.CFrame
        clone.Size *= 0.875 + 0.25 * math.random()
        clone.Velocity = v9 * (15 + 15 * math.random())
        clone.RotVelocity = Random.new():NextUnitVector() * (5 + 10 * math.random())
        clone.Parent = RootPart
        table.insert(p1._destroy_these, clone)
    end

    local clone = script.BonePile:Clone()

    clone.Size = Vector3.new(0, 0, 0)
    clone.CFrame = RootPart.CFrame
    clone.Velocity = Random.new():NextUnitVector() * (5 + 10 * math.random())
    clone.CollisionGroup = "IgnorePlayers"
    clone.Parent = RootPart
    table.insert(p1._destroy_these, clone)
    TweenService:Create(clone, v1, {
        Size = script.BonePile.Size
    }):Play()
    p1:CreateSound("rbxassetid://71015990947254", 1.25, 0.95 + 0.1 * math.random(), clone, true, 10)
    wait(3)
    TweenService:Create(clone, v2, {
        Size = Vector3.new(0, 0, 0)
    }):Play()
    wait(1)
end

function self._Init(_) -- line: 70
end

return self
end)(SCF_module("Bonesplosion"))

SCF_Finishers["Boogie"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local t1 = {
    "rbxassetid://1848267914",
    "rbxassetid://1848267930",
    "rbxassetid://9038367984",
    "rbxassetid://9042144091",
    "rbxassetid://9038367978"
}
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 23
    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(10000, 10000, 10000)
    BodyVelocity.Velocity = Vector3.new(0, 4, 0)
    BodyVelocity.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
    table.insert(p1._destroy_these, BodyVelocity)

    local BodyAngularVelocity = Instance.new("BodyAngularVelocity")

    BodyAngularVelocity.MaxTorque = Vector3.new(10000, 10000, 10000)
    BodyAngularVelocity.AngularVelocity = Vector3.new(0, 2, 0) * math.sign(math.random() - 0.5)
    BodyAngularVelocity.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
    table.insert(p1._destroy_these, BodyAngularVelocity)
    p1:_InternalThread(task.delay, 3, function() -- line: 36
        -- upvalues: p1 (copy), BodyVelocity (copy), BodyAngularVelocity (copy)
        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        wait(3)
        BodyVelocity:Destroy()
        BodyAngularVelocity:Destroy()
        p1:_AnchorModel()
        p1:_Ragdoll()
    end)
end

function self.PlayClient(p2) -- line: 49
    -- upvalues: Utility (copy)
    for _, v5 in pairs(p2:_GetObjects(true)) do
        if v5:IsA("BasePart") and v5.Transparency < 0.99 then
            v5.Color = Color3.fromRGB(255, 255, 255)
            v5.Material = Enum.Material.SmoothPlastic
            v5.MaterialVariant = ""
            v5.Reflectance = 0.5

            for _, child in pairs(script.Texture:GetChildren()) do
                child:Clone().Parent = v5
            end

            if v5:IsA("MeshPart") then
                v5.TextureID = ""
            end
        elseif v5:IsA("ParticleEmitter")
            or v5:IsA("Beam")
            or v5:IsA("Trail")
            or v5:IsA("Texture")
            or v5:IsA("Decal")
            or v5:IsA("Clothing")
            or v5:IsA("ShirtGraphic") then
            v5:Destroy()
        end
    end

    local clone = script.Particles.Enabled:Clone()

    clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject

    local clone2 = script.Particles.Emit:Clone()

    clone2.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
    Utility:PlayParticles(clone2)

    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://109647828518093"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
            result:AdjustSpeed(0.75)
        end
    end

    p2:_InternalThread(task.delay, 6, function() -- line: 88
        -- upvalues: clone (copy)
        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") or descendant:IsA("Light") then
                descendant.Enabled = false
            end
        end
    end)
    p2:CreateSound(p2:_GetMusicID(), 1, 1, nil, true, 5)
end

function self._GetMusicID(p3) -- line: 103
    -- upvalues: t1 (copy)
    return t1[Random.new(p3._serial and p3._serial.Seed or p3._seed):NextInteger(1, #t1)]
end

function self._Init(_) -- line: 107
end

return self
end)(SCF_module("Boogie"))

SCF_Finishers["Broom Ride"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true

    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://4769412289"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
            result:AdjustSpeed(0.16666666666666666)
        end
    end

    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart
    table.insert(p1._destroy_these, Attachment)

    local clone = script.Model:Clone()

    clone:PivotTo(CFrame.new(RootPart.Position) * CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0))
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if not ok then
        return
    end

    result:Play(0)
    p1:CreateSound("rbxassetid://11169683785", 0.5, 1.25 + 0.25 * math.random(), RootPart, true, 10)
    wait(0.3)

    local t2 = {}

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            t2[v4] = v4.CollisionGroup
            v4.CollisionGroup = "Noclip"
        end
    end

    RootPart.Anchored = false
    p1:_Ragdoll()

    local AlignPosition = Instance.new("AlignPosition")

    AlignPosition.RigidityEnabled = true
    AlignPosition.ApplyAtCenterOfMass = true
    AlignPosition.Attachment1 = clone.Broomm.Attachment
    AlignPosition.Attachment0 = Attachment
    AlignPosition.Parent = clone
    table.insert(p1._destroy_these, AlignPosition)
    wait(1.9)
    p1:CreateSound("rbxassetid://11169686206", 1, 1.5, RootPart, true, 10)
    wait(0.75)
    AlignPosition:Destroy()
    p1:_AnchorModel()

    for v5, v6 in pairs(t2) do
        v5.CollisionGroup = v6
    end

    if result.IsPlaying then
        result.Stopped:Wait()
    end

    clone:Destroy()
    wait(3)
end

function self._Init(_) -- line: 102
end

return self
end)(SCF_module("Broom Ride"))

SCF_Finishers["Bubble Ball"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CONSTANTS = SCF_CONSTANTS
local Ragdoll = SCF_Ragdoll
local v1 = SCF_Collisions
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v4 = setmetatable(Ragdoll.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: Ragdoll (copy), v1 (copy)
    Ragdoll.PlayServer(p1, ...)
    p1:_AnchorModel(0, false)

    if p1._is_humanoid then
        local clone = script.Model:Clone()

        clone.Hitbox.CanCollide = false
        clone.Hitbox.Anchored = true
        clone:PivotTo(p1._subject.RootPart.CFrame * CFrame.Angles(math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2))
        clone.Parent = p1._subject
        table.insert(p1._destroy_these, clone)

        for _, v5 in pairs({ "RightHand", "RightFoot", "LeftHand", "LeftFoot" }) do
            local v6 = p1._subject.Parent and p1._subject.Parent:FindFirstChild(v5)

            if v6 then
                local Attachment = Instance.new("Attachment")

                Attachment.Parent = v6

                local AlignPosition = Instance.new("AlignPosition")

                AlignPosition.MaxForce = 1E+05
                AlignPosition.Responsiveness = 25
                AlignPosition.Attachment0 = Attachment
                AlignPosition.Attachment1 = clone.Hitbox[v5]
                AlignPosition.Parent = Attachment

                local AlignOrientation = Instance.new("AlignOrientation")

                AlignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
                AlignOrientation.Attachment0 = Attachment
                AlignOrientation.CFrame = v6.CFrame
                AlignOrientation.Parent = Attachment
            end
        end

        v1:SetDescendants(p1._subject.Parent, "OnlyMap")
        clone.Hitbox.CanCollide = true
        clone.Hitbox.Anchored = false
        SCF_setNetOwner(clone.Hitbox, nil)
        clone.Hitbox.AssemblyLinearVelocity = Random.new():NextUnitVector() * (24 + 8 * math.random())
    end
end

function self.PlayClient(p2, ...) -- line: 69
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)
    p2:CreateSound("rbxassetid://70645035845566", 1, 1 + 0.1 * math.random(), p2._is_humanoid and p2._subject.RootPart or p2._subject, true, 10)
end

function self._Init(_) -- line: 78
end

return self
end)(SCF_module("Bubble Ball"))

SCF_Finishers["Bubblegum"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 27
    p1:_AnchorModel(0)
    wait(2)
    p1:_HideBody()
end

function self.PlayClient(p2) -- line: 35
    -- upvalues: RunService (copy), Utility (copy)
    local t2 = {}

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(248, 151, 255)
            v4.Material = Enum.Material.Glass

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end

            table.insert(t2, v4)
        end
    end

    local Parent = p2._is_humanoid and p2._subject.Parent or nil
    local v5 = Parent and Parent:GetScale()
    local v6 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 55
        -- upvalues: t2 (copy), Parent (copy), v6 (copy), v5 (copy)
        local v7 = ((tick() - v6) / 2) ^ 1.5
        local v9 = ((1 - math.cos(15.707963267948966 * v7)) / 4 + 4 * v7) / 4.5
        local v10 = 0.5 + 2.5 * v9

        if Parent then
            Parent:ScaleTo(v5 * v10)
        end

        local v11 = if v9 < 0.15 then 0 else (v9 ^ 4 - 0.15) / 0.75 * 0.5

        for _, v12 in pairs(t2) do
            v12.LocalTransparencyModifier = v11
        end
    end)

    table.insert(p2._connections, connection)
    p2:_InternalThread(task.defer, function() -- line: 73
        -- upvalues: p2 (copy)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
        wait(0.78)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
        wait(0.8)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
    end)
    wait(2)
    connection:Disconnect()

    local clone = script.Particles:Clone()

    clone.Parent = workspace
    clone.CFrame = (p2._is_humanoid and p2._subject.RootPart or p2._subject).CFrame
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)
    p2:CreateSound("rbxassetid://94915446476512", 1, 1, clone, true, 5)
end

function self._Init(_) -- line: 102
end

return self
end)(SCF_module("Bubblegum"))

SCF_Finishers["Caked"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 22
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(1E+05, 1E+05, 1E+05)
    BodyVelocity.Velocity = Random.new():NextUnitVector() * Vector3.new(1, 0, 1) * 24
    BodyVelocity.Parent = RootPart
    table.insert(p1._destroy_these, BodyVelocity)
    BetterDebris:AddItem(BodyVelocity, 0.2)
end

function self.PlayClient(p2, ...) -- line: 35
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local v4 = p2._is_humanoid and p2._subject.Parent:FindFirstChild("Head")

    if not v4 then
        return
    end

    local clone = script.Model:Clone()

    clone.PrimaryPart = clone.Primary
    clone:PivotTo(v4.CFrame)
    clone.Parent = v4
    table.insert(p2._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = v4
    WeldConstraint.Part1 = clone.Primary
    WeldConstraint.Parent = clone

    local clone2 = script.Particles.Attachment:Clone()

    clone2.Parent = v4
    table.insert(p2._destroy_these, clone2)
    Utility:PlayParticles(clone2)
    p2:CreateSound("rbxassetid://106768039815049", 1.25, 1 + 0.1 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://113457984699397", 1.75, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 68
end

return self
end)(SCF_module("Caked"))

SCF_Finishers["Chalked"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 24
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)
    wait(0.25)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Chalk:Clone()

    clone.CFrame = CFrame.new(RootPart.Position) * CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0) + Vector3.new(0, 2, 0)
    clone.BodyGyro.CFrame = clone.CFrame
    clone.Top.LocalTransparencyModifier = 1
    clone.Bottom.LocalTransparencyModifier = 1
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

            NoCollisionConstraint.Part0 = clone
            NoCollisionConstraint.Part1 = v4
            NoCollisionConstraint.Parent = clone
        end
    end

    wait(0.25)

    local v5 = tick()

    while tick() < v5 + 0.5 do
        local v7 = math.clamp((tick() - v5) / 0.5, 0, 1)
        local v8 = 1 - (1 - v7) ^ 5

        for _, v9 in pairs(p1:_GetObjects(true)) do
            if v9:IsA("BasePart")
                or v9:IsA("Decal")
                or v9:IsA("Texture")
                or v9:IsA("Beam")
                or v9:IsA("ParticleEmitter")
                or v9:IsA("Trail") then
                v9.LocalTransparencyModifier = v8
            end
        end

        clone.Top.LocalTransparencyModifier = 1 - v7 ^ 5
        clone.Bottom.LocalTransparencyModifier = 1 - v7 ^ 5
        RunService.RenderStepped:Wait()
    end

    wait(15)
end

function self._Init(_) -- line: 74
end

return self
end)(SCF_module("Chalked"))

SCF_Finishers["Chark Attack"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2, ...) -- line: 25
    -- upvalues: Utility (copy)
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)
    p2:CreateSound("rbxassetid://91581971640099", 1.5, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://17812496122", 0.5, 1.25 + 0.25 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://17812566721", 2, 1 + 0.2 * math.random(), nil, true, 5)
    p2:_InternalThread(task.spawn, function() -- line: 36
        -- upvalues: p2 (copy)
        wait(0.25)
        p2:CreateSound("rbxassetid://18128895977", 2, 1, nil, true, 5)
        wait(0.25)

        local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

        for _, descendant in pairs(Parent:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 1
            elseif descendant:IsA("ParticleEmitter") then
                descendant:Destroy()
            elseif descendant:IsA("Beam") then
                descendant:Destroy()
            elseif descendant:IsA("Trail") then
                descendant:Destroy()
            elseif descendant:IsA("Decal") then
                descendant:Destroy()
            end
        end
    end)

    local v4 = (Random.new():NextUnitVector() * Vector3.new(1, 0, 1)).Unit * 30
    local t2 = {}

    t2[1] = nil
    Utility:RenderstepForLoop(0, 100, 2, function(p3) -- line: 59
        -- upvalues: RootPart (copy), clone (copy), v4 (copy), t2 (copy)
        local v5 = p3 / 100
        local v7 = math.sin(3.141592653589793 * v5)
        local v8 = if v5 < 0.5 then v4:Lerp(Vector3.new(0, 0, 0), v5 * 2) else (Vector3.new(0, 0, 0)):Lerp(-v4, v5 * 2 - 1)
        local v9 = CFrame.new(RootPart.Position) + (Vector3.new(0, -30, 0)):Lerp(Vector3.new(0, 0, 0), v7) + v8

        if t2[1] and not t2[1]:FuzzyEq(v9.Position) then
            v9 = CFrame.new(v9.Position, t2[1]) * CFrame.Angles(1.5707963267948966, 0, 0)
        end

        clone:PivotTo(v9)
        t2[1] = v9.Position
    end)
    clone:Destroy()
end

function self._Init(_) -- line: 81
end

return self
end)(SCF_module("Chark Attack"))

SCF_Finishers["Chill Out"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://123015928077499", 1.25, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Chill Out"))

SCF_Finishers["Clammed"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

game:GetService("TweenService")

local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    if p1._is_humanoid then
        p1._subject.RootPart.Anchored = true

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://106864398124698"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(2.15)
        p1:_HideBody()
    end
end

function self.PlayClient(p2) -- line: 47
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://106864398124698"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2.15)

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:_InternalThread(task.spawn, function() -- line: 74
            -- upvalues: p2 (copy)
            wait(1.3)
            p2:CreateSound("rbxassetid://113843062064513", 0.75, 1 + 0.1 * math.random(), nil, true, 5)
            p2:CreateSound("rbxassetid://95086117365305", 0.75, 1 + 0.1 * math.random(), nil, true, 5)
        end)

        local connection = RunService.RenderStepped:Connect(function() -- line: 80
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end)

        table.insert(p2._connections, connection)
        wait(2.15)
        connection:Disconnect()
    end
end

function self._Init(_) -- line: 95
end

return self
end)(SCF_module("Clammed"))

SCF_Finishers["Clapped"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local Spring = SCF_Spring
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    p1:_AnchorModel(0)
    wait(0.3)
    p1:_HideBody()
end

function self.PlayClient(p2) -- line: 34
    -- upvalues: RunService (copy), Players (copy), Utility (copy), Spring (copy)
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

    Parent.Archivable = true

    local clone = Parent:Clone()

    table.insert(p2._destroy_these, clone)

    local clone2 = script.Model:Clone()

    clone2.Parent = workspace
    table.insert(p2._destroy_these, clone2)

    local v5 = clone2.Left:GetPivot():ToObjectSpace(clone2.PrimaryPart.CFrame):Inverse()
    local v6 = clone2.Right:GetPivot():ToObjectSpace(clone2.PrimaryPart.CFrame):Inverse()
    local v7 = Spring.new(RootPart.Position, 1, 10)
    local Size = clone2.Right.Size
    local Size2 = clone2.Left.Size
    local v8 = tick()

    while tick() < v8 + 0.3 do
        local v10 = math.clamp((tick() - v8) / 0.3, 0, 1) ^ 2

        v7.Target = RootPart.Position
        clone2.PrimaryPart.CFrame = CFrame.new(v7.Value) * v4
        clone2.Right.Size = Size * (v10 * 1 + 1)
        clone2.Left.Size = Size2 * (v10 * 1 + 1)
        clone2.Right:PivotTo(clone2.PrimaryPart.CFrame * v6 * CFrame.Angles(0, 0, v10 * -2.356194490192345))
        clone2.Left:PivotTo(clone2.PrimaryPart.CFrame * v5 * CFrame.Angles(0, 0, v10 * 2.356194490192345))
        RunService.RenderStepped:Wait()
    end

    p2:CreateSound("rbxassetid://100411689677104", 1.5, 1, clone2.Primary, true, 5)
    p2:CreateSound("rbxassetid://92760487729234", 2.5, 1, clone2.Primary, true, 5)
    Utility:PlayParticles(clone2)

    local clone3 = script.Flattened:Clone()

    clone3.CFrame = CFrame.new(RootPart.Position) * v4
    clone3.RotVelocity = Vector3.new(0, 20, 0) + Random.new():NextUnitVector() * 5
    clone3.Parent = workspace
    table.insert(p2._destroy_these, clone3)

    for _, v11 in pairs(p2:_GetObjects(true)) do
        if v11:IsA("BasePart") then
            local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

            NoCollisionConstraint.Part0 = v11
            NoCollisionConstraint.Part1 = clone3
            NoCollisionConstraint.Parent = clone3
        end
    end

    local t2 = {
        v4 * CFrame.new(0, 0, 15),
        v4 * CFrame.Angles(0, 3.141592653589793, 0) * CFrame.new(0, 0, 15)
    }

    for v12, v13 in pairs(t2) do
        local Camera = Instance.new("Camera")
        local v14 = clone3[v12]

        v14.ViewportFrame.CurrentCamera = Camera
        v14.Adornee = clone3
        v14.Parent = Players.LocalPlayer.PlayerGui

        local clone2 = clone:Clone()

        clone2:PivotTo(clone2:GetPivot().Rotation)
        clone2.Parent = v14.ViewportFrame
        Camera.CFrame = CFrame.new(v13.Position, (Vector3.new(0, 0, 0)))
        Camera.FieldOfView = 30
        Camera.Parent = v14.ViewportFrame
    end

    local Pivot = clone2:GetPivot()
    local v15 = tick()

    while tick() < v15 + 0.1 do
        clone2:PivotTo(Pivot + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * math.random() * 1)
        RunService.RenderStepped:Wait()
    end

    for _, descendant in pairs(clone2:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = false
        end
    end
end

function self._Init(_) -- line: 131
end

return self
end)(SCF_module("Clapped"))

SCF_Finishers["Coalify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(0, 0, 0)
            v4.Material = Enum.Material.Slate
            v4.MaterialVariant = "Slate02gun"

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    for _, v5 in pairs(p1:_GetObjects()) do
        if v5:IsA("BasePart") then
            for _, child in pairs(script.Particles:GetChildren()) do
                local clone = child:Clone()

                clone.Parent = v5
                table.insert(p1._destroy_these, clone)
                task.delay(0.25 * math.random(), Utility.PlayParticles, Utility, clone)
            end
        end
    end

    p1:CreateSound("rbxassetid://128688584579956", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 60
end

return self
end)(SCF_module("Coalify"))

SCF_Finishers["Collapse"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    p1:_AnchorModel(0)
end

function self.PlayClient(p2, ...) -- line: 28
    -- upvalues: RunService (copy), Utility (copy)
    if p2._is_humanoid then
        p2:CreateSound("rbxassetid://140285154660882", 1.25, 1, p2._subject.RootPart.Position, true, 5)

        local _subjectParent = p2._subject.Parent
        local v4 = Random.new():NextUnitVector()
        local Pivot = _subjectParent:GetPivot()
        local Scale = _subjectParent:GetScale()
        local v5 = tick()

        while tick() < v5 + 0.5 do
            local v6 = 1 - (1 - (1 - (v5 + 0.5 - tick()) / 0.5)) ^ 2
            local v7 = v4 * -v6 * 3.141592653589793 * 2 * 3

            _subjectParent:ScaleTo(Scale * (1 - v6))
            _subjectParent:PivotTo(Pivot * CFrame.Angles(v7.X, v7.Y, v7.Z))
            RunService.RenderStepped:Wait()
        end

        local clone = script.Particles.Attachment:Clone()

        clone.Parent = p2._subject.RootPart
        table.insert(p2._destroy_these, clone)
        Utility:PlayParticles(clone)
        wait(0.25)
        p2:CreateSound("rbxassetid://73926817558125", 1, 1, p2._subject.RootPart.Position, true, 5)
        wait(1)
    end
end

function self._Init(_) -- line: 68
end

return self
end)(SCF_module("Collapse"))

SCF_Finishers["Confetti"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://97884024654711", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Confetti"))

SCF_Finishers["Crushed"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 16
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 28
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    wait(0.5)
    p1:_HideBody({
        RootPart
    })
end

function self.PlayClient(p2, ...) -- line: 38
    -- upvalues: RunService (copy), Players (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

    Parent.Archivable = true

    local clone = Parent:Clone()

    table.insert(p2._destroy_these, clone)

    local clone2 = p2:_GetTemplate():Clone()

    clone2.Parent = workspace
    table.insert(p2._destroy_these, clone2)

    local Broken = clone2:FindFirstChild("Broken")

    if Broken then
        for _, descendant in pairs(Broken:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.LocalTransparencyModifier = 1
            end
        end
    end

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local v5 = tick()
    local connection = RunService.Heartbeat:Connect(function() -- line: 64
        -- upvalues: clone2 (copy), RootPart (copy), v4 (copy), v5 (copy)
        local v6 = CFrame.new(RootPart.Position)
        local v7, v8, v9

        if tick() < v5 + 0.5 then
            v7 = math.clamp((tick() - v5) / 0.5, 0, 1)
            v8 = Vector3.new(0, 128, 0)
            v9 = v6 * (v4 * CFrame.Angles(0, 3.141592653589793, 0):Lerp(CFrame.identity, v7 ^ 6))
        else
            local v12 = math.clamp((tick() - v5 - 0.5) / 0.5, 0, 1)

            v7 = 1 - math.abs(math.sin(4.71238898038469 * v12) * (1 - v12))
            v8 = Vector3.new(0, 12, 0)
            v9 = v6 * (v4 * CFrame.identity:Lerp(CFrame.Angles(0, 2.827433388230814, 0), 1 - (1 - v12) ^ 6))
        end

        clone2:PivotTo(v9 + v8:Lerp(Vector3.new(0, 0, 0), v7))
    end)

    table.insert(p2._connections, connection)
    wait(0.5)

    if Broken then
        clone2.Normal:Destroy()

        for _, descendant in pairs(Broken:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.LocalTransparencyModifier = 0
            end
        end
    end

    local Camera = Instance.new("Camera")
    local clone3 = script.Flattened:Clone()

    clone3.CFrame = CFrame.new(RootPart.Position)
    clone3.Parent = workspace
    table.insert(p2._destroy_these, clone3)

    for _, v15 in pairs({
            clone2:GetDescendants(),
            p2:_GetObjects(true)
        }) do
        for _, v16 in pairs(v15) do
            if v16:IsA("BasePart") then
                local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

                NoCollisionConstraint.Part0 = v16
                NoCollisionConstraint.Part1 = clone3
                NoCollisionConstraint.Parent = clone3
            end
        end
    end

    for _, descendant in pairs(clone3:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(descendant, 2)
        end
    end

    Utility:PlayParticles(clone3)

    local SurfaceGui = clone3.SurfaceGui

    SurfaceGui.ViewportFrame.CurrentCamera = Camera
    SurfaceGui.Adornee = clone3
    SurfaceGui.Parent = Players.LocalPlayer.PlayerGui
    table.insert(p2._destroy_these, SurfaceGui)

    local clone4 = clone:Clone()

    clone4:PivotTo(clone4:GetPivot().Rotation)
    clone4.Parent = SurfaceGui.ViewportFrame
    Camera.CFrame = CFrame.new(Vector3.new(0, 15, 0), (Vector3.new(0, 0, 0))) * CFrame.Angles(0, 0, 3.141592653589793)
    Camera.FieldOfView = 30
    Camera.Parent = SurfaceGui.ViewportFrame
    p2:CreateSound("rbxassetid://122470995632560", 1, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://88491524279903", 1, 1, nil, true, 5)

    if clone2.Name == "Piano" then
        p2:CreateSound("rbxassetid://129097983310355", 1, 0.75 + 0.5 * math.random(), nil, true, 5)
    end

    wait(0.5)
    connection:Disconnect()
    wait(3)
end

function self._GetSortedChildren(_) -- line: 157
    -- upvalues: Utility (copy)
    local Children = script.Models:GetChildren()

    table.sort(Children, function(p4, p5) -- line: 160
        -- upvalues: Utility (copy)
        return Utility:StringLessThan(p4.Name, p5.Name)
    end)

    return Children
end

function self._GetTemplate(p6) -- line: 167
    local v17 = p6:_GetSortedChildren()

    return v17[Random.new(p6._serial and p6._serial.Seed or p6._seed):NextInteger(1, #v17)]
end

function self._Init(_) -- line: 172
end

return self
end)(SCF_module("Crushed"))

SCF_Finishers["Curtain Call"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 22
    -- upvalues: TweenService (copy), RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local v4 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 33
        -- upvalues: RootPart (copy), clone (copy), v4 (copy)
        local v6 = 1 - (1 - math.clamp((tick() - v4) / 1, 0, 1)) ^ 5

        clone:PivotTo(CFrame.new(RootPart.Position, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 3.141592653589793, 0) * CFrame.new(0, v6 * 8 + -8, 0))
    end)

    table.insert(p1._connections, connection)

    local function reposition() -- line: 41
        -- upvalues: clone (copy)
        clone.LeftCurtain.CFrame = clone.Main.LeftAttachment.WorldCFrame * CFrame.new(0, 0, -clone.LeftCurtain.Size.Z / 2)
        clone.RightCurtain.CFrame = clone.Main.RightAttachment.WorldCFrame * CFrame.new(0, 0, clone.RightCurtain.Size.Z / 2)
    end

    clone.LeftCurtain:GetPropertyChangedSignal("Size"):Connect(reposition)
    clone.RightCurtain:GetPropertyChangedSignal("Size"):Connect(reposition)
    TweenService:Create(clone.LeftCurtain, TweenInfo.new(1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.865, 6.719, 5.066)
    }):Play()
    TweenService:Create(clone.RightCurtain, TweenInfo.new(1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.865, 6.719, 5.066)
    }):Play()
    p1:CreateSound("rbxassetid://129997046680336", 0.75, 0.75 + 0.1 * math.random(), RootPart, true, 10)
    wait(1.5)
    p1:_HideBody()
    TweenService:Create(clone.LeftCurtain, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
        Size = Vector3.new(0.865, 6.719, 2.066)
    }):Play()
    TweenService:Create(clone.RightCurtain, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
        Size = Vector3.new(0.865, 6.719, 2.066)
    }):Play()
    p1:CreateSound("rbxassetid://129997046680336", 1, 0.9 + 0.1 * math.random(), RootPart, true, 10)
    wait(1.5)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = false
        end
    end

    connection:Disconnect()
    wait(0.5)
end

function self._Init(_) -- line: 80
end

return self
end)(SCF_module("Curtain Call"))

SCF_Finishers["DRIP"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 24
    -- upvalues: RunService (copy), Players (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local v5 = p1._is_humanoid and Players:GetPlayerFromCharacter(p1._subject.Parent)
    local DisplayName = v5 and v5.DisplayName or ""
    local clone = script.Model:Clone()

    clone.Tomb.Part.Front.Player.Text = DisplayName
    clone.Tomb.Part.Back.Player.Text = DisplayName
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 37
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4 + Vector3.new(0, 2.25, 0))
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p1:CreateSound("rbxassetid://85156927480464", 1.5, 0.75, nil, true, 5)
        wait(0.7)

        for _, descendant in pairs((p1._is_humanoid and p1._subject.Parent or p1._subject):GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 1
            elseif descendant:IsA("ParticleEmitter") then
                descendant:Destroy()
            elseif descendant:IsA("Beam") then
                descendant:Destroy()
            elseif descendant:IsA("Trail") then
                descendant:Destroy()
            elseif descendant:IsA("Decal") then
                descendant:Destroy()
            end
        end

        p1:CreateSound("rbxassetid://112796414625817", 2, 0.75, nil, true, 5)
        p1:CreateSound("rbxassetid://75913059184380", 2, 1 + 0.1 * math.random(), nil, true, 10)
        wait(9)
        p1:CreateSound("rbxassetid://125843357117650", 2, 0.75, nil, true, 5)

        if result.IsPlaying then
            result.Stopped:Wait()
        end

        clone:Destroy()
        wait(3)
    end

    connection:Disconnect()
end

function self._Init(_) -- line: 83
end

return self
end)(SCF_module("DRIP"))

SCF_Finishers["Darkheart"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
    p1:_InternalThread(task.delay, 0.25, function() -- line: 24
        -- upvalues: p1 (copy)
        p1:_AnchorModel(0, false)
        p1:_AnchorModel()
        p1:_BreakJoints()

        if p1._is_humanoid then
            p1._subject.Parent:BreakJoints()
        end

        for _, v4 in pairs(p1:_GetObjects()) do
            if v4:IsA("BasePart") then
                local BodyVelocity = Instance.new("BodyVelocity")

                BodyVelocity.Velocity = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit * 40
                BodyVelocity.MaxForce = Vector3.new(1E+05, 1E+05, 1E+05)
                BodyVelocity.Parent = v4
                table.insert(p1._destroy_these, BodyVelocity)
                v4.CFrame *= CFrame.Angles(math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2)
            end
        end
    end)
end

function self.PlayClient(p2) -- line: 49
    -- upvalues: Utility (copy)
    for _, v7 in pairs(p2:_GetObjects(true)) do
        if v7:IsA("BasePart") then
            v7.Color = Color3.fromRGB(0, 0, 0)
            v7.Material = Enum.Material.Glass
            v7.MaterialVariant = ""

            if v7:IsA("MeshPart") then
                v7.TextureID = ""
            end
        elseif v7:IsA("ParticleEmitter") or v7:IsA("Beam") or v7:IsA("Trail") then
            v7.Color = ColorSequence.new(Color3.fromRGB(0, 0, 0))
        elseif v7:IsA("Texture") or v7:IsA("Decal") then
            v7.Color3 = Color3.fromRGB(0, 0, 0)
        elseif v7:IsA("Clothing") or v7:IsA("ShirtGraphic") then
            v7:Destroy()
        end
    end

    for _, v8 in pairs(p2:_GetObjects()) do
        if v8:IsA("BasePart") and not (v8.Transparency > 0) then
            for _, child in pairs(script.Particles:GetChildren()) do
                local clone = child:Clone()

                clone.Parent = v8
                table.insert(p2._destroy_these, clone)
            end
        end
    end

    p2:CreateSound("rbxassetid://133729942047865", 1, 1 + 0.2 * math.random(), p2._is_humanoid and p2._subject.RootPart.Position or p2._subject.Position, true, 5)
    wait(0.25)

    local t2 = {}

    for _, child in pairs(script.ExplodeParticles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
        table.insert(p2._destroy_these, clone)
        table.insert(t2, clone)

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                Utility:ScaleParticleEmitter(descendant, 3)
            end
        end
    end

    Utility:PlayParticles(t2)
    p2:CreateSound("rbxassetid://90611785538933", 1, 0.8 + 0.2 * math.random(), p2._is_humanoid and p2._subject.RootPart.Position or p2._subject.Position, true, 10)
end

function self._Init(_) -- line: 110
end

return self
end)(SCF_module("Darkheart"))

SCF_Finishers["David"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 25
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 35
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        result:AdjustSpeed(0.5)
        wait(0.266)
        p1:CreateSound("rbxassetid://8970814590", 1, 1, nil, true, 5)
        wait(0.334)
        p1:CreateSound("rbxassetid://8970814590", 1, 1.25, nil, true, 5)
        wait(0.134)
        p1:CreateSound("rbxassetid://8970814590", 1, 1.5, nil, true, 5)
        wait(2)
        result:AdjustSpeed(0.25)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
    connection:Disconnect()
end

function self._Init(_) -- line: 76
end

return self
end)(SCF_module("David"))

SCF_Finishers["Decorated Player"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(124, 92, 70)
            v4.Material = Enum.Material.Wood
            v4.MaterialVariant = "Wood01a"

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    for _, v5 in pairs({ "Head", "HumanoidRootPart" }) do
        local v6 = p1._is_humanoid and p1._subject.Parent:FindFirstChild(v5)

        if v6 then
            local clone = script[v5]:Clone()

            clone.PrimaryPart = clone.Primary
            clone:PivotTo(v6.CFrame)
            clone.Parent = v6
            table.insert(p1._destroy_these, clone)

            local WeldConstraint = Instance.new("WeldConstraint")

            WeldConstraint.Part0 = v6
            WeldConstraint.Part1 = clone.Primary
            WeldConstraint.Parent = clone
        end
    end

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://96385683410648", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 76
end

return self
end)(SCF_module("Decorated Player"))

SCF_Finishers["Delete"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    p1:_HideBody()
end

function self._Init(_) -- line: 28
end

return self
end)(SCF_module("Delete"))

SCF_Finishers["Dematerialize"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 25
    p1:_AnchorModel(0)
    wait(2.8)
    p1:_HideBody()
end

function self.PlayClient(p2) -- line: 33
    -- upvalues: RunService (copy)
    local RootPart = p2._subject.RootPart
    local t2 = {}

    local function register(p3) -- line: 37
        -- upvalues: t2 (copy)
        t2[p3] = {
            Exponent = 1 + 4 * math.random(),
            OriginalTransparency = p3.Transparency
        }
    end

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") and not (v4.Transparency > 0.99) then
            t2[v4] = {
                Exponent = 1 + 4 * math.random(),
                OriginalTransparency = v4.Transparency
            }

            if v4.Parent == RootPart.Parent then
                local SelectionBox = Instance.new("SelectionBox")

                SelectionBox.Adornee = v4
                SelectionBox.Color = BrickColor.new("Toothpaste")
                SelectionBox.Parent = v4
                t2[SelectionBox] = {
                    Exponent = 1 + 4 * math.random(),
                    OriginalTransparency = SelectionBox.Transparency
                }
            end
        end
    end

    local v5 = tick()

    local function set(p4) -- line: 59
        -- upvalues: t2 (copy)
        for v6, v7 in pairs(t2) do
            v6.Transparency = v7.OriginalTransparency + (1 - v7.OriginalTransparency) * p4 ^ v7.Exponent
        end
    end

    local connection = RunService.RenderStepped:Connect(function() -- line: 65
        -- upvalues: v5 (copy), set (copy)
        set((math.clamp((tick() - (v5 + 1.8)) / 1, 0, 1)))
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://130113415", 1, 1, RootPart, true, 5)
    wait(2.8)
    connection:Disconnect()
    set(1)
    p2:_HideBody()
end

function self._Init(_) -- line: 85
end

return self
end)(SCF_module("Dematerialize"))

SCF_Finishers["Diamond Hands"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2, ...) -- line: 25
    -- upvalues: Utility (copy)
    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(205, 208, 255)
            v4.Material = Enum.Material.Glass
            v4.MaterialVariant = ""
            v4.Reflectance = 0.4

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    p2:CreateSound("rbxassetid://94496162153937", 2, 1 + 0.2 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://126265374362193", 2, 1 + 0.2 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://104909327141208", 1, 1 + 0.2 * math.random(), nil, true, 5)

    local clone = script.Particles.Enabled:Clone()

    clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
    table.insert(p2._destroy_these, clone)

    local t2 = {}

    for _, child in pairs(script.Particles.Emit:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
        table.insert(p2._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
end

function self._Init(_) -- line: 65
end

return self
end)(SCF_module("Diamond Hands"))

SCF_Finishers["Digitize"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CONSTANTS = SCF_CONSTANTS
local DuelLibrary = SCF_DuelLibrary
local Finisher = SCF_Finisher
local Spring = SCF_Spring
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 25
    -- upvalues: RunService (copy), Players (copy), CONSTANTS (copy), DuelLibrary (copy), Spring (copy)
    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.LocalTransparencyModifier = 1
        elseif v4:IsA("Decal")
            or v4:IsA("Texture")
            or v4:IsA("Beam")
            or v4:IsA("ParticleEmitter")
            or v4:IsA("Trail")
            or v4:IsA("SurfaceAppearance") then
            v4:Destroy()
        end
    end

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v5 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local v6 = p1._is_humanoid and Players:GetPlayerFromCharacter(p1._subject.Parent)
    local v7 = v6 and v6:GetAttribute("TeamID") and DuelLibrary:GetTeamColor(v6:GetAttribute("TeamID"))
    local clone = script.Model:Clone()
    local Headshot = clone.Part.BillboardGui.Headshot

    if v6 then
        Headshot.Image = string.format(CONSTANTS.HEADSHOT_IMAGE, v6.UserId)
    else
        Headshot.Image = ""
    end

    clone.Parent = p1._subject

    if v7 then
        clone.Extra.Neon.Color = v7
        clone.Extra.Ring.Color = v7
        clone.Extra.NeonCone.Color = v7
        clone.Extra.Model["Meshes/HandLamp_01c"].Beam.Color = ColorSequence.new(v7)
    end

    local v8 = p1:_GetObjects(true)
    local v9 = Spring.new(RootPart.Position, 1, 2)
    local connection = RunService.RenderStepped:Connect(function() -- line: 54
        -- upvalues: p1 (copy), RootPart (copy), v5 (copy), clone (copy), v8 (copy), v9 (copy)
        v9.Target = p1:_GetGroundPosition(RootPart.Position, v8)
        clone:PivotTo(CFrame.new(v9.Value.X, v9.Target.Y, v9.Value.Z) * v5)
    end)

    table.insert(p1._connections, connection)
    p1:CreateSound("rbxassetid://80428386536466", 1.25, 1, nil, true, 5)
    p1:CreateSound("rbxassetid://138661631832263", 1.5, 1, nil, true, 5)
    wait(3)
    connection:Disconnect()
    wait(7)
end

function self._Init(_) -- line: 75
end

return self
end)(SCF_module("Digitize"))

SCF_Finishers["Director's Cut"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 2)

        local BodyPosition = Instance.new("BodyPosition")

        BodyPosition.Position = RootPart.Position
        BodyPosition.MaxForce = Vector3.new(1E+06, 1E+06, 1E+06)
        BodyPosition.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 2)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://118451940351578"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(2)
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 64
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local RootPart = p2._subject.RootPart
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://118451940351578"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2.4)

        local connection = RunService.RenderStepped:Connect(function() -- line: 81
            -- upvalues: RootPart (copy), clone (copy)
            clone:PivotTo(RootPart.CFrame)
        end)

        table.insert(p2._connections, connection)

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:CreateSound("rbxassetid://74600054680969", 2, 1 + 0.2 * math.random(), nil, true, 5)
        wait(1.2)
        p2:CreateSound("rbxassetid://133211885821177", 1.5, 1 + 0.2 * math.random(), nil, true, 5)
    end
end

function self._Init(_) -- line: 110
end

return self
end)(SCF_module("Director's Cut"))

SCF_Finishers["Disintegrate"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local _eliminator = p1._eliminator and p1._eliminator.Character and p1._eliminator.Character:FindFirstChild("HumanoidRootPart")

    if not _eliminator then
        return
    end

    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(10000, 10000, 10000)
    BodyVelocity.Velocity = CFrame.new(_eliminator.Position, RootPart.Position).LookVector * 100
    BodyVelocity.Parent = RootPart
    BetterDebris:AddItem(BodyVelocity, 3)
end

function self.PlayClient(p2, ...) -- line: 40
    -- upvalues: RunService (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local _eliminator = p2._eliminator and p2._eliminator.Character and p2._eliminator.Character:FindFirstChild("HumanoidRootPart")

    if not _eliminator then
        return
    end

    local clone = script.Particles:Clone()

    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)
    p2:CreateSound("rbxassetid://87269038986811", 1.25, 0.95 + 0.1 * math.random(), RootPart, true, 10)

    local connection = RunService.RenderStepped:Connect(function() -- line: 56
        -- upvalues: RootPart (copy), _eliminator (copy), clone (copy)
        local v4 = CFrame.new(_eliminator.Position, RootPart.Position)

        clone.Hit.WorldCFrame = CFrame.new(RootPart.Position) * v4.Rotation
        clone.Start.WorldCFrame = v4 * CFrame.new(0, 0, -1)
    end)

    table.insert(p2._connections, connection)

    local t2 = {}

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("Beam") then
            t2[descendant] = {
                descendant.Width0,
                descendant.Width1
            }
        end
    end

    Utility:RenderstepForLoop(0, 1, 0.01, function(p3) -- line: 73
        -- upvalues: t2 (copy)
        local v5 = 1 - p3 ^ 4

        for v6, v7 in pairs(t2) do
            v6.Width0 = v7[1] * v5
            v6.Width1 = v7[2] * v5
        end
    end)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            descendant.Enabled = false
        end
    end

    wait(1)
    connection:Disconnect()
end

function self._Init(_) -- line: 97
end

return self
end)(SCF_module("Disintegrate"))

SCF_Finishers["Electrocute"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 24
    if p1._is_humanoid then
        p1._subject.RootPart.Anchored = true
    end

    wait(1.7999999999999998)

    if p1._is_humanoid then
        p1._subject.RootPart.Anchored = false
    end

    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(p2, ...) -- line: 39
    -- upvalues: Utility (copy)
    local t2 = {}

    for _, v4 in pairs(p2:_GetObjects()) do
        if v4:IsA("BasePart") and not (v4.Transparency > 0) then
            local clone = script[if v4.Name == "Head" then "Head" else "Limb"]:Clone()

            clone.Size = v4.Size
            clone.CFrame = v4.CFrame
            clone.Parent = v4
            table.insert(t2, clone)
            table.insert(p2._destroy_these, clone)

            local WeldConstraint = Instance.new("WeldConstraint")

            WeldConstraint.Part0 = v4
            WeldConstraint.Part1 = clone
            WeldConstraint.Parent = clone

            if v4.Name == "Head" then
                local clone = script.Face:Clone()

                clone.CFrame = v4.CFrame
                clone.Parent = v4
                table.insert(t2, clone.Decal)
                table.insert(p2._destroy_these, clone)

                local WeldConstraint = Instance.new("WeldConstraint")

                WeldConstraint.Part0 = v4
                WeldConstraint.Part1 = clone
                WeldConstraint.Parent = clone
            end
        end
    end

    local v5 = p2._is_humanoid and p2._subject.Parent:FindFirstChild("face", true)

    if v5 then
        v5:Destroy()
    end

    local t3 = {}
    local t4 = {}

    for _, v6 in pairs(p2:_GetObjects(true)) do
        if v6:IsA("BasePart") or v6:IsA("Decal") then
            t4[v6] = v6.Transparency

            if v6:IsA("BasePart") then
                local clone = script.Particles.Enabled:Clone()

                clone.Parent = v6
                table.insert(p2._destroy_these, clone)
                table.insert(t3, clone)

                for _, child in pairs(clone:GetChildren()) do
                    Utility:ScaleParticleEmitter(child, 0.5)
                end

                local clone2 = script.Particles.Smoke:Clone()

                clone2.Parent = v6
                table.insert(p2._destroy_these, clone2)
            end
        end
    end

    p2:CreateSound("rbxassetid://79646963478511", 0.75, 1, nil, true, 5)

    local function show_shock(p3) -- line: 105
        -- upvalues: t2 (copy), t4 (copy)
        for v7, v8 in pairs(t4) do
            if p3 then
                v7.Transparency = 1
            else
                v7.Transparency = v8
            end
        end

        for _, v9 in pairs(t2) do
            v9.Transparency = p3 and 0 or 1
        end
    end

    for _ = 1, 15 do
        for v10, _ in pairs(t4) do
            v10.Transparency = 1
        end

        for _, v11 in pairs(t2) do
            v11.Transparency = 0
        end

        wait(0.08)

        for v12, v13 in pairs(t4) do
            v12.Transparency = v13
        end

        for _, v14 in pairs(t2) do
            v14.Transparency = 1
        end

        wait(0.04)
    end

    for _, v15 in pairs(t3) do
        v15:Destroy()
    end

    for _, v16 in pairs(t2) do
        v16:Destroy()
    end

    for _, v17 in pairs(p2:_GetObjects(true)) do
        if v17:IsA("BasePart") then
            v17.Color = Color3.fromRGB(30, 30, 30)
            v17.Material = Enum.Material.Grass
            v17.Reflectance = 0
            v17.MaterialVariant = ""

            if v17:IsA("MeshPart") then
                v17.TextureID = ""
            end
        elseif v17:IsA("Beam")
            or v17:IsA("Trail")
            or v17:IsA("Texture")
            or v17:IsA("Decal")
            or v17:IsA("Clothing")
            or v17:IsA("ShirtGraphic") then
            v17:Destroy()
        end
    end
end

function self._Init(_) -- line: 153
end

return self
end)(SCF_module("Electrocute"))

SCF_Finishers["Elfify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    if p1._is_humanoid then
        p1._subject.Parent:ScaleTo(p1._subject.Parent:GetScale() * 0.5)
    end
end

function self.PlayClient(p2, ...) -- line: 30
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)
    p2:CreateSound("rbxassetid://84840803158340", 1.5, 1 + 0.1 * math.random(), nil, true, 5)

    local v4 = p2._is_humanoid and p2._subject.Parent:FindFirstChild("Head")

    if not v4 then
        return
    end

    local clone = script.Model:Clone()

    clone.PrimaryPart = clone.Primary
    clone:PivotTo(v4.CFrame)
    clone:ScaleTo(clone:GetScale() * v4.Size.Y / 1)
    clone.Parent = v4
    table.insert(p2._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = v4
    WeldConstraint.Part1 = clone.Primary
    WeldConstraint.Parent = clone
end

function self._Init(_) -- line: 58
end

return self
end)(SCF_module("Elfify"))

SCF_Finishers["Enlightened"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local v1 = Color3.fromRGB(255, 255, 255)
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v4 = setmetatable(Finisher.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayServer(p1) -- line: 26
    p1:_AnchorModel(0)
    p1:_InternalThread(task.delay, 2, function() -- line: 29
        -- upvalues: p1 (copy)
        p1:_AnchorModel(0, false)
        p1:_AnchorModel()
        p1:_BreakJoints()

        for _, v5 in pairs(p1:_GetObjects()) do
            if v5:IsA("Clothing") then
                v5:Destroy()
            end

            if v5:IsA("BasePart") then
                for _, child in pairs(v5:GetChildren()) do
                    if child:IsA("Texture") or child:IsA("Decal") then
                        child:Destroy()
                    end
                end

                v5.Material = Enum.Material.Neon

                local BodyForce = Instance.new("BodyForce")

                BodyForce.Force = Vector3.new(0, 1, 0) * workspace.Gravity * v5:GetMass() * (1.25 + 0.5 * math.random())
                BodyForce.Parent = v5
                v5.Velocity = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit * 80 * math.random()
                v5.RotVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 180 * math.random()
                v5.CFrame *= CFrame.Angles(math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2)
            end
        end
    end)
end

function self.PlayClient(p2, ...) -- line: 62
    -- upvalues: RunService (copy), Utility (copy), v1 (copy)
    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject
    local Head = p2._is_humanoid and p2._subject.Parent.Head or p2._subject
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local Pivot = Parent:GetPivot()
    local v11 = tick()
    local t2 = {}
    local t3 = {}

    table.insert(p2._connections, RunService.RenderStepped:Connect(function(_) -- line: 72
        -- upvalues: p2 (copy), Parent (copy), Pivot (copy), v11 (copy), t2 (copy), t3 (copy), v1 (copy)
        if tick() >= v11 + 2 then
            return
        end

        local v14 = math.clamp((tick() - v11) / 2, 0, 1)

        Parent:PivotTo(Pivot + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3 * v14 ^ 3)

        for _, v18 in pairs(p2:_GetObjects(true)) do
            if v18:IsA("BasePart") then
                t3[v18] = t3[v18] or v18.Color
                v18.Color = t3[v18]:Lerp(v1, v14)
            end
        end

        for _, v19 in pairs(t2) do
            local v21 = math.clamp((tick() - v11 - v19.AppearDelay) / 0.5, 0, 1)

            for _, descendant in pairs(v19.Object:GetDescendants()) do
                if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
                    descendant.LocalTransparencyModifier = 1 - v21
                end
            end
        end
    end))

    local function add_effect(p4) -- line: 99
        -- upvalues: t2 (copy)
        table.insert(t2, {
            AppearDelay = 1.5 * math.random(),
            Object = p4
        })
    end

    for _, child in pairs(script.Head:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = Head
        table.insert(p2._destroy_these, clone)
        table.insert(t2, {
            AppearDelay = 1.5 * math.random(),
            Object = clone
        })
    end

    for _, v22 in pairs(p2:_GetObjects(true)) do
        if v22:IsA("BasePart") and v22.Name ~= "Head" and not (v22.Transparency > 0.5) then
            for _ = 1, math.random(2, 6) do
                local v23 = Vector3.FromNormalId(Enum.NormalId:GetEnumItems()[math.random(#Enum.NormalId:GetEnumItems())])
                local v30 = v22.Size * v23 / 2 + v22.Size * (Vector3.new(1, 1, 1) - v23 * v23) * math.sign(v23.Magnitude) * Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
                local clone = script.Beam.Finish:Clone()

                clone.Parent = v22
                table.insert(p2._destroy_these, clone)

                local clone2 = script.Beam.Start:Clone()

                clone2.Position = v30
                clone2.Beam1.Attachment1 = clone
                clone2.Beam2.Attachment1 = clone
                clone2.Beam3.Attachment1 = clone
                clone2.Parent = v22
                table.insert(p2._destroy_these, clone2)
                table.insert(t2, {
                    AppearDelay = 1.5 * math.random(),
                    Object = clone2
                })
                clone.Position = clone2.Position + v23 * (0.5 + 1.5 * math.random())
            end
        end
    end

    p2:CreateSound("rbxassetid://104941307595770", 1, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://137299793298455", 1, 1, nil, true, 5)
    wait(2)

    for _, v31 in pairs(t2) do
        v31.Object:Destroy()
    end

    local clone = script.Explosion:Clone()

    clone.CFrame = Pivot
    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)
    p2:CreateSound("rbxassetid://79678979817013", 1.5, 1, nil, true, 5)
end

function self._Init(_) -- line: 161
end

return self
end)(SCF_module("Enlightened"))

SCF_Finishers["Erased"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 24
    -- upvalues: RunService (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 32
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4 * CFrame.Angles(1.5707963267948966, 0, 0))
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        wait(0.65)
        p1:CreateSound("rbxassetid://121251326830312", 1.25, 1, nil, true, 5)
        wait(0.1)

        local t2 = {}

        for _, v5 in pairs(p1:_GetObjects(true)) do
            if v5:IsA("BasePart")
                or v5:IsA("Decal")
                or v5:IsA("Texture")
                or v5:IsA("Beam")
                or v5:IsA("ParticleEmitter")
                or v5:IsA("Trail") then
                t2[v5] = true
            end
        end

        local v6 = tick()

        while tick() < v6 + 0.75 do
            local v8 = math.clamp((tick() - v6) / 0.75, 0, 1)

            for v9 in pairs(t2) do
                v9.LocalTransparencyModifier = v8
            end

            RunService.RenderStepped:Wait()
        end

        for v10 in pairs(t2) do
            v10.LocalTransparencyModifier = 1
        end

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
    connection:Disconnect()
end

function self._Init(_) -- line: 86
end

return self
end)(SCF_module("Erased"))

SCF_Finishers["Faceplant"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 23
    -- upvalues: BetterDebris (copy)
    local RootPart = p1._subject.RootPart
    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.Velocity = Vector3.new(0, 0, 0)
    BodyVelocity.MaxForce = Vector3.new(10000, 0, 10000)
    BodyVelocity.Parent = RootPart
    table.insert(p1._destroy_these, BodyVelocity)
    BetterDebris:AddItem(BodyVelocity, 1.05)

    local BodyGyro = Instance.new("BodyGyro")

    BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
    BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
    BodyGyro.Parent = RootPart
    table.insert(p1._destroy_these, BodyGyro)
    BetterDebris:AddItem(BodyGyro, 1.05)
    wait(1.05)
    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(p2) -- line: 46
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://85156698673400"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end
end

function self._Init(_) -- line: 65
end

return self
end)(SCF_module("Faceplant"))

SCF_Finishers["Fall Apart"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    p1:_BreakJoints()
    p1:_InternalThread(task.delay, 0.25, p1._BreakJoints, p1)
    p1:_AnchorModel()

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") then
            v4.AssemblyLinearVelocity = v4.AssemblyLinearVelocity + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 10
        end
    end
end

function self.PlayClient(_) -- line: 32
end

function self._Init(_) -- line: 40
end

return self
end)(SCF_module("Fall Apart"))

SCF_Finishers["Falling Icicles"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local v1 = TweenInfo.new(0.1, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v4 = setmetatable(Ragdoll.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayClient(p1, ...) -- line: 27
    -- upvalues: TweenService (copy), RunService (copy), Ragdoll (copy), v1 (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v5 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 37
        -- upvalues: RootPart (copy), v5 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v5)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        result:AdjustSpeed(2)
        p1:_InternalThread(task.defer, function() -- line: 49
            -- upvalues: clone (copy), TweenService (copy), v1 (copy)
            local t2 = {}

            for i = 1, 16 do
                table.insert(t2, clone["Icicles" .. i])
            end

            local t3 = {}

            for _, v7 in pairs(t2) do
                t3[v7] = v7.Size
                v7.Size = Vector3.new(0, 0, 0)
            end

            for _, v8 in pairs(t2) do
                TweenService:Create(v8, v1, {
                    Size = t3[v8]
                }):Play()
                wait(0.05)
            end
        end)
        p1:CreateSound("rbxassetid://93583856628897", 1, 1.5 + 0.2 * math.random(), nil, true, 5)
        wait(0.55)

        for _ = 1, 6 do
            p1:CreateSound("rbxassetid://99261833097954", 0.8 + 0.2 * math.random(), 1 + 0.2 * math.random(), nil, true, 10)
            wait(0.05 + 0.1 * math.random())
        end

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
    connection:Disconnect()
end

function self._Init(_) -- line: 91
end

return self
end)(SCF_module("Falling Icicles"))

SCF_Finishers["Festive Confetti"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://97884024654711", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Festive Confetti"))

SCF_Finishers["Firework Show"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 27
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1)

    if p1._is_humanoid then
        p1:_AnchorModel(0, false)

        local RootPart = p1._subject.RootPart
        local BodyVelocity = Instance.new("BodyVelocity")

        BodyVelocity.MaxForce = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyVelocity.Velocity = Vector3.new(0, 64, 0)
        BodyVelocity.Parent = RootPart
        table.insert(p1._destroy_these, BodyVelocity)
        wait(0.5)

        local v4 = tick()

        while tick() < v4 + 0.75 do
            local v6 = math.clamp((tick() - v4) / 0.75, 0, 1)

            BodyVelocity.Velocity = (CFrame.new(Vector3.new(0, 0, 0), (Vector3.new(0, 1, 0))) * CFrame.Angles(6.283185307179586 * v6, 0, 0)).LookVector * 64
            RunService.Heartbeat:Wait()
        end

        BodyVelocity.Velocity = Vector3.new(0, 64, 0)
        wait(1)
        BodyVelocity:Destroy()
        RootPart.Velocity = Vector3.new(0, 64, 0) + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 64 * 0.1
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 66
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2)

    if p2._is_humanoid then
        local RootPart = p2._subject.RootPart
        local t2 = {}

        for _, child in pairs(script.Trail:GetChildren()) do
            local clone = child:Clone()

            clone.Parent = RootPart
            table.insert(p2._destroy_these, clone)
            table.insert(t2, clone)
        end

        p2:CreateSound("rbxassetid://108099224793848", 1.25, 1 + 0.1 * math.random(), nil, true, 5)
        wait(2.25)

        for _, v9 in pairs(t2) do
            if v9:IsA("ParticleEmitter") then
                v9.Enabled = false
            end

            for _, descendant in pairs(v9:GetDescendants()) do
                if descendant:IsA("ParticleEmitter") then
                    descendant.Enabled = false
                end
            end
        end

        local clone = script.Explode.Attachment:Clone()

        clone.Parent = RootPart
        Utility:PlayParticles(clone)
        table.insert(p2._destroy_these, clone)
        p2:CreateSound("rbxassetid://133816595599115", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
    end
end

function self._Init(_) -- line: 111
end

return self
end)(SCF_module("Firework Show"))

SCF_Finishers["Flick"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local Spring = SCF_Spring
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 27
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayServer(p1, ...)
    wait(1)
    Utility:Knockback(p1._is_humanoid and p1._subject.RootPart or p1._subject, p1:_GetKnockbackDirection() * 75)
end

function self.PlayClient(p2, ...) -- line: 38
    -- upvalues: RunService (copy), Ragdoll (copy), Utility (copy), Spring (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v5 = p2:_GetKnockbackDirection()
    local clone = script.Model:Clone()

    clone.Parent = p2._subject
    table.insert(p2._destroy_these, clone)

    local v6 = Spring.new(RootPart.Position + -v5 * Vector3.new(5, -5, 5) * 2, 1, 10)
    local v7 = tick()

    while tick() < v7 + 1 do
        v6.Target = RootPart.Position + -v5 * Vector3.new(1, -1, 1)
        clone:PivotTo(CFrame.new(v6.Value) * CFrame.new(Vector3.new(0, 0, 0), v5 * Vector3.new(1, 0, 1)))
        RunService.RenderStepped:Wait()
    end

    p2:CreateSound("rbxassetid://120809068918800", 1.25, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://92760487729234", 2.5, 1, nil, true, 5)
    clone.Before.Transparency = 1
    clone.After.Transparency = 0

    local v8 = clone.After.Size * 2
    local Size, _CFrame = clone.After.Size, clone.After.CFrame
    local v11 = (v5 * Vector3.new(1, 0, 1) + Vector3.new(0, math.abs(v5.Y), 0)) * 2

    Utility:RenderstepForLoop(0, 100, 4, function(p3) -- line: 68
        -- upvalues: clone (copy), v8 (copy), Size (copy), _CFrame (copy), v11 (copy)
        local v12 = 1 - (1 - p3 / 100) ^ 3

        clone.After.Size = v8:Lerp(Size, v12)
        clone.After.CFrame = _CFrame + v11:Lerp(Vector3.new(0, 0, 0), v12)
    end)

    local _CFrame2 = clone.After.CFrame
    local v13 = clone.After.CFrame - Vector3.new(0, 10, 0)

    Utility:RenderstepForLoop(0, 100, 4, function(p4) -- line: 78
        -- upvalues: clone (copy), _CFrame2 (copy), v13 (copy)
        local v14 = (p4 / 100) ^ 3

        clone.After.CFrame = _CFrame2:Lerp(v13, v14)
    end)
end

function self._GetKnockbackDirection(p5) -- line: 89
    return (Random.new(p5._serial and p5._serial.Seed or p5._seed):NextUnitVector() * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0)).Unit
end

function self._Init(_) -- line: 93
end

return self
end)(SCF_module("Flick"))

SCF_Finishers["Flop"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local t1 = {
    "rbxassetid://88375867455898",
    "rbxassetid://79484939092852",
    "rbxassetid://107671189154511"
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 25
    -- upvalues: Ragdoll (copy), Utility (copy), t1 (copy)
    Ragdoll.PlayServer(p1, ...)

    if p1._is_humanoid then
        p1:_InternalThread(task.spawn, function() -- line: 32
            -- upvalues: p1 (copy), Utility (copy), t1 (copy)
            while true do
                wait(0.25)

                if p1._destroyed then
                    break
                end

                Utility:Knockback(p1._subject.RootPart, (Vector3.new(0, 20, 0)))
                p1:CreateSound(t1[math.random(#t1)], 1.25, 1 + 0.1 * math.random(), nil, true, 5)
                wait(0.5)

                if p1._destroyed then
                    return
                end
            end
        end)
    end
end

function self._Init(_) -- line: 56
end

return self
end)(SCF_module("Flop"))

SCF_Finishers["Folded"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 23
    -- upvalues: BetterDebris (copy)
    local RootPart = p1._subject.RootPart
    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.Velocity = Vector3.new(0, 0, 0)
    BodyVelocity.MaxForce = Vector3.new(10000, 0, 10000)
    BodyVelocity.Parent = RootPart
    table.insert(p1._destroy_these, BodyVelocity)
    BetterDebris:AddItem(BodyVelocity, 1.1)

    local BodyGyro = Instance.new("BodyGyro")

    BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
    BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
    BodyGyro.Parent = RootPart
    table.insert(p1._destroy_these, BodyGyro)
    BetterDebris:AddItem(BodyGyro, 1.1)
    wait(1.1)
    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(p2) -- line: 46
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://125438067163571"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end
end

function self._Init(_) -- line: 65
end

return self
end)(SCF_module("Folded"))

SCF_Finishers["For Glory"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local t1 = {
    "rbxassetid://91261888651237",
    "rbxassetid://116627376811943",
    "rbxassetid://131046967935934",
    "rbxassetid://98510973512946",
    "rbxassetid://102276174123211",
    "rbxassetid://119206791261589",
    "rbxassetid://85250994493837",
    "rbxassetid://80578622827590",
    "rbxassetid://108990615121442",
    "rbxassetid://123917383226893"
}
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    if p1._is_humanoid then
        p1._subject.HipHeight += 1.5

        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = p1:_GetAnimationID()

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.5)
        p1:_AnchorModel(0)
    end
end

function self.PlayClient(p2) -- line: 55
    -- upvalues: RunService (copy)
    if p2._is_humanoid then
        for _, v4 in pairs(p2:_GetObjects(true)) do
            if v4:IsA("BasePart") then
                v4.Color = Color3.fromRGB(105, 104, 106)
                v4.Material = Enum.Material.SmoothPlastic
                v4.MaterialVariant = ""

                if v4:IsA("MeshPart") then
                    v4.TextureID = ""
                end
            elseif v4:IsA("ParticleEmitter")
                or v4:IsA("Beam")
                or v4:IsA("Trail")
                or v4:IsA("Texture")
                or v4:IsA("Decal")
                or v4:IsA("Clothing")
                or v4:IsA("ShirtGraphic") then
                v4:Destroy()
            end
        end

        local Animation = Instance.new("Animation")

        Animation.AnimationId = p2:_GetAnimationID()

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        local connection = RunService.RenderStepped:Connect(function() -- line: 95
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame * CFrame.new(0, 2.25, 0))
        end)

        table.insert(p2._connections, connection)
        p2:CreateSound("rbxassetid://90323515241815", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(1.5)
        connection:Disconnect()

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Anchored = true
            end
        end
    end
end

function self._GetAnimationID(p3) -- line: 118
    -- upvalues: t1 (copy)
    return t1[Random.new(p3._serial and p3._serial.Seed or p3._seed):NextInteger(1, #t1)]
end

function self._Init(_) -- line: 122
end

return self
end)(SCF_module("For Glory"))

SCF_Finishers["Freeze"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2) -- line: 25
    -- upvalues: Utility (copy)
    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(110, 241, 243)
            v4.Material = Enum.Material.Glass
            v4.MaterialVariant = ""
            v4.Reflectance = 0.4
        elseif v4:IsA("ParticleEmitter") then
            v4:Destroy()
        elseif v4:IsA("Beam") then
            v4:Destroy()
        elseif v4:IsA("Trail") then
            v4:Destroy()
        end
    end

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Particles.Appear:Clone()

    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)
    p2:CreateSound("rbxassetid://93583856628897", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
    wait(3)
    p2:CreateSound("rbxassetid://132622182757236", 1, 1 + 0.1 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://122487606797793", 1, 1 + 0.1 * math.random(), nil, true, 5)
    clone:Destroy()

    for _, v5 in pairs(p2:_GetObjects(true)) do
        if v5:IsA("BasePart") and v5 ~= RootPart then
            v5:Destroy()
        end
    end

    local clone2 = script.Particles.Emit:Clone()

    clone2.Parent = RootPart
    table.insert(p2._destroy_these, clone2)
    Utility:PlayParticles(clone2)
end

function self._Init(_) -- line: 69
end

return self
end)(SCF_module("Freeze"))

SCF_Finishers["Frozen"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(10)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.CustomPhysicalProperties = PhysicalProperties.new(v4.CurrentPhysicalProperties.Density, 0, 0, 100, 100)
            v4.Velocity = Random.new():NextUnitVector() * 10
            v4.RotVelocity = Random.new():NextUnitVector() * 25
        end
    end
end

function self.PlayClient(p2) -- line: 33
    -- upvalues: Utility (copy)
    for _, v5 in pairs(p2:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Color = Color3.fromRGB(110, 241, 243)
            v5.Material = Enum.Material.Glass
            v5.MaterialVariant = ""
            v5.Reflectance = 0.4
        elseif v5:IsA("ParticleEmitter") then
            v5:Destroy()
        elseif v5:IsA("Beam") then
            v5:Destroy()
        elseif v5:IsA("Trail") then
            v5:Destroy()
        end
    end

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Particles.Appear:Clone()

    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)
    p2:CreateSound("rbxassetid://93583856628897", 1.5, 1.5 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 59
end

return self
end)(SCF_module("Frozen"))

SCF_Finishers["GOOAAALLLL"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 0.9)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://124846559963188"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(0.9)
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 57
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://124846559963188"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 1.7)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 71
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:CreateSound("rbxassetid://71681149544292", 1, 1, nil, true, 5)
        wait(0.6)
        p2:CreateSound("rbxassetid://83125848403089", 3, 1, nil, true, 5)
        wait(0.25)
        p2:CreateSound("rbxassetid://99072929297079", 1.5, 1, nil, true, 5)
    end
end

function self._Init(_) -- line: 105
end

return self
end)(SCF_module("GOOAAALLLL"))

SCF_Finishers["Giant Ice Spike"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

game:GetService("RunService")

local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local v1 = TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v4 = setmetatable(Ragdoll.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayServer(p1, ...) -- line: 27
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local v5, v6

    if p1._is_humanoid then
        local UpperTorso = p1._subject.Parent:FindFirstChild("UpperTorso")

        if UpperTorso then
            v5 = UpperTorso
            v6 = true
        else
            local RootPart = p1._subject.RootPart

            if RootPart then
                v5 = RootPart
                v6 = true
            else
                v6 = false
            end
        end
    else
        v6 = false
    end

    if not v6 then
        v5 = p1._subject
    end

    local _eliminator = p1._eliminator and p1._eliminator.Character and p1._eliminator.Character:FindFirstChild("HumanoidRootPart")

    if not _eliminator then
        return
    end

    for _, v7 in pairs(p1:_GetObjects(true)) do
        if v7:IsA("BasePart") then
            v7.CustomPhysicalProperties = PhysicalProperties.new(v7.CurrentPhysicalProperties.Density, 2, 0, 100, 100)
        end
    end

    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(10000, 10000, 10000)
    BodyVelocity.Velocity = CFrame.new(_eliminator.Position, v5.Position).LookVector * 300
    BodyVelocity.Parent = v5
    BetterDebris:AddItem(BodyVelocity, 5)

    local BodyGyro = Instance.new("BodyGyro")

    BodyGyro.CFrame = CFrame.new(v5.Position, _eliminator.Position)
    BodyGyro.Parent = v5
    BetterDebris:AddItem(BodyGyro, 5)
end

function self.PlayClient(p2, ...) -- line: 55
    -- upvalues: TweenService (copy), BetterDebris (copy), Ragdoll (copy), v1 (copy)
    Ragdoll.PlayClient(p2, ...)

    local v8, v9

    if p2._is_humanoid then
        local UpperTorso = p2._subject.Parent:FindFirstChild("UpperTorso")

        if UpperTorso then
            v8 = UpperTorso
            v9 = true
        else
            local RootPart = p2._subject.RootPart

            if RootPart then
                v8 = RootPart
                v9 = true
            else
                v9 = false
            end
        end
    else
        v9 = false
    end

    if not v9 then
        v8 = p2._subject
    end

    local clone = script.Icicle:Clone()

    clone.CFrame = v8.CFrame * CFrame.Angles(-1.5707963267948966, 0, 0)
    clone.WeldConstraint.Part0 = v8
    clone.Parent = v8
    table.insert(p2._destroy_these, clone)
    BetterDebris:AddItem(clone.WeldConstraint, 5 + v1.Time / 2)
    p2:CreateSound("rbxassetid://73317248668904", 1, 1 + 0.1 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://115260318005653", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
    wait(5)
    TweenService:Create(clone, v1, {
        Size = Vector3.new(0, 0, 0)
    }):Play()
    wait(v1.Time)
end

function self._Init(_) -- line: 81
end

return self
end)(SCF_module("Giant Ice Spike"))

SCF_Finishers["Giant Snowball"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local BetterDebris = SCF_BetterDebris
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 25
    -- upvalues: RunService (copy), Ragdoll (copy), BetterDebris (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Model:Clone()

    clone.PrimaryPart = clone.Primary
    clone.Parent = RootPart
    clone:ScaleTo(clone:GetScale() * (1 + 1 * math.random()))
    table.insert(p1._destroy_these, clone)
    BetterDebris:AddItem(clone, 10)

    local function get_position() -- line: 37
        -- upvalues: RootPart (copy)
        return RootPart.Position - Vector3.new(0, 1.5, 0)
    end

    local v4 = math.random() * 3.141592653589793 * 2

    Utility:RenderstepForLoop(0, 100, 4, function(p2) -- line: 43
        -- upvalues: RootPart (copy), clone (copy), v4 (copy)
        local v5 = RootPart.Position - Vector3.new(0, 1.5, 0)
        local v8 = v5 + Vector3.new(math.cos(v4), 0, (math.sin(v4))) * 128 + Vector3.new(0, 128, 0)
        local v9 = (v8 - v5).Magnitude * (1 - p2 / 100)

        clone:PivotTo(CFrame.new(v5, v8) * CFrame.new(0, 0, -v9 / 2))
    end)
    Utility:PlayParticles(clone)
    p1:CreateSound("rbxassetid://110743147230828", 1.5, 1 + 0.1 * math.random(), nil, true, 5)

    local v10 = tick()

    while tick() < v10 + 2 do
        clone:PivotTo(CFrame.new(RootPart.Position - Vector3.new(0, 1.5, 0)))
        RunService.RenderStepped:Wait()
    end

    clone.PrimaryPart.Anchored = false
end

function self._Init(_) -- line: 72
end

return self
end)(SCF_module("Giant Snowball"))

SCF_Finishers["Gingerbreadify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local t1 = {
    { "RightUpperArm", "RightLowerArm", "RightHand" },
    { "LeftUpperArm", "LeftLowerArm", "LeftHand" },
    { "RightUpperLeg", "RightLowerLeg", "RightFoot" },
    { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" },
    { "UpperTorso", "LowerTorso", "Head" }
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 18
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 30
    -- upvalues: Ragdoll (copy), t1 (copy)
    Ragdoll.PlayServer(p1, ...)
    wait(#t1 * 0.2 + 1)
    p1:_HideBody()
end

function self.PlayClient(p2, ...) -- line: 38
    -- upvalues: Ragdoll (copy), t1 (copy)
    Ragdoll.PlayClient(p2, ...)

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            if not (v4.Transparency >= 0.99) then
                v4.Color = Color3.fromRGB(106, 73, 50)
                v4.Material = Enum.Material.Slate

                if v4.Name == "Head" then
                    script.Head:Clone().Parent = v4
                elseif v4.Name == "UpperTorso" then
                    script.UpperTorso:Clone().Parent = v4
                elseif v4.Name ~= "LowerTorso" then
                    for _, child in pairs(script.Textures:GetChildren()) do
                        child:Clone().Parent = v4
                    end
                end
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("Texture") then
            v4:Destroy()
        end
    end

    if p2._is_humanoid then
        local t3 = {}

        for v5 in pairs(t1) do
            table.insert(t3, v5)
        end

        wait(1)

        for _ = 1, #t3 do
            local v6 = table.remove(t3, math.random(#t3))

            for _, v7 in pairs(t1[v6]) do
                p2._subject.Parent[v7]:Destroy()
            end

            p2:CreateSound("rbxassetid://18128896162", 1, 1 + 0.1 * math.random(), nil, true, 5)
            wait(0.2)
        end

        p2:CreateSound("rbxassetid://18128949754", 1, 1 + 0.1 * math.random(), nil, true, 10)
    end
end

function self._Init(_) -- line: 95
end

return self
end)(SCF_module("Gingerbreadify"))

SCF_Finishers["Goofy Brawl"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Particles:Clone()

    clone.CFrame = RootPart.CFrame
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = RootPart
    WeldConstraint.Part1 = clone
    WeldConstraint.Parent = clone
    p1:CreateSound("rbxassetid://110334213997451", 0.75, 0.95 + 0.1 * math.random(), nil, true, 10)
    p1:CreateSound("rbxassetid://85939220046386", 1, 0.95 + 0.1 * math.random(), nil, true, 10)

    local v4 = true

    p1:_InternalThread(task.spawn, function() -- line: 40
        -- upvalues: p1 (copy), clone (copy), v4 (ref)
        while v4 do
            local clone2 = script.Props:GetChildren()[math.random(#script.Props:GetChildren())]:Clone()

            clone2:PivotTo(clone.CFrame * CFrame.Angles(math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2, math.random() * 3.141592653589793 * 2))
            clone2:ScaleTo(clone2:GetScale() * (1 + 2 * math.random()))

            for _, child in pairs(clone2:GetChildren()) do
                if child ~= clone2.Primary then
                    local WeldConstraint = Instance.new("WeldConstraint")

                    WeldConstraint.Part0 = child
                    WeldConstraint.Part1 = clone2.Primary
                    WeldConstraint.Parent = clone2.Primary
                end
            end

            clone2.Primary.Velocity = (Random.new():NextUnitVector() + Vector3.new(0, 2, 0)).Unit * (40 + 60 * math.random())
            clone2.Primary.RotVelocity = Random.new():NextUnitVector() * (5 + 20 * math.random())
            clone2.Parent = clone
            table.insert(p1._destroy_these, clone2)
            wait(0.1 + 0.6 * math.random())
        end
    end)
    wait(7.5)
    v4 = false

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            descendant.Enabled = false
        end
    end
end

function self._Init(_) -- line: 80
end

return self
end)(SCF_module("Goofy Brawl"))

SCF_Finishers["Grapple Hooked"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 24
    -- upvalues: RunService (copy)
    p1:_Ragdoll()
    p1:_AnchorModel(0, false)
    p1:_AnchorModel(6.2)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart
    table.insert(p1._destroy_these, Attachment)

    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local connection = RunService.Heartbeat:Connect(function() -- line: 41
        -- upvalues: RootPart (copy), clone (copy), v4 (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4 - Vector3.new(0, 1.5, 0))
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p1:CreateSound("rbxassetid://92178332551602", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(1.95)
        p1:CreateSound("rbxassetid://8971407217", 1, 1 + 0.1 * math.random(), nil, true, 5)
        connection:Disconnect()
        Attachment.WorldCFrame = clone.Hook.Attachment.WorldCFrame

        local AlignPosition = Instance.new("AlignPosition")

        AlignPosition.RigidityEnabled = true
        AlignPosition.Attachment1 = clone.Hook.Attachment
        AlignPosition.Attachment0 = Attachment
        AlignPosition.Parent = clone
        table.insert(p1._destroy_these, AlignPosition)
        wait(0.75)
        p1:CreateSound("rbxassetid://105623111691289", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(0.5)
        AlignPosition:Destroy()
        Attachment:Destroy()
        p1:_AnchorModel()
    end

    connection:Disconnect()
    clone:Destroy()
end

function self._Init(_) -- line: 87
end

return self
end)(SCF_module("Grapple Hooked"))

SCF_Finishers["Hacked"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local UpperTorso = p1._is_humanoid and p1._subject.Parent:FindFirstChild("UpperTorso") or p1._subject
    local clone = script.Particles:Clone()

    clone.CFrame = UpperTorso.CFrame
    clone.Parent = p1._subject
    table.insert(p1._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = UpperTorso
    WeldConstraint.Part1 = clone
    WeldConstraint.Parent = clone
    p1:CreateSound("rbxassetid://94428502262714", 1, 0.9 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Hacked"))

SCF_Finishers["Heartbeat"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local clone = script.Particles.Attachment:Clone()

    clone.Parent = p1._is_humanoid and p1._subject.Parent.UpperTorso or p1._subject
    table.insert(p1._destroy_these, clone)

    for _, child in pairs(clone:GetChildren()) do
        if child:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(child, 0.25)
        end
    end

    Utility:PlayParticles(clone)
    wait(0.5)

    for i = 1, 3 do
        p1:CreateSound("rbxassetid://127325407221199", 1.5 - i * 0.25, 1, nil, true, 5)
        wait(0.9)
    end

    p1:CreateSound("rbxassetid://106567630436220", 0.75, 1, nil, true, 5)
end

function self._Init(_) -- line: 51
end

return self
end)(SCF_module("Heartbeat"))

SCF_Finishers["Heavy Head"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true

    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://90573604180891"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end

    wait(1.8)
    RootPart.Anchored = false
    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(p2) -- line: 48
    -- upvalues: RunService (copy)
    if p2._is_humanoid then
        local Head = p2._subject.Parent.Head
        local clone = Head:Clone()

        clone.CanCollide = false
        clone.CanTouch = false
        clone.CanQuery = false
        clone.Anchored = true
        clone.Parent = Head

        for _, child in pairs(clone:GetChildren()) do
            if not child:IsA("Decal") then
                child:Destroy()
            end
        end

        for _, child in pairs(Head:GetChildren()) do
            if child:IsA("Decal") then
                child.LocalTransparencyModifier = 1
            end
        end

        Head.LocalTransparencyModifier = 1

        local v4 = tick()

        table.insert(p2._connections, RunService.RenderStepped:Connect(function(_) -- line: 77
            -- upvalues: Head (copy), clone (copy), v4 (copy)
            local v7 = math.clamp((tick() - v4) / 1.8, 0, 1)

            clone.Size = Head.Size * (v7 * 2 + 1)
            clone.CFrame = Head.CFrame * CFrame.new(0, -Head.Size.Y / 2 + clone.Size.Y / 2, 0)
        end))
        p2:CreateSound("rbxassetid://102780719481956", 1, 1, nil, true, 5)
    end
end

function self._Init(_) -- line: 91
end

return self
end)(SCF_module("Heavy Head"))

SCF_Finishers["High Gravity"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 22
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(0, 10000, 0)
    BodyVelocity.Velocity = Vector3.new(0, -100, 0)
    BodyVelocity.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
    BetterDebris:AddItem(BodyVelocity, 3)
end

function self.PlayClient(p2, ...) -- line: 32
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Particles:Clone()

    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 41
        -- upvalues: RootPart (copy), clone (copy)
        clone.CFrame = CFrame.new(RootPart.Position)
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://71853893910123", 2, 1, nil, true, 5)
    wait(3)
    connection:Disconnect()

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            descendant.Enabled = false
        end
    end
end

function self._Init(_) -- line: 64
end

return self
end)(SCF_module("High Gravity"))

SCF_Finishers["Hooked"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 24
    -- upvalues: RunService (copy)
    p1:_Ragdoll()
    p1:_AnchorModel(0, false)
    p1:_AnchorModel(6.2)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart
    table.insert(p1._destroy_these, Attachment)

    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local connection = RunService.Heartbeat:Connect(function() -- line: 41
        -- upvalues: RootPart (copy), clone (copy), v4 (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4 - Vector3.new(0, 1.5, 0))
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p1:CreateSound("rbxassetid://8971407111", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(1.95)
        p1:CreateSound("rbxassetid://8971407217", 1, 1 + 0.1 * math.random(), nil, true, 5)
        connection:Disconnect()
        Attachment.WorldCFrame = clone.Hook.Attachment.WorldCFrame

        local AlignPosition = Instance.new("AlignPosition")

        AlignPosition.RigidityEnabled = true
        AlignPosition.Attachment1 = clone.Hook.Attachment
        AlignPosition.Attachment0 = Attachment
        AlignPosition.Parent = clone
        table.insert(p1._destroy_these, AlignPosition)
        wait(0.75)
        p1:CreateSound("rbxassetid://8971407314", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(0.5)
        AlignPosition:Destroy()
        Attachment:Destroy()
        p1:_AnchorModel()
    end

    connection:Disconnect()
    clone:Destroy()
end

function self._Init(_) -- line: 87
end

return self
end)(SCF_module("Hooked"))

SCF_Finishers["Ignite"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(0, 0, 0)
            v4.Material = Enum.Material.SmoothPlastic
            v4.MaterialVariant = "Scorched"

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    for _, v5 in pairs(p1:_GetObjects()) do
        if v5:IsA("BasePart") then
            for _, child in pairs(script.Particles:GetChildren()) do
                local clone = child:Clone()

                clone.Parent = v5
                table.insert(p1._destroy_these, clone)
            end
        end
    end

    p1:CreateSound("rbxassetid://130652232992636", 1, 1 + 0.1 * math.random(), nil, true, 5)
    p1:CreateSound("rbxassetid://99039883606432", 1, 1, nil, true)
end

function self._Init(_) -- line: 59
end

return self
end)(SCF_module("Ignite"))

SCF_Finishers["Impact Frame"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyVelocity = Instance.new("BodyVelocity")

        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        BodyVelocity.MaxForce = Vector3.new(10000, 0, 10000)
        BodyVelocity.Parent = RootPart
        table.insert(p1._destroy_these, BodyVelocity)
        BetterDebris:AddItem(BodyVelocity, 0.5)

        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 0.5)
        wait(0.5)
        BodyVelocity:Destroy()
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()

        local BodyVelocity2 = Instance.new("BodyVelocity")

        BodyVelocity2.MaxForce = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyVelocity2.Velocity = RootPart.CFrame.RightVector * 64
        BodyVelocity2.Parent = RootPart
        table.insert(p1._destroy_these, BodyVelocity2)
        BetterDebris:AddItem(BodyVelocity2, 0.2)
    end
end

function self.PlayClient(p2) -- line: 61
    -- upvalues: Utility (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://101848673881346"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(0.25)

        local clone = script.Particles:Clone()

        clone.Parent = workspace
        clone.CFrame = (p2._is_humanoid and p2._subject.RootPart or p2._subject).CFrame
        table.insert(p2._destroy_these, clone)
        Utility:PlayParticles(clone)
        p2:CreateSound("rbxassetid://79427627396361", 1.5, 0.95 + 0.1 * math.random(), nil, true, 5)

        local Highlight = Instance.new("Highlight")

        Highlight.FillColor = Color3.fromRGB(255, 255, 255)
        Highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
        Highlight.OutlineTransparency = 0
        Highlight.FillTransparency = 0
        Highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        Highlight.Parent = p2._subject.Parent
        table.insert(p2._destroy_these, Highlight)
        wait(0.05)
        Highlight.FillColor = Color3.fromRGB(0, 0, 0)
        Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        wait(0.05)
        Highlight.FillColor = Color3.fromRGB(255, 255, 255)
        Highlight.OutlineColor = Color3.fromRGB(0, 0, 0)
        wait(0.05)
        Highlight:Destroy()
    end
end

function self._Init(_) -- line: 113
end

return self
end)(SCF_module("Impact Frame"))

SCF_Finishers["Impaled"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 1.5)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://135124706498215"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.25)

        local RootPartPosition = p1._subject.RootPart.Position

        wait(0.25)
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()

        local v4 = p1._subject.RootPart.Position - RootPartPosition
        local v5 = if v4.Magnitude <= 0.01 then Vector3.new(0, 0, 0) else v4.Unit

        p1._subject.RootPart.Velocity = v5 * -256
    end
end

function self.PlayClient(p2) -- line: 66
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://135124706498215"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2.2)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 81
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:CreateSound("rbxassetid://77810366972840", 1, 1 + 0.1 * math.random(), nil, true, 5)
        wait(1)
        p2:CreateSound("rbxassetid://76979641579471", 1, 1 + 0.1 * math.random(), nil, true, 5)
    end
end

function self._Init(_) -- line: 108
end

return self
end)(SCF_module("Impaled"))

SCF_Finishers["Inflate"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 27
    p1:_AnchorModel(0)
    wait(2)
    p1:_HideBody()
end

function self.PlayClient(p2) -- line: 35
    -- upvalues: RunService (copy), Utility (copy)
    local v4 = Color3.fromHSV(math.random(), 1, 1)
    local t2 = {}

    for _, v5 in pairs(p2:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Color = v4
            v5.Material = Enum.Material.Glass

            if v5:IsA("MeshPart") then
                v5.TextureID = ""
            end

            table.insert(t2, v5)
        end
    end

    local Parent = p2._is_humanoid and p2._subject.Parent or nil
    local v6 = Parent and Parent:GetScale()
    local v7 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 56
        -- upvalues: t2 (copy), Parent (copy), v7 (copy), v6 (copy)
        local v8 = ((tick() - v7) / 2) ^ 1.5
        local v10 = ((1 - math.cos(15.707963267948966 * v8)) / 4 + 4 * v8) / 4.5
        local v11 = 0.5 + 2.5 * v10

        if Parent then
            Parent:ScaleTo(v6 * v11)
        end

        local v12 = if v10 < 0.15 then 0 else (v10 ^ 4 - 0.15) / 0.75 * 0.5

        for _, v13 in pairs(t2) do
            v13.LocalTransparencyModifier = v12
        end
    end)

    table.insert(p2._connections, connection)
    p2:_InternalThread(task.defer, function() -- line: 74
        -- upvalues: p2 (copy)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
        wait(0.78)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
        wait(0.8)
        p2:CreateSound("rbxassetid://135921915396785", 1, 1, nil, true, 5)
    end)
    wait(2)
    connection:Disconnect()

    local clone = script.Particles:Clone()

    clone.Parent = workspace
    clone.CFrame = (p2._is_humanoid and p2._subject.RootPart or p2._subject).CFrame
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            descendant.Color = ColorSequence.new(v4)
        end
    end

    p2:CreateSound("rbxassetid://94915446476512", 1, 1, clone, true, 5)
end

function self._Init(_) -- line: 109
end

return self
end)(SCF_module("Inflate"))

SCF_Finishers["Instability"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 22
    p1:_BreakJoints()
    p1:_AnchorModel()

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") and v4.Name ~= "HumanoidRootPart" then
            v4.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 128
            v4.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 32
        end
    end
end

function self.PlayClient(p2) -- line: 34
    -- upvalues: BetterDebris (copy), Utility (copy)
    p2:CreateSound("rbxassetid://119382605046173", 1, 1 + 0.1 * math.random(), nil, true, 5)

    local clone = script.Explosion:Clone()

    clone.CFrame = (p2._is_humanoid and p2._subject.RootPart or p2._subject).CFrame
    clone.Parent = p2._subject
    table.insert(p2._destroy_these, clone)
    BetterDebris:AddItem(clone, 5)
    Utility:PlayParticles(clone)
end

function self._Init(_) -- line: 49
end

return self
end)(SCF_module("Instability"))

SCF_Finishers["Jolly Judgement"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

game:GetService("HttpService")
game:GetService("Lighting")

local Players = game:GetService("Players")
local CONSTANTS = SCF_CONSTANTS
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local v1 = CONSTANTS.IS_CLIENT and SCF_FighterController
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v4 = setmetatable(Ragdoll.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayClient(p1, p2) -- line: 27
    -- upvalues: TweenService (copy), Ragdoll (copy), Utility (copy), v1 (copy)
    Ragdoll.PlayClient(p1, p2)

    if not p2 then
        local Fighter = v1:GetFighter(p1._eliminator)

        if not Fighter or not Fighter:Get("IsSpectating") then
            return
        end
    end

    p1:CreateSound("rbxassetid://127879822444105", 1.25, 0.95 + 0.1 * math.random(), script, true, 10)
    p1:CreateSound("rbxassetid://118355855043527", 0.875, 0.98 + 0.04 * math.random(), script, true, 10)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local Part = Instance.new("Part")

    Part.CFrame = CFrame.new(RootPart.Position)
    Part.Size = Vector3.new(1, 1, 1)
    Part.Transparency = 1
    Part.CastShadow = false
    Part.CanCollide = false
    Part.CanTouch = false
    Part.CanQuery = false
    Part.Anchored = true
    Part.Parent = RootPart
    table.insert(p1._destroy_these, Part)

    local v5 = math.random() < 0.5
    local clone = script.BillboardGui:Clone()

    clone.Value.Text = v5 and "NAUGHTY." or "NICE!"
    clone.Value.TextColor3 = v5 and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(100, 255, 50)
    clone.Value.UIStroke.Color = v5 and Color3.fromRGB(127, 25, 25) or Color3.fromRGB(50, 127, 25)
    clone.Value.UIStroke.Transparency = 0
    clone.Parent = Part
    table.insert(p1._destroy_these, clone)

    local Value = clone.Value
    local v6 = if v5 then 1 else -1

    Utility:RenderstepForLoop(0, 100, 3, function(p3) -- line: 66
        -- upvalues: Value (copy), v6 (copy), TweenService (copy)
        local v7 = p3 / 100
        local Value2 = TweenService:GetValue(v7, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        local Value3 = TweenService:GetValue(v7, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        local v8 = 1 - 0.5 * Value3

        Value.Position = UDim2.new(0.5 + 0.125 * Value2 * v6, 0, 0.5 + 0.125 * Value3, 0)
        Value.Size = UDim2.new(1 * v8, 0, 0.075 * v8, 0)
        Value.Rotation = v7 ^ 4 * 260 * v6
    end)
    clone:Destroy()
end

function self._Init(_) -- line: 84
end

return self
end)(SCF_module("Jolly Judgement"))

SCF_Finishers["Kiddie Pool"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local Spring = SCF_Spring
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.CFrame = CFrame.new(p1:_GetGroundPosition(RootPart.Position, p1:_GetObjects(true))) * RootPart.CFrame.Rotation + Vector3.new(0, 2, 0)
end

function self.PlayClient(p2, ...) -- line: 31
    -- upvalues: RunService (copy), Ragdoll (copy), Utility (copy), Spring (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = p2._subject
    table.insert(p2._destroy_these, clone)

    local clone2 = script.Particles:Clone()

    clone2.CFrame = CFrame.new(RootPart.Position)
    clone2.Parent = RootPart
    table.insert(p2._destroy_these, clone2)
    Utility:PlayParticles(clone2)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = clone2
    WeldConstraint.Part1 = RootPart
    WeldConstraint.Parent = clone2

    local v5 = p2:_GetObjects(true)
    local v6 = Spring.new(RootPart.Position, 1, 2)

    table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 55
        -- upvalues: p2 (copy), RootPart (copy), v4 (copy), clone (copy), v5 (copy), v6 (copy)
        v6.Target = p2:_GetGroundPosition(RootPart.Position, v5)
        clone:PivotTo(CFrame.new(v6.Value.X, v6.Target.Y, v6.Value.Z) * v4)
    end))
    p2:CreateSound("rbxassetid://17812496122", 1, 1.1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 67
end

return self
end)(SCF_module("Kiddie Pool"))

SCF_Finishers["Leprechaunify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    if p1._is_humanoid then
        p1._subject.Parent:ScaleTo(p1._subject.Parent:GetScale() * 0.75)
    end
end

function self.PlayClient(p2, ...) -- line: 31
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)
    p2:CreateSound("rbxassetid://109652754163016", 1.25, 1 + 0.1 * math.random(), nil, true, 5)

    local v4 = p2._is_humanoid and p2._subject.Parent:FindFirstChild("Head")

    if not v4 then
        return
    end

    local clone = script.Model:Clone()

    clone.PrimaryPart = clone.Primary
    clone:PivotTo(v4.CFrame)
    clone:ScaleTo(clone:GetScale() * v4.Size.Y / 1)
    clone.Parent = v4
    table.insert(p2._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = v4
    WeldConstraint.Part1 = clone.Primary
    WeldConstraint.Parent = clone

    local clone2 = script.Particles.Attachment:Clone()

    clone2.Parent = v4
    table.insert(p2._destroy_these, clone2)
    Utility:PlayParticles(clone2)
end

function self._Init(_) -- line: 64
end

return self
end)(SCF_module("Leprechaunify"))

SCF_Finishers["Loose Coconut"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart
        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 0.9)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://101421209862049"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(0.9)
        BodyGyro:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 57
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://101421209862049"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 71
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(CFrame.new(p2._subject.RootPart.Position))
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:CreateSound("rbxassetid://116201731188517", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
        wait(0.9)
        p2:CreateSound("rbxassetid://120888397045170", 1, 0.9 + 0.2 * math.random(), nil, true, 5)
    end
end

function self._Init(_) -- line: 96
end

return self
end)(SCF_module("Loose Coconut"))

SCF_Finishers["Lost Soul"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)

        if clone:IsA("Attachment") then
            clone.WorldCFrame = CFrame.new(clone.WorldPosition)
        end
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://105446759660735", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 46
end

return self
end)(SCF_module("Lost Soul"))

SCF_Finishers["Low Gravity"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 22
    -- upvalues: Utility (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart

    local AngularVelocity = Instance.new("AngularVelocity")

    AngularVelocity.MaxTorque = 10000
    AngularVelocity.AngularVelocity = Random.new():NextUnitVector() * 5
    AngularVelocity.Attachment0 = Attachment
    AngularVelocity.Parent = RootPart
    table.insert(p1._destroy_these, AngularVelocity)

    local clone = script.Guide:Clone()

    clone.BodyForce.Force = Vector3.new(0, workspace.Gravity * clone:GetMass() * 0.875, 0)
    clone.CFrame = RootPart.CFrame
    clone.CollisionGroup = RootPart.CollisionGroup

    for _, v5 in pairs(p1:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Massless = true

            local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

            NoCollisionConstraint.Part0 = clone
            NoCollisionConstraint.Part1 = v5
            NoCollisionConstraint.Parent = clone
        end
    end

    local Attachment2 = Instance.new("Attachment")

    Attachment2.Parent = RootPart

    local AlignPosition = Instance.new("AlignPosition")

    AlignPosition.Attachment0 = Attachment2
    AlignPosition.Attachment1 = clone.Attachment
    AlignPosition.MaxForce = 1E+06
    AlignPosition.MaxVelocity = 32
    AlignPosition.Parent = clone
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)
    Utility:Knockback(clone, Random.new():NextUnitVector() * Vector3.new(1, 0, 1) * 10 + Vector3.new(0, 15, 0))
    p1:_Ragdoll()
end

function self.PlayClient(p2) -- line: 69
    p2:CreateSound("rbxassetid://115089214845604", 1, 1 + 0.1 * math.random(), nil, true, 10)
end

function self._Init(_) -- line: 77
end

return self
end)(SCF_module("Low Gravity"))

SCF_Finishers["Midas Touch"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2, ...) -- line: 25
    -- upvalues: Utility (copy)
    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(255, 170, 24)
            v4.Material = Enum.Material.Glass
            v4.MaterialVariant = ""
            v4.Reflectance = 0.4

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    local clone = script.Particles.Enabled:Clone()

    clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
    table.insert(p2._destroy_these, clone)

    local t2 = {}

    for _, child in pairs(script.Particles.Emit:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
        table.insert(p2._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p2:CreateSound("rbxassetid://120916927127339", 1.5, 1 + 0.1 * math.random(), nil, true, 10)
end

function self._Init(_) -- line: 62
end

return self
end)(SCF_module("Midas Touch"))

SCF_Finishers["Mow Them Down"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 27
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    wait(0.794)
    p1:_HideBody({
        RootPart
    })
end

function self.PlayClient(p2, ...) -- line: 37
    -- upvalues: RunService (copy), Players (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)

    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

    Parent.Archivable = true

    local clone = Parent:Clone()

    table.insert(p2._destroy_these, clone)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v4 = p2:_GetGroundPosition(RootPart.Position, p2:_GetObjects(true))
    local clone2 = script.Model:Clone()

    clone2.Parent = workspace
    table.insert(p2._destroy_these, clone2)

    local t2 = {}

    for _, descendant in pairs(clone2:GetDescendants()) do
        if descendant:IsA("BasePart") then
            table.insert(t2, descendant)
        elseif descendant:IsA("ParticleEmitter") then
            table.insert(t2, descendant)
        elseif descendant:IsA("Beam") then
            table.insert(t2, descendant)
        end
    end

    local Position
    local Unit = (Random.new():NextUnitVector() * Vector3.new(1, 0, 1)).Unit
    local v5 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 65
        -- upvalues: RootPart (copy), v4 (copy), clone2 (copy), t2 (copy), Position (ref), Unit (copy), v5 (copy)
        local v7 = math.clamp((tick() - v5) / 1, 0, 1) ^ 3
        local v9 = (1 - math.sin(3.141592653589793 * v7)) ^ 10

        if not Position or v7 < 0.4 then
            Position = RootPart.Position
        end

        clone2:PivotTo(CFrame.new(Position.X, v4.Y, Position.Z) * CFrame.new(Vector3.new(0, 0, 0), -Unit).Rotation * CFrame.new(0, 0, v7 * 32 + -16) * CFrame.Angles(0, -1.5707963267948966, 0))

        for _, v10 in pairs(t2) do
            v10.LocalTransparencyModifier = v9
        end
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://70481114201477", 1, 1 + 0.25 * math.random(), clone2:GetChildren()[1], true, 10)
    p2:CreateSound("rbxassetid://96644061235295", 1, 1 + 0.25 * math.random(), clone2:GetChildren()[1], true, 10)
    wait(0.5940000000000001)
    p2:CreateSound("rbxassetid://88391131441060", 1, 1 + 0.25 * math.random(), clone2:GetChildren()[1], true, 10)
    wait(0.2)

    local Camera = Instance.new("Camera")
    local clone3 = script.Flattened:Clone()

    clone3.CFrame = CFrame.new(p2:_GetGroundPosition(RootPart.Position, p2:_GetObjects(true)))
    clone3.Parent = workspace
    table.insert(p2._destroy_these, clone3)

    for _, v11 in pairs({
            clone2:GetDescendants(),
            p2:_GetObjects(true)
        }) do
        for _, v12 in pairs(v11) do
            if v12:IsA("BasePart") then
                local NoCollisionConstraint = Instance.new("NoCollisionConstraint")

                NoCollisionConstraint.Part0 = v12
                NoCollisionConstraint.Part1 = clone3
                NoCollisionConstraint.Parent = clone3
            end
        end
    end

    for _, descendant in pairs(clone3:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(descendant, 2)
        end
    end

    Utility:PlayParticles(clone3)

    local SurfaceGui = clone3.SurfaceGui

    SurfaceGui.ViewportFrame.CurrentCamera = Camera
    SurfaceGui.Adornee = clone3
    SurfaceGui.Parent = Players.LocalPlayer.PlayerGui
    table.insert(p2._destroy_these, SurfaceGui)

    local clone4 = clone:Clone()

    clone4:PivotTo(clone4:GetPivot().Rotation)
    clone4.Parent = SurfaceGui.ViewportFrame
    Camera.CFrame = CFrame.new(Vector3.new(0, 15, 0), (Vector3.new(0, 0, 0))) * CFrame.Angles(0, 0, 3.141592653589793)
    Camera.FieldOfView = 30
    Camera.Parent = SurfaceGui.ViewportFrame
    wait(0.20599999999999996)
    connection:Disconnect()
    wait(3)
    clone2:Destroy()
end

function self._Init(_) -- line: 146
end

return self
end)(SCF_module("Mow Them Down"))

SCF_Finishers["Northern Light Show"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 22
    -- upvalues: RunService (copy), Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, 6.283185307179586 * math.random(), 0)
    local clone = script.Aurora:Clone()

    clone.PrimaryPart = clone.Primary
    clone.Parent = p1._subject
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 33
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)
    p1:CreateSound("rbxassetid://81606650181214", 1, 1.25 + 0.125 * math.random(), nil, true, 5)

    local Children = clone.Beams:GetChildren()

    Utility:RenderstepForLoop(0, 100, 1, function(p2) -- line: 43
        -- upvalues: Children (copy)
        for _, v5 in pairs(Children) do
            v5.LocalTransparencyModifier = 1 - p2 / 100
        end
    end)
    wait(3)
    Utility:RenderstepForLoop(0, 100, 1, function(p3) -- line: 51
        -- upvalues: Children (copy)
        for _, v6 in pairs(Children) do
            v6.LocalTransparencyModifier = p3 / 100
        end
    end)
    connection:Disconnect()
end

function self._Init(_) -- line: 64
end

return self
end)(SCF_module("Northern Light Show"))

SCF_Finishers["OOF"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    p1:_BreakJoints()
    p1:_InternalThread(task.delay, 0.25, p1._BreakJoints, p1)
    p1:_AnchorModel()

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") then
            v4.AssemblyLinearVelocity = v4.AssemblyLinearVelocity + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 10
        end
    end
end

function self.PlayClient(p2) -- line: 32
    p2:CreateSound("rbxassetid://79348298352567", 1.25, 1 + 0.1 * math.random(), nil, true)
end

function self._Init(_) -- line: 40
end

return self
end)(SCF_module("OOF"))

SCF_Finishers["Opulent"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(255, 232, 128)
            v4.Material = Enum.Material.Glass
            v4.MaterialVariant = ""
            v4.Reflectance = 0.4

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    local function scale(p2, p3) -- line: 39
        -- upvalues: Utility (copy)
        if p2:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(p2, p3)
        end
    end

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)

        if child:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(child, 0.5)
        end

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("ParticleEmitter") then
                Utility:ScaleParticleEmitter(descendant, 0.5)
            end
        end
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://18179281854", 2, 0.9 + 0.2 * math.random(), nil, true, 10)
end

function self._Init(_) -- line: 68
end

return self
end)(SCF_module("Opulent"))

SCF_Finishers["Orbital Strike"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local v1 = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local v2 = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v5 = setmetatable(Ragdoll.new(...), self)

    v5:_Init()

    return v5
end

function self.PlayServer(p1, ...) -- line: 27
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(0, 10000, 0)
    BodyVelocity.Velocity = Vector3.new(0, -100, 0)
    BodyVelocity.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
    BetterDebris:AddItem(BodyVelocity, 3)
end

function self.PlayClient(p2, ...) -- line: 37
    -- upvalues: TweenService (copy), RunService (copy), Ragdoll (copy), v1 (copy), v2 (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v6 = p2:_GetGroundPosition(RootPart.Position, {
        p2._is_humanoid and p2._subject.Parent or p2._subject
    })

    for _, v7 in pairs(p2:_GetObjects(true)) do
        if v7:IsA("BasePart") and v7 ~= RootPart then
            v7:Destroy()
        end
    end

    RootPart.Size = Vector3.new(0, 0, 0)

    local clone = script.DustPile:Clone()

    clone.Anchored = true
    clone.Size = Vector3.new(0, 0, 0)
    clone.CFrame = CFrame.new(v6) * CFrame.new(0, clone.Size.Y / 2, 0)
    clone.CollisionGroup = "IgnoreEntities"
    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    TweenService:Create(clone, v1, {
        Size = script.DustPile.Size
    }):Play()

    local clone2 = script.Particles:Clone()

    clone2.Parent = clone
    table.insert(p2._destroy_these, clone2)

    local connection = RunService.RenderStepped:Connect(function() -- line: 64
        -- upvalues: clone (copy), clone2 (copy)
        clone2.CFrame = CFrame.new(clone.Position + Vector3.new(0, 1, 0))
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://118654142384127", 1.25, 0.95 + 0.1 * math.random(), clone2, true, 10)
    wait(1)
    connection:Disconnect()

    for _, descendant in pairs(clone2:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            descendant.Enabled = false
        end
    end

    clone.Smoke.smoke1.Enabled = false
    clone.Smoke.smoke2.Enabled = false
    wait(1)
    clone2:Destroy()
    wait(1)
    TweenService:Create(clone, v2, {
        Size = Vector3.new(0, 0, 0)
    }):Play()
    wait(1)
end

function self._Init(_) -- line: 100
end

return self
end)(SCF_module("Orbital Strike"))

SCF_Finishers["Paparazzi Flash"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Particles:Clone()

    clone.CFrame = RootPart.CFrame
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = RootPart
    WeldConstraint.Part1 = clone
    WeldConstraint.Parent = clone
    p1:CreateSound("rbxassetid://101557890598386", 1 + 0.5 * math.random(), 0.95 + 0.1 * math.random(), nil, true, 10)
    p1:CreateSound("rbxassetid://124233252129930", 1 + 0.5 * math.random(), 0.95 + 0.1 * math.random(), nil, true, 10)
    wait(6.5)

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") then
            descendant.Enabled = false
        end
    end
end

function self._Init(_) -- line: 51
end

return self
end)(SCF_module("Paparazzi Flash"))

SCF_Finishers["Petrify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2) -- line: 25
    -- upvalues: Utility (copy)
    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.Color = Color3.fromRGB(163, 162, 165)
            v4.Material = Enum.Material.Slate
            v4.MaterialVariant = ""

            if v4:IsA("MeshPart") then
                v4.TextureID = ""
            end
        elseif v4:IsA("ParticleEmitter")
            or v4:IsA("Beam")
            or v4:IsA("Trail")
            or v4:IsA("Texture")
            or v4:IsA("Decal")
            or v4:IsA("Clothing")
            or v4:IsA("ShirtGraphic") then
            v4:Destroy()
        end
    end

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
        table.insert(p2._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p2:CreateSound("rbxassetid://113140086283098", 1.25, 0.9 + 0.2 * math.random(), nil, true, 10)
    p2:CreateSound("rbxassetid://120323428371971", 1, 0.9 + 0.2 * math.random(), nil, true, 10)
end

function self._Init(_) -- line: 58
end

return self
end)(SCF_module("Petrify"))

SCF_Finishers["Pixel Coins"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    p1:_AnchorModel(0)
end

function self.PlayClient(p2) -- line: 24
    local Position = (p2._is_humanoid and p2._subject.RootPart or p2._subject).Position
    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject
    local ParentParent = Parent.Parent

    p2:CreateSound("rbxassetid://111721022295307", 1.25, 0.95 + 0.1 * math.random(), Position, true, 10)

    for _ = 1, 6 do
        Parent.Parent = ParentParent
        wait(0.07)
        Parent.Parent = nil
        wait(0.07)
    end

    p2:CreateSound("rbxassetid://122871435090543", 1.5, 0.9 + 0.2 * math.random(), Position, true, 10)
    p2:CreateSound("rbxassetid://11188024605", 1, 0.9 + 0.2 * math.random(), Position, true, 10)

    local clone = script.Model:Clone()

    clone:PivotTo(CFrame.new(Position) * CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0))
    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
end

function self._Init(_) -- line: 66
end

return self
end)(SCF_module("Pixel Coins"))

SCF_Finishers["Plushify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    if p1._is_humanoid then
        p1._subject.Parent:ScaleTo(p1._subject.Parent:GetScale() * 0.75)

        local v4 = p1._is_humanoid and p1._subject.Parent:FindFirstChild("Head")

        if v4 then
            v4.Size *= 2

            for _, child in pairs(v4.Parent:GetChildren()) do
                if child:IsA("Accessory") then
                    for _, child in pairs(child:GetChildren()) do
                        if child:IsA("BasePart") then
                            child.Size *= 2
                        end
                    end
                end
            end
        end
    end
end

function self.PlayClient(p2, ...) -- line: 55
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)
    p2:CreateSound("rbxassetid://83739663458999", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 64
end

return self
end)(SCF_module("Plushify"))

SCF_Finishers["Poof"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 21
    -- upvalues: Utility (copy)
    p1:_HideBody()

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    if not RootPart then
        return
    end

    local clone = script.Particles.Attachment:Clone()

    clone.Parent = RootPart
    table.insert(p1._destroy_these, clone)
    Utility:PlayParticles(clone)
    p1:CreateSound("rbxassetid://130069209812509", 1, 1 + 0.1 * math.random(), nil, true, 5)
    p1:CreateSound("rbxassetid://82341777410026", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
    p1:CreateSound("rbxassetid://74282442822962", 1, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 44
end

return self
end)(SCF_module("Poof"))

SCF_Finishers["RIP"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 24
    -- upvalues: RunService (copy), Players (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local v5 = p1._is_humanoid and Players:GetPlayerFromCharacter(p1._subject.Parent)
    local DisplayName = v5 and v5.DisplayName or ""
    local clone = script.Model:Clone()

    clone.Tomb.Part.Front.Player.Text = DisplayName
    clone.Tomb.Part.Back.Player.Text = DisplayName
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 37
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4 + Vector3.new(0, 2.25, 0))
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p1:CreateSound("rbxassetid://85156927480464", 1.5, 0.75, nil, true, 5)
        wait(0.7)

        for _, descendant in pairs((p1._is_humanoid and p1._subject.Parent or p1._subject):GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Transparency = 1
            elseif descendant:IsA("ParticleEmitter") then
                descendant:Destroy()
            elseif descendant:IsA("Beam") then
                descendant:Destroy()
            elseif descendant:IsA("Trail") then
                descendant:Destroy()
            elseif descendant:IsA("Decal") then
                descendant:Destroy()
            end
        end

        p1:CreateSound("rbxassetid://112796414625817", 2, 0.75, nil, true, 5)
        wait(9)
        p1:CreateSound("rbxassetid://125843357117650", 2, 0.75, nil, true, 5)

        if result.IsPlaying then
            result.Stopped:Wait()
        end

        clone:Destroy()
        wait(3)
    end

    connection:Disconnect()
end

function self._Init(_) -- line: 82
end

return self
end)(SCF_module("RIP"))

SCF_Finishers["Rainbow Barf"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 25
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local BodyVelocity = Instance.new("BodyVelocity")

    BodyVelocity.MaxForce = Vector3.new(1E+06, 1E+06, 1E+06)
    BodyVelocity.Velocity = (CFrame.new(Vector3.new(0, 0, 0), (Vector3.new(0, 1, 0))) * CFrame.Angles(0, 0, math.random() * 3.141592653589793 * 2) * CFrame.Angles(0, 0.7853981633974483 * (math.random() - 0.5), 0)).LookVector * 100
    BodyVelocity.Parent = RootPart
    BetterDebris:AddItem(BodyVelocity, 0.25)
end

function self.PlayClient(p2, ...) -- line: 37
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local Head = p2._is_humanoid and p2._subject.Parent.Head or p2._subject
    local clone = script.Particles:Clone()

    clone.CollisionGroup = "IgnorePlayers"
    clone.CFrame = CFrame.new(RootPart.Position) * CFrame.Angles(-1.5707963267948966, 0, 0) - Vector3.new(0, 3, 0)
    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    local _CFrame
    local n1 = 0
    local v4 = tick()
    local connection = RunService.RenderStepped:Connect(function(p3) -- line: 53
        -- upvalues: Head (copy), clone (copy), _CFrame (ref), n1 (ref), v4 (copy)
        n1 += p3
        clone.Finish.Puddle.Size = NumberSequence.new(n1 * 5 + 1)

        if not _CFrame then
            clone.Start.WorldCFrame = Head.CFrame

            return
        end

        local v5 = tick() - v4 - 0.5
        local v7 = _CFrame.Position + (clone.Finish.WorldPosition - _CFrame.Position).Unit * math.clamp(v5 * 64, 0, (clone.Finish.WorldPosition - _CFrame.Position).Magnitude)

        clone.Start.WorldCFrame = CFrame.new(v7) * _CFrame.Rotation
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://93843878451088", 1.5, 1, nil, true, 5)
    p2:CreateSound("rbxassetid://108905869931161", 2, 1, nil, true, 5)
    wait(0.5)
    _CFrame = Head.CFrame
    wait((_CFrame.Position - clone.Finish.WorldPosition).Magnitude / 64)
    connection:Disconnect()

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") then
            descendant.Enabled = descendant.Name == "Puddle"
        end
    end

    wait(2)
    clone.Finish.Puddle.Enabled = false
    wait(3)
end

function self._Init(_) -- line: 98
end

return self
end)(SCF_module("Rainbow Barf"))

SCF_Finishers["Reaper"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

game:GetService("Players")

local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 24
    -- upvalues: Ragdoll (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true
    wait(0.9)
    RootPart.Anchored = false

    local v4 = p1._is_humanoid and p1._subject.Parent:FindFirstChild("Waist", true)

    if v4 then
        v4:Destroy()
    end

    Ragdoll.PlayServer(p1, ...)

    local v5 = p1._is_humanoid and p1._subject.Parent:FindFirstChild("UpperTorso")

    if not v5 then
        return
    end

    v5.Velocity = (Random.new():NextUnitVector() * Vector3.new(1, 0, 1) + Vector3.new(0, math.random(), 0)) * (50 + 150 * math.random())
end

function self.PlayClient(p2) -- line: 48
    -- upvalues: RunService (copy), Utility (copy)
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v8 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)

    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://4769412289"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
            result:AdjustSpeed(0.16666666666666666)
        end
    end

    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 68
        -- upvalues: RootPart (copy), v8 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v8)
    end)

    table.insert(p2._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p2:CreateSound("rbxassetid://85156927480464", 2, 1, nil, true, 5)
        wait(0.7)
        p2:CreateSound("rbxassetid://14111617408", 2, 1, nil, true, 5)
        p2:CreateSound("rbxassetid://14111617269", 1.5, 1, nil, true, 5)
        wait(0.2)
        Utility:PlayParticles(clone.HumanoidRootPart.Particles)

        if result.IsPlaying then
            result.Stopped:Wait()
        end

        clone:Destroy()
        wait(3)
    end

    connection:Disconnect()
end

function self._Init(_) -- line: 106
end

return self
end)(SCF_module("Reaper"))

SCF_Finishers["Rising Star"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Finisher = SCF_Finisher
local Utility = SCF_Utility
local Spring = SCF_Spring
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 25
    -- upvalues: RunService (copy), Players (copy), Utility (copy), Spring (copy)
    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            v4.LocalTransparencyModifier = 1
        elseif v4:IsA("Decal")
            or v4:IsA("Texture")
            or v4:IsA("Beam")
            or v4:IsA("ParticleEmitter")
            or v4:IsA("Trail")
            or v4:IsA("SurfaceAppearance") then
            v4:Destroy()
        end
    end

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v5 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local v6 = p1._is_humanoid and Players:GetPlayerFromCharacter(p1._subject.Parent)
    local clone = script.Model:Clone()

    clone.Extra.Screen.SurfaceGui.TextLabel.Text = v6 and v6.DisplayName or "RIP"
    clone.Parent = p1._subject
    Utility:PlayParticles(clone.Extra.Particles)

    local v7 = p1:_GetObjects(true)
    local v8 = Spring.new(RootPart.Position, 1, 2)
    local connection = RunService.RenderStepped:Connect(function() -- line: 47
        -- upvalues: p1 (copy), RootPart (copy), v5 (copy), clone (copy), v7 (copy), v8 (copy)
        v8.Target = p1:_GetGroundPosition(RootPart.Position, v7)
        clone:PivotTo(CFrame.new(v8.Value.X, v8.Target.Y, v8.Value.Z) * v5)
    end)

    table.insert(p1._connections, connection)
    p1:CreateSound("rbxassetid://123329322643049", 1, 0.95 + 0.1 * math.random(), RootPart, true, 10)
    wait(3)
    connection:Disconnect()
    wait(7)
end

function self._Init(_) -- line: 67
end

return self
end)(SCF_module("Rising Star"))

SCF_Finishers["Roadrunner"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: RunService (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true
    wait(2.55)

    local v4 = p1:_GetObjects(true)
    local v5 = p1:_GetGroundPosition(RootPart.Position, v4)
    local _CFrame = RootPart.CFrame
    local v6 = CFrame.new(v5 + Vector3.new(0, -16, 0)) * _CFrame.Rotation
    local v7 = tick()

    while tick() < v7 + 0.25 do
        RootPart.CFrame = _CFrame:Lerp(v6, math.clamp((tick() - v7) / 0.25, 0, 1) ^ 2)
        RunService.Heartbeat:Wait()
    end

    wait(0.25)
    RootPart.Anchored = false
    p1:_Ragdoll()
    p1:_AnchorModel()
    wait(0.5)
end

function self.PlayClient(p2) -- line: 58
    -- upvalues: RunService (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://82538222745985"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end

    local clone = script.Hole:Clone()

    clone.Parent = workspace
    table.insert(p2._destroy_these, clone)

    local v9 = p2:_GetObjects(true)

    table.insert(v9, clone)
    p2:CreateSound("rbxassetid://93213527475361", 1, 1, nil, true, 5)
    p2:_InternalThread(task.defer, function() -- line: 80
        -- upvalues: p2 (copy)
        wait(2.4499999999999997)
        p2:CreateSound("rbxassetid://128064423147007", 1, 0.875, nil, true, 5)
        wait(0.6)
        p2:CreateSound("rbxassetid://128064423147007", 0.375, 1.5, nil, true, 5)
    end)

    local Position = (p2._is_humanoid and p2._subject.RootPart or p2._subject).Position
    local v10 = tick()

    while tick() < v10 + 2.55 + 0.25 + 0.5 do
        local v11 = if tick() < v10 + 2.55 + 0.25 then math.clamp((tick() - v10) / 2.55, 0, 1) else math.clamp((tick() - v10 - 2.55 - 0.25) / 0.5, 0, 1)
        local v14

        if tick() < v10 + 2.55 + 0.25 then
            local v15 = v11 < 0.5
            local v16 = if v15 then v11 ^ 5 * 16 else nil

            if not v15 or not v16 then
                v14 = 1 - (v11 * -2 + 2) ^ 5 / 2
            else
                v14 = v16
            end
        else
            v14 = 1 - v11 ^ 5
        end

        clone.Size = (Vector3.new(0, 0, 0)):Lerp(Vector3.new(0.5, 12, 12), v14)
        clone.CFrame = CFrame.new(p2:_GetGroundPosition(Position, v9)) * CFrame.Angles(0, 0, 1.5707963267948966)
        RunService.RenderStepped:Wait()
    end

    clone:Destroy()
end

function self._Init(_) -- line: 108
end

return self
end)(SCF_module("Roadrunner"))

SCF_Finishers["Rush"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local CONSTANTS = SCF_CONSTANTS
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local v1 = CONSTANTS.IS_CLIENT and SCF_FighterController
local v2 = CONSTANTS.IS_CLIENT and SCF_CameraController
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: HttpService (copy), Ragdoll (copy), self (copy)
    local v5 = setmetatable(Ragdoll.new(...), self)

    v5._fov_offset_key = HttpService:GenerateGUID(false)
    v5:_Init()

    return v5
end

function self.PlayClient(p1, p2) -- line: 29
    -- upvalues: Lighting (copy), Ragdoll (copy), Utility (copy), v2 (copy), v1 (copy)
    Ragdoll.PlayClient(p1, p2)

    if not p2 then
        local Fighter = v1:GetFighter(p1._eliminator)

        if not Fighter or not Fighter:Get("IsSpectating") then
            return
        end
    end

    p1:CreateSound("rbxassetid://74603473314180", 1.25, 0.95 + 0.1 * math.random(), script, true, 10)

    local ColorCorrectionEffect = Instance.new("ColorCorrectionEffect")

    ColorCorrectionEffect.Parent = Lighting
    table.insert(p1._destroy_these, ColorCorrectionEffect)
    Utility:RenderstepForLoop(0, 100, 2, function(p3) -- line: 46
        -- upvalues: p1 (copy), ColorCorrectionEffect (copy), v2 (copy)
        if p1._destroyed then
            return true
        end

        local v6 = p3 / 100
        local v7 = 1 - (if v6 < 0.5 then 16 * v6 ^ 5 else 1 - (-2 * v6 + 2) ^ 5 / 2)

        ColorCorrectionEffect.Brightness = 0.25 * v7
        ColorCorrectionEffect.Contrast = 0.5 * v7
        ColorCorrectionEffect.Saturation = 1 * v7
        v2:SetExternalFOVOffset(p1._fov_offset_key, 10 * v7)
    end)
    ColorCorrectionEffect:Destroy()
    v2:SetExternalFOVOffset(p1._fov_offset_key, 0)
end

function self.Destroy(p4) -- line: 65
    -- upvalues: Ragdoll (copy), v2 (copy)
    if v2 then
        v2:SetExternalFOVOffset(p4._fov_offset_key, 0)
    end

    Ragdoll.Destroy(p4)
end

function self._Init(_) -- line: 77
end

return self
end)(SCF_module("Rush"))

SCF_Finishers["Sizzled"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Spring = SCF_Spring
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 22
    -- upvalues: RunService (copy), Ragdoll (copy), Spring (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Model:Clone()

    clone.Parent = p1._subject
    table.insert(p1._destroy_these, clone)

    local v4 = p1:_GetObjects(true)
    local v5 = Spring.new(RootPart.Position, 1, 2)
    local t2 = {}
    local v6 = tick()

    table.insert(p1._connections, RunService.RenderStepped:Connect(function() -- line: 36
        -- upvalues: p1 (copy), RootPart (copy), clone (copy), v4 (copy), v5 (copy), t2 (copy), v6 (copy)
        v5.Target = p1:_GetGroundPosition(RootPart.Position, v4) + Vector3.new(0, 0.01, 0)
        clone:PivotTo(CFrame.new(v5.Value.X, v5.Target.Y, v5.Value.Z))

        local v9 = math.clamp((tick() - v6) / 4, 0, 1)
        local v11 = math.clamp(v9 * 2, 0, 1)
        local v13 = math.clamp(v9 * 2 - 1, 0, 1)

        for _, v14 in pairs(p1:_GetObjects(true)) do
            if v14:IsA("BasePart") then
                t2[v14] = t2[v14] or v14.Color
                v14.Material = Enum.Material.Glass
                v14.MaterialVariant = ""
                v14.Color = t2[v14]:Lerp(Color3.fromRGB(143, 76, 42), v11):Lerp(Color3.fromRGB(61, 32, 18), v13)
            end
        end
    end))
    p1:CreateSound("rbxassetid://120630457366669", 1, 1 + 0.1 * math.random(), nil, true, 10)
    p1:CreateSound("rbxassetid://126523239993274", 0.75, 1 + 0.1 * math.random(), nil, true, 10)
end

function self._Init(_) -- line: 62
end

return self
end)(SCF_module("Sizzled"))

SCF_Finishers["Sleigh Away"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 20
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true

    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://4769412289"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
            result:AdjustSpeed(0.16666666666666666)
        end
    end

    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart
    table.insert(p1._destroy_these, Attachment)

    local clone = script.Model:Clone()

    clone:PivotTo(CFrame.new(RootPart.Position) * CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0))
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if not ok then
        return
    end

    result:Play(0)
    p1:CreateSound("rbxassetid://70986468462566", 1.5, 1 + 0.1 * math.random(), clone.HumanoidRootPart, true, 5)
    wait(0.3)

    local t2 = {}

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            t2[v4] = v4.CollisionGroup
            v4.CollisionGroup = "Noclip"
        end
    end

    RootPart.Anchored = false
    p1:_Ragdoll()

    local AlignPosition = Instance.new("AlignPosition")

    AlignPosition.RigidityEnabled = true
    AlignPosition.ApplyAtCenterOfMass = true
    AlignPosition.Attachment1 = clone.Broomm.Attachment
    AlignPosition.Attachment0 = Attachment
    AlignPosition.Parent = clone
    table.insert(p1._destroy_these, AlignPosition)
    wait(1.9)
    wait(0.75)
    AlignPosition:Destroy()
    p1:_AnchorModel()

    for v5, v6 in pairs(t2) do
        v5.CollisionGroup = v6
    end

    if result.IsPlaying then
        result.Stopped:Wait()
    end

    clone:Destroy()
    wait(3)
end

function self._Init(_) -- line: 102
end

return self
end)(SCF_module("Sleigh Away"))

SCF_Finishers["Snowballed"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local BetterDebris = SCF_BetterDebris
local Utility = SCF_Utility
local t1 = {
    50, 55, 57, 58, 62, 63, 75, 78,
    104, 107, 111, 115
}
local t2 = {
    "rbxassetid://11800684674",
    "rbxassetid://11800684590",
    "rbxassetid://11800684481"
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 27
    -- upvalues: RunService (copy), Ragdoll (copy), BetterDebris (copy), Utility (copy), t1 (copy), t2 (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    for _, child in pairs(clone.HumanoidRootPart.Attachment:GetChildren()) do
        if child:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(child, 1.5)
        end
    end

    local connection = RunService.RenderStepped:Connect(function() -- line: 43
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        result:AdjustSpeed(1)
        p1:_InternalThread(task.spawn, function() -- line: 55
            -- upvalues: p1 (copy), clone (copy), Utility (copy), t1 (copy), t2 (copy)
            local n1 = 0.08333333333333333

            for v5, v6 in pairs(t1) do
                n1 += wait((v6 - 1 * v5) / 60 / 1 - n1)
                clone.HumanoidRootPart.Attachment.Position = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
                Utility:PlayParticles(clone.HumanoidRootPart.Attachment)
                p1:CreateSound(t2[math.random(#t2)], 0.4 + 0.4 * (v5 / #t1), 0.9 + 0.2 * math.random(), nil, true, 5)
            end
        end)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Transparency = 1
        end
    end

    BetterDebris:AddItem(clone, 3)
    connection:Disconnect()
end

function self._Init(_) -- line: 85
end

return self
end)(SCF_module("Snowballed"))

SCF_Finishers["Snowmanify"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local v4 = p1._is_humanoid and p1._subject.Parent:FindFirstChild("Head")

    if not v4 then
        return
    end

    for _, v5 in pairs(p1:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Color = Color3.fromRGB(248, 248, 248)
            v5.Material = Enum.Material.SmoothPlastic
            v5.MaterialVariant = ""

            if v5:IsA("MeshPart") then
                v5.TextureID = ""
            end
        elseif v5:IsA("ParticleEmitter")
            or v5:IsA("Beam")
            or v5:IsA("Trail")
            or v5:IsA("Texture")
            or v5:IsA("Decal")
            or v5:IsA("Clothing")
            or v5:IsA("ShirtGraphic") then
            v5:Destroy()
        end
    end

    local clone = script.Model:Clone()

    clone.PrimaryPart = clone.Primary
    clone:PivotTo(v4.CFrame)
    clone.Parent = v4
    table.insert(p1._destroy_these, clone)

    local WeldConstraint = Instance.new("WeldConstraint")

    WeldConstraint.Part0 = v4
    WeldConstraint.Part1 = clone.Primary
    WeldConstraint.Parent = clone

    local clone2 = script.Particles.Attachment:Clone()

    clone2.Parent = v4
    table.insert(p1._destroy_these, clone2)
    Utility:PlayParticles(clone2)
    p1:CreateSound("rbxassetid://103150011493508", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 68
end

return self
end)(SCF_module("Snowmanify"))

SCF_Finishers["Spaghettified"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 26
    -- upvalues: TweenService (copy)
    if p1._is_humanoid then
        p1._subject.RootPart.Anchored = true
        p1._subject.RootPart.CFrame *= CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
        TweenService:Create(p1._subject.RootPart, TweenInfo.new(1.6, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            CFrame = p1._subject.RootPart.CFrame * CFrame.Angles(0, 3.141592653589793, 0) * CFrame.new(0, 0, -10)
        }):Play()

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://84375821263857"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(1.6)
        p1:_HideBody()
    end
end

function self.PlayClient(p2) -- line: 49
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://84375821263857"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 1.6)

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        p2:_InternalThread(task.spawn, function() -- line: 76
            -- upvalues: p2 (copy)
            p2:CreateSound("rbxassetid://86826830376840", 0.75, 1, nil, true, 5)
            wait(0.15)
            p2:CreateSound("rbxassetid://7127702569", 1, 1.2, nil, true, 5)
            wait(1.4500000000000002)
            p2:CreateSound("rbxassetid://7127702569", 1, 0.8, nil, true, 5)
        end)

        local connection = RunService.RenderStepped:Connect(function() -- line: 88
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end)

        table.insert(p2._connections, connection)
        wait(1.6)
        connection:Disconnect()
    end
end

function self._Init(_) -- line: 103
end

return self
end)(SCF_module("Spaghettified"))

SCF_Finishers["Spectralized"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 22
    -- upvalues: BetterDebris (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local BodyAngularVelocity = Instance.new("BodyAngularVelocity")

    BodyAngularVelocity.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
    BodyAngularVelocity.AngularVelocity = Random.new():NextUnitVector() * 10
    BodyAngularVelocity.Parent = RootPart
    BetterDebris:AddItem(BodyAngularVelocity, 3)

    for _, v4 in pairs(p1:_GetObjects()) do
        if v4:IsA("BasePart") then
            local BodyVelocity = Instance.new("BodyVelocity")

            BodyVelocity.MaxForce = Vector3.new(1, 1, 1) * (v4 == RootPart and 10000 or 500)
            BodyVelocity.Velocity = Vector3.new(0, 2, 0)
            BodyVelocity.Parent = v4
            BetterDebris:AddItem(BodyVelocity, 3)
        end
    end
end

function self.PlayClient(p2, ...) -- line: 44
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p2, ...)
    p2:CreateSound("rbxassetid://115639979533179", 1, 1 + 0.1 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://70584026980041", 1.5, 1 + 0.1 * math.random(), nil, true, 5)

    for _, v5 in pairs(p2:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Color = Color3.fromRGB(11, 91, 43)
            v5.Material = Enum.Material.SmoothPlastic
            v5.MaterialVariant = ""

            if v5:IsA("MeshPart") then
                v5.TextureID = ""
            end
        elseif v5:IsA("ParticleEmitter")
            or v5:IsA("Beam")
            or v5:IsA("Trail")
            or v5:IsA("Texture")
            or v5:IsA("Decal")
            or v5:IsA("Clothing")
            or v5:IsA("ShirtGraphic") then
            v5:Destroy()
        end
    end

    local clone = script.Particles.Attachment:Clone()

    clone.Parent = p2._is_humanoid and p2._subject.RootPart or p2._subject
    table.insert(p2._destroy_these, clone)
    Utility:PlayParticles(clone)
    Utility:RenderstepForLoop(0, 100, 0.5, function(p3) -- line: 70
        -- upvalues: p2 (copy)
        local v6 = 1 - (1 - p3 / 100) ^ 3

        for _, v7 in pairs(p2:_GetObjects(true)) do
            if v7:IsA("BasePart") then
                v7.LocalTransparencyModifier = v6
            end
        end
    end)
end

function self._Init(_) -- line: 85
end

return self
end)(SCF_module("Spectralized"))

SCF_Finishers["Splatter"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local t1 = {
    Color3.fromRGB(255, 50, 50),
    Color3.fromRGB(255, 127, 0),
    Color3.fromRGB(255, 215, 0),
    Color3.fromRGB(100, 255, 50),
    Color3.fromRGB(0, 190, 255),
    Color3.fromRGB(122, 56, 255)
}
local t2 = {
    "rbxassetid://14796313307",
    "rbxassetid://14796313578"
}
local t3 = {
    "rbxassetid://14796313153",
    "rbxassetid://14796313025"
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 25
    -- upvalues: Ragdoll (copy), Utility (copy), t1 (copy), t2 (copy), t3 (copy)
    Ragdoll.PlayClient(p1, ...)

    local v4 = t1[math.random(#t1)]:ToHSV()

    for _, v5 in pairs(p1:_GetObjects(true)) do
        if v5:IsA("BasePart") then
            v5.Color = Color3.fromHSV((v4 + 0.1 * (math.random() - 0.5)) % 1, 1, 1)

            local t5 = {}

            for _, child in pairs(script.Particles:GetChildren()) do
                local clone = child:Clone()

                clone.Color = ColorSequence.new(v5.Color)
                clone.Parent = v5
                table.insert(p1._destroy_these, clone)
                table.insert(t5, clone)
            end

            Utility:PlayParticles(t5)
            p1:CreateSound(t2[math.random(#t2)], 1, 1 + 0.2 * math.random(), nil, true, 5)
            p1:CreateSound(t3[math.random(#t3)], 1, 1 + 0.2 * math.random(), nil, true, 5)
            wait(0.025 + 0.05 * math.random())
        end
    end
end

function self._Init(_) -- line: 60
end

return self
end)(SCF_module("Splatter"))

SCF_Finishers["Spooky Confetti"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)

    local t2 = {}

    for _, child in pairs(script.Particles:GetChildren()) do
        local clone = child:Clone()

        clone.Parent = p1._is_humanoid and p1._subject.RootPart or p1._subject
        table.insert(p1._destroy_these, clone)
        table.insert(t2, clone)
    end

    Utility:PlayParticles(t2)
    p1:CreateSound("rbxassetid://97884024654711", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 42
end

return self
end)(SCF_module("Spooky Confetti"))

SCF_Finishers["Spotlight"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 23
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 33
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)

        local Beam, SpotLight = clone.StageLight.Here.Beam, clone.StageLight.Here.SpotLight

        p1:_InternalThread(task.spawn, function() -- line: 47
            -- upvalues: p1 (copy), RootPart (copy), Beam (copy), SpotLight (copy)
            Beam.Enabled = false
            SpotLight.Enabled = false
            wait(1.25)
            Beam.Enabled = true
            SpotLight.Enabled = true
            p1:CreateSound("rbxassetid://110123816156526", 1.25, 0.95 + 0.1 * math.random(), RootPart, true, 10)
        end)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
    connection:Disconnect()
end

function self._Init(_) -- line: 72
end

return self
end)(SCF_module("Spotlight"))

SCF_Finishers["Squawk"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1) -- line: 21
    -- upvalues: Utility (copy)
    p1:_HideBody()

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Particles:Clone()

    clone.CFrame = RootPart.CFrame
    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)
    Utility:PlayParticles(clone)
    p1:CreateSound("rbxassetid://91581971640099", 1, 1, nil, true, 5)
    p1:CreateSound("rbxassetid://90656022565955", 1.5, 1, nil, true, 5)
    p1:CreateSound("rbxassetid://108364426842582", 1.5, 1, nil, true, 5)
    wait(3)
end

function self._Init(_) -- line: 44
end

return self
end)(SCF_module("Squawk"))

SCF_Finishers["Standing Ovation"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 23
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    local connection = RunService.RenderStepped:Connect(function() -- line: 33
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        p1:_InternalThread(task.spawn, function() -- line: 44
            -- upvalues: p1 (copy), RootPart (copy)
            p1:CreateSound("rbxassetid://110123816156526", 1.25, 0.95 + 0.1 * math.random(), RootPart, true, 10)
            p1:CreateSound("rbxassetid://138871941931946", 1, 0.95 + 0.1 * math.random(), nil, true, 5)
        end)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    clone:Destroy()
    connection:Disconnect()
end

function self._Init(_) -- line: 62
end

return self
end)(SCF_module("Standing Ovation"))

SCF_Finishers["Sun Rays"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local clone = script.Model:Clone()

    clone.Parent = RootPart
    table.insert(p1._destroy_these, clone)

    local t2 = {
        clone.heavenRays.dots1,
        clone.heavenRays.Enabled.rays1,
        clone.heavenRays.Enabled.rays2,
        clone.heavenRays.Enabled.rays3
    }
    local v4 = tick()

    table.insert(p1._connections, RunService.RenderStepped:Connect(function() -- line: 33
        -- upvalues: RootPart (copy), clone (copy), t2 (copy), v4 (copy)
        clone:PivotTo(CFrame.new(RootPart.Position))

        for _, v6 in pairs(t2) do
            v6.LocalTransparencyModifier = 1 - math.clamp((tick() - v4) / 2, 0, 1) ^ 3
        end
    end))
    p1:CreateSound("rbxassetid://122372195490308", 1.25, 0.95 + 0.1 * math.random(), RootPart, true, 10)
end

function self._Init(_) -- line: 50
end

return self
end)(SCF_module("Sun Rays"))

SCF_Finishers["Swept Away"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 25
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayServer(p1, ...)
    wait(0.5)
    Utility:Knockback(p1._is_humanoid and p1._subject.RootPart or p1._subject, (p1:_GetKnockbackDirection() + Vector3.new(0, 0.25, 0)).Unit * 75)
end

function self.PlayClient(p2, ...) -- line: 36
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local v5 = p2:_GetGroundPosition(RootPart.Position, p2:_GetObjects(true))
    local v6 = p2:CreateSound("rbxassetid://137714378265704", 1, 1, RootPart, true)

    if v6 then
        v6.Looped = true
    end

    local clone = script.Model:Clone()

    clone.Parent = p2._subject
    table.insert(p2._destroy_these, clone)

    local t2 = {}

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            table.insert(t2, descendant)
        elseif descendant:IsA("ParticleEmitter") then
            table.insert(t2, descendant)
        elseif descendant:IsA("Beam") then
            table.insert(t2, descendant)
        end
    end

    local Position
    local v7 = p2:_GetKnockbackDirection()
    local v8 = tick()
    local connection = RunService.RenderStepped:Connect(function() -- line: 64
        -- upvalues: RootPart (copy), v5 (copy), v6 (copy), clone (copy), t2 (copy), Position (ref), v7 (copy), v8 (copy)
        local v10 = math.clamp((tick() - v8) / 1.5, 0, 1)
        local v12 = (1 - math.sin(3.141592653589793 * v10)) ^ 10

        if not Position or v10 < 0.4 then
            Position = RootPart.Position
        end

        clone:PivotTo(CFrame.new(Position.X, v5.Y, Position.Z) * CFrame.new(Vector3.new(0, 0, 0), -v7).Rotation * CFrame.new(0, 0, v10 * 64 + -32) * CFrame.Angles(0, -1.5707963267948966, 0))

        for _, v13 in pairs(t2) do
            v13.LocalTransparencyModifier = v12
        end

        if v6 then
            v6.Volume = 1 - v12
        end
    end)

    table.insert(p2._connections, connection)
    wait(0.75)
    p2:CreateSound("rbxassetid://108806529299457", 1, 1.25 + 0.25 * math.random(), RootPart, true)
    wait(0.75)
    connection:Disconnect()
    clone:Destroy()
end

function self._GetKnockbackDirection(p3) -- line: 99
    return (Random.new(p3._serial and p3._serial.Seed or p3._seed):NextUnitVector() * Vector3.new(1, 0, 1)).Unit
end

function self._Init(_) -- line: 103
end

return self
end)(SCF_module("Swept Away"))

SCF_Finishers["Those Who Know"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 21
    p1:_AnchorModel(0)
end

function self.PlayClient(p2) -- line: 25
    -- upvalues: RunService (copy)
    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            local v5, _, v6 = v4.Color:ToHSV()

            v4.Color = Color3.fromHSV(v5, 0, v6 * 0.5)
        elseif v4:IsA("ParticleEmitter") then
            v4:Destroy()
        elseif v4:IsA("Beam") then
            v4:Destroy()
        elseif v4:IsA("Trail") then
            v4:Destroy()
        end
    end

    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject
    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local clone = script.Skull:Clone()

    clone.Parent = RootPart
    table.insert(p2._destroy_these, clone)
    p2:CreateSound("rbxassetid://117434088219830", 0.75, 1 + 0.1 * math.random(), nil, true, 5)

    local Pivot = Parent:GetPivot()

    table.insert(p2._connections, RunService.RenderStepped:Connect(function(_) -- line: 46
        -- upvalues: Parent (copy), clone (copy), Pivot (copy)
        local v11 = Pivot + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.1

        Parent:PivotTo(v11)
        clone.CFrame = v11 + CFrame.new(workspace.CurrentCamera.CFrame.Position, v11.Position).LookVector * -math.min(3, (workspace.CurrentCamera.CFrame.Position - v11.Position).Magnitude * 0.5)
    end))
end

function self._Init(_) -- line: 58
end

return self
end)(SCF_module("Those Who Know"))

SCF_Finishers["Toot"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayClient(p1, ...)
    wait(0.75)

    local clone = script.Particles.Attachment:Clone()

    clone.Parent = p1._is_humanoid and p1._subject.Parent.LowerTorso or p1._subject
    table.insert(p1._destroy_these, clone)
    Utility:PlayParticles(clone)
    p1:CreateSound("rbxassetid://16924073325", 1, 1 + 0.2 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 39
end

return self
end)(SCF_module("Toot"))

SCF_Finishers["Tough Crowd"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local BetterDebris = SCF_BetterDebris
local Utility = SCF_Utility
local t1 = {
    38, 93, 113, 125, 130, 139, 150
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 26
    -- upvalues: RunService (copy), Ragdoll (copy), BetterDebris (copy), Utility (copy), t1 (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    for _, child in pairs(clone.HumanoidRootPart.Attachment:GetChildren()) do
        if child:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(child, 2)
        end
    end

    local connection = RunService.RenderStepped:Connect(function() -- line: 42
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)
    p1:CreateSound("rbxassetid://99054783153991", 1, 1 + 0.05 * math.random(), nil, true, 5)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        result:AdjustSpeed(1.5)
        p1:_InternalThread(task.spawn, function() -- line: 56
            -- upvalues: p1 (copy), clone (copy), Utility (copy), t1 (copy)
            local n1 = 0

            for v5, v6 in pairs(t1) do
                n1 += wait((v6 - 1 * v5) / 60 / 1.5 - n1)
                clone.HumanoidRootPart.Attachment.Position = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
                Utility:PlayParticles(clone.HumanoidRootPart.Attachment)
                p1:CreateSound("rbxassetid://11170608962", 0.75, 1 + 0.125 * v5, nil, true, 5)
                p1:CreateSound("rbxassetid://14796313153", 1, 1 + 0.125 * v5, nil, true, 5)
            end
        end)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Transparency = 1
        end
    end

    BetterDebris:AddItem(clone, 3)
    connection:Disconnect()
end

function self._Init(_) -- line: 87
end

return self
end)(SCF_module("Tough Crowd"))

SCF_Finishers["Tremble"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 10
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 22
    p1:_AnchorModel(0)
end

function self.PlayClient(p2, ...) -- line: 26
    -- upvalues: RunService (copy)
    local t2 = {}

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            t2[v4] = v4.CFrame
        end
    end

    table.insert(p2._connections, RunService.RenderStepped:Connect(function(_) -- line: 35
        -- upvalues: t2 (copy)
        for v6, v7 in pairs(t2) do
            v6.CFrame = v7 + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.2
        end
    end))
    p2:CreateSound("rbxassetid://82637145735352", 1, 1 + 0.1 * math.random(), nil, true)
end

function self._Init(_) -- line: 48
end

return self
end)(SCF_module("Tremble"))

SCF_Finishers["Tumbleweed"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 16
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 28
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    p1:CreateSound("rbxassetid://125154957015218", 0.5, 0.975 + 0.05 * math.random(), nil, true, 20)

    local function spawn_tumbleweed(p2) -- line: 35
        -- upvalues: p1 (copy), RootPart (copy), RunService (copy)
        local clone = script.Tumbleweed:Clone()

        clone.PrimaryPart = clone.Primary
        clone.Parent = workspace
        table.insert(p1._destroy_these, clone)

        local v4 = p2 + Vector3.new(0, 1, 0) * clone.PrimaryPart.Size.Y / 2
        local v6 = CFrame.new(v4 * Vector3.new(1, 0, 1), RootPart.Position * Vector3.new(1, 0, 1)).RightVector * math.sign(math.random() - 0.5)
        local v7 = v4 - v6 * 20 / 2
        local v8 = v4 + v6 * 20 / 2
        local v9 = CFrame.identity
        local v10 = Random.new():NextUnitVector() * 0.08726646259971647 * 60
        local v11 = tick()
        local v12 = tick() + 3

        while not p1._destroyed and tick() < v12 do
            local v14 = math.clamp((tick() - v11) / 3, 0, 1)
            local v17 = math.abs((math.sin(12.566370614359172 * v14)))
            local v18 = v7:Lerp(v8, v14) + Vector3.new(0, 1, 0) * v17 * 3
            local v21 = math.abs(math.sin(3.141592653589793 * (v14 - 0.5)) ^ 10)

            clone:PivotTo(CFrame.new(v18) * v9)

            for _, child in pairs(clone:GetChildren()) do
                if child:IsA("BasePart") then
                    child.LocalTransparencyModifier = v21
                end
            end

            local v22 = RunService.RenderStepped:Wait()

            v9 *= CFrame.Angles(v10.X * v22, v10.Y * v22, v10.Z * v22)
        end

        clone:Destroy()
    end

    for _ = 1, 15 do
        local v23 = math.random() * 3.141592653589793 * 2
        local v27 = p1:_GetGroundPosition(RootPart.Position) + Vector3.new(math.cos(v23), 0, (math.sin(v23))) * (0.25 + 3 * math.random())

        p1:_InternalThread(task.spawn, spawn_tumbleweed, v27)
        wait(0.25)
    end

    wait(3)
end

function self._Init(_) -- line: 88
end

return self
end)(SCF_module("Tumbleweed"))

SCF_Finishers["Very Tragic Banana Peel Accident"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 12
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 24
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://89773418199914"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        local RootPart = p1._subject.RootPart
        local BodyVelocity = Instance.new("BodyVelocity")

        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        BodyVelocity.MaxForce = Vector3.new(10000, 10000, 10000)
        BodyVelocity.Parent = RootPart
        table.insert(p1._destroy_these, BodyVelocity)
        BetterDebris:AddItem(BodyVelocity, 0.3)

        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 0.3)
        wait(0.3)
        BodyGyro:Destroy()
        BodyVelocity:Destroy()
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 63
    if p2._is_humanoid then
        local clone = script.Peel:Clone()

        clone.MeshPart1.CollisionGroup = "IgnoreEntities"
        clone.MeshPart2.CollisionGroup = "IgnoreEntities"
        clone.MeshPart3.CollisionGroup = "IgnoreEntities"
        clone.Primary.CollisionGroup = "IgnoreEntities"
        clone.Parent = workspace
        clone:PivotTo(p2._subject.RootPart.CFrame * CFrame.new(-0.5, -2.5, -1))
        table.insert(p2._destroy_these, clone)
        p2:CreateSound("rbxassetid://8845788882", 2, 1, nil, true, 5)
        wait(0.075)
        clone.PrimaryPart.Anchored = false
        clone.PrimaryPart.Velocity = ((CFrame.new(p2._subject.RootPart.Position, clone.PrimaryPart.Position).LookVector * Vector3.new(1, 0, 1)).Unit + Vector3.new(0, 2, 0)) * 20
        clone.PrimaryPart.RotVelocity = Random.new():NextUnitVector() * (15 + 60 * math.random())
    end
end

function self._Init(_) -- line: 90
end

return self
end)(SCF_module("Very Tragic Banana Peel Accident"))

SCF_Finishers["Warp Sickness"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 23
    p1:_AnchorModel(0)
    wait(1)
    p1:_AnchorModel(0, false)
    p1:_Ragdoll()
    p1:_AnchorModel()
end

function self.PlayClient(p2, ...) -- line: 31
    -- upvalues: RunService (copy)
    local t2 = {}

    for _, v4 in pairs(p2:_GetObjects(true)) do
        if v4:IsA("BasePart") and v4.Transparency < 0.99 then
            t2[v4] = v4.CFrame

            if v4.Name == "Head" then
                v4.Transparency = 1
            else
                v4:SetAttribute("WrapGroup", 1)
                v4:SetAttribute("IgnoreObject", true)
                v4:AddTag("Wrappable")
            end
        elseif v4:IsA("Texture") or v4:IsA("Decal") then
            v4:Destroy()
        end
    end

    local Parent = p2._is_humanoid and p2._subject.Parent or p2._subject

    Parent:SetAttribute("WrapName", "Encroached")
    Parent:AddTag("WrapThis")

    local v5 = tick()
    local connection = RunService.RenderStepped:Connect(function(_) -- line: 57
        -- upvalues: t2 (copy), v5 (copy)
        local v6 = 5 * (1 - (tick() - v5) / 1) ^ 4

        for v7, v8 in pairs(t2) do
            v7.CFrame = v8 + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * v6
        end
    end)

    table.insert(p2._connections, connection)
    p2:CreateSound("rbxassetid://118282338053058", 1.75, 1 + 0.1 * math.random(), nil, true, 5)
    wait(1)
    connection:Disconnect()

    for v12, v13 in pairs(t2) do
        v12.CFrame = v13
    end

    p2:_AnchorModel(0, false)
end

function self._Init(_) -- line: 85
end

return self
end)(SCF_module("Warp Sickness"))

SCF_Finishers["Warped Away"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Finisher = SCF_Finisher
local self = setmetatable({}, Finisher)

self.__index = self

function self.new(...) -- line: 13
    -- upvalues: Finisher (copy), self (copy)
    local v3 = setmetatable(Finisher.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 25
    if p1._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://78200878063567"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(2.2)
        p1:_HideBody()
    end
end

function self.PlayClient(p2) -- line: 44
    -- upvalues: RunService (copy), BetterDebris (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://78200878063567"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone:PivotTo(p2._subject.RootPart.CFrame)
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2.2)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 59
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        wait(0.9)
        p2:CreateSound("rbxassetid://7127702569", 1, 1.2, nil, true, 5)
        wait(1.3)
        p2:CreateSound("rbxassetid://7127702569", 1, 0.8, nil, true, 5)
    end
end

function self._Init(_) -- line: 88
end

return self
end)(SCF_module("Warped Away"))

SCF_Finishers["Water Balloons"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local BetterDebris = SCF_BetterDebris
local Utility = SCF_Utility
local t1 = {
    50, 55, 57, 58, 62, 63, 75, 78,
    104, 107, 111, 115
}
local t2 = {
    "rbxassetid://122599219317279"
}
local t3 = {
    Color3.fromRGB(255, 0, 0),
    Color3.fromRGB(255, 255, 0),
    Color3.fromRGB(0, 255, 0),
    Color3.fromRGB(0, 0, 255)
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 16
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 28
    -- upvalues: RunService (copy), Ragdoll (copy), BetterDebris (copy), Utility (copy), t1 (copy), t2 (copy), t3 (copy)
    Ragdoll.PlayClient(p1, ...)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local v4 = CFrame.Angles(0, math.random() * 3.141592653589793 * 2, 0)
    local clone = script.Model:Clone()

    clone.Parent = workspace
    table.insert(p1._destroy_these, clone)

    for i = 1, 10 do
        clone["Snowball" .. i].Color = t3[math.random(#t3)]
    end

    for _, child in pairs(clone.HumanoidRootPart.Attachment:GetChildren()) do
        if child:IsA("ParticleEmitter") then
            Utility:ScaleParticleEmitter(child, 1.5)
        end
    end

    local connection = RunService.RenderStepped:Connect(function() -- line: 48
        -- upvalues: RootPart (copy), v4 (copy), clone (copy)
        clone:PivotTo(CFrame.new(RootPart.Position) * v4)
    end)

    table.insert(p1._connections, connection)

    local LoadAnimation = clone.AnimationController.LoadAnimation
    local AnimationController, Animation = clone.AnimationController, clone.Animation
    local ok, result = pcall(LoadAnimation, AnimationController, Animation)

    if ok then
        result:Play(0)
        result:AdjustSpeed(1)
        p1:_InternalThread(task.spawn, function() -- line: 60
            -- upvalues: p1 (copy), clone (copy), Utility (copy), t1 (copy), t2 (copy)
            local n1 = 0.08333333333333333

            for v5, v6 in pairs(t1) do
                n1 += wait((v6 - 1 * v5) / 60 / 1 - n1)
                clone.HumanoidRootPart.Attachment.Position = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5
                Utility:PlayParticles(clone.HumanoidRootPart.Attachment)
                p1:CreateSound(t2[math.random(#t2)], 0.4 + 0.4 * (v5 / #t1), 0.9 + 0.2 * math.random(), nil, true, 5)
            end
        end)

        if result.IsPlaying then
            result.Stopped:Wait()
        end
    end

    for _, descendant in pairs(clone:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Transparency = 1
        end
    end

    BetterDebris:AddItem(clone, 3)
    connection:Disconnect()
end

function self._Init(_) -- line: 90
end

return self
end)(SCF_module("Water Balloons"))

SCF_Finishers["Whack A Mole"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BetterDebris = SCF_BetterDebris
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 15
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1) -- line: 27
    -- upvalues: BetterDebris (copy)
    if p1._is_humanoid then
        local RootPart = p1._subject.RootPart

        for _, v4 in pairs(p1:_GetObjects(true)) do
            if v4:IsA("BasePart") and v4 ~= RootPart then
                v4.CollisionGroup = "Noclip"
            end
        end

        local BodyGyro = Instance.new("BodyGyro")

        BodyGyro.CFrame = CFrame.new(Vector3.new(0, 0, 0), RootPart.CFrame.LookVector * Vector3.new(1, 0, 1))
        BodyGyro.MaxTorque = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyGyro.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 2.85)

        local BodyVelocity = Instance.new("BodyVelocity")

        BodyVelocity.MaxForce = Vector3.new(1E+05, 1E+05, 1E+05)
        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        BodyVelocity.Parent = RootPart
        table.insert(p1._destroy_these, BodyGyro)
        BetterDebris:AddItem(BodyGyro, 2.85)

        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://96799926007713"

        local LoadAnimation = p1._subject.LoadAnimation
        local _subject = p1._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end

        wait(2.8)
        p1:_Ragdoll()
        p1:_AnchorModel()
    end
end

function self.PlayClient(p2) -- line: 69
    -- upvalues: RunService (copy), BetterDebris (copy), Utility (copy)
    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://96799926007713"

        local clone = script.Model:Clone()

        clone.PrimaryPart = clone.HumanoidRootPart
        clone.Parent = workspace
        table.insert(p2._destroy_these, clone)
        BetterDebris:AddItem(clone, 2.85)
        table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 83
            -- upvalues: p2 (copy), clone (copy)
            clone:PivotTo(p2._subject.RootPart.CFrame)
        end))

        for _, descendant in pairs(clone:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.CollisionGroup = "Noclip"
            end
        end

        local LoadAnimation = clone.AnimationController.LoadAnimation
        local AnimationController = clone.AnimationController
        local ok, result = pcall(LoadAnimation, AnimationController, Animation)

        if ok then
            result:Play(0)
        end

        wait(2)
        p2:CreateSound("rbxassetid://83406711884881", 1, 1 + 0.1 * math.random(), nil, true, 5)
        Utility:PlayParticles(clone.Hole)
    end
end

function self._Init(_) -- line: 109
end

return self
end)(SCF_module("Whack A Mole"))

SCF_Finishers["Whirlpool"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local Spring = SCF_Spring
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 11
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 23
    -- upvalues: RunService (copy), Ragdoll (copy)
    Ragdoll.PlayServer(p1, ...)
    p1:_AnchorModel(0, false)

    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject
    local RootPartPosition = RootPart.Position
    local BodyPosition = Instance.new("BodyPosition")

    BodyPosition.MaxForce = Vector3.new(0, 1E+05, 0)
    BodyPosition.Position = RootPartPosition
    BodyPosition.Parent = RootPart
    table.insert(p1._destroy_these, BodyPosition)

    local Attachment = Instance.new("Attachment")

    Attachment.Parent = RootPart
    table.insert(p1._destroy_these, Attachment)

    local VectorForce = Instance.new("VectorForce")

    VectorForce.RelativeTo = Enum.ActuatorRelativeTo.World
    VectorForce.Attachment0 = Attachment
    VectorForce.Parent = RootPart
    table.insert(p1._destroy_these, VectorForce)
    table.insert(p1._connections, RunService.Heartbeat:Connect(function() -- line: 46
        -- upvalues: RootPart (copy), RootPartPosition (copy), VectorForce (copy)
        local v5 = CFrame.new(RootPart.Position * Vector3.new(1, 0, 1), RootPartPosition * Vector3.new(1, 0, 1))

        if v5 ~= v5 then
            v5 = CFrame.new(Vector3.new(0, 0, 0), (Random.new():NextUnitVector() * Vector3.new(1, 0, 1)).Unit)
        end

        local v6 = (v5.RightVector * 0.15 + v5.LookVector) * 5000

        VectorForce.Force = v6.Unit * math.min(v6.Magnitude, 5000)
    end))
end

function self.PlayClient(p2, ...) -- line: 55
    -- upvalues: RunService (copy), Ragdoll (copy), Utility (copy), Spring (copy)
    Ragdoll.PlayClient(p2, ...)

    local RootPart = p2._is_humanoid and p2._subject.RootPart or p2._subject
    local RootPartPosition = RootPart.Position
    local clone = script.Model:Clone()

    clone.Parent = p2._subject
    table.insert(p2._destroy_these, clone)

    local v7 = p2:_GetObjects(true)
    local v8 = Spring.new(RootPart.Position, 1, 2)

    table.insert(p2._connections, RunService.RenderStepped:Connect(function() -- line: 68
        -- upvalues: p2 (copy), RootPartPosition (copy), clone (copy), v7 (copy), v8 (copy)
        v8.Target = p2:_GetGroundPosition(RootPartPosition, v7)
        clone:PivotTo(CFrame.new(v8.Value.X, v8.Target.Y, v8.Value.Z))
    end))
    p2:CreateSound("rbxassetid://115011821762260", 1.25, 1 + 0.1 * math.random(), nil, true, 5)
    p2:CreateSound("rbxassetid://138046245903208", 0.375, 1 + 0.1 * math.random(), nil, true, 5)
    wait(2)
    Utility:RenderstepForLoop(0, 100, 0.5, function(p3) -- line: 78
        -- upvalues: p2 (copy)
        local v10 = 1 - (1 - p3 / 100) ^ 3

        for _, v11 in pairs(p2:_GetObjects(true)) do
            if v11:IsA("BasePart") then
                v11.LocalTransparencyModifier = v10
            end
        end
    end)
end

function self._Init(_) -- line: 93
end

return self
end)(SCF_module("Whirlpool"))

SCF_Finishers["Wrapped"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 8
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayClient(p1, ...) -- line: 20
    -- upvalues: Ragdoll (copy)
    Ragdoll.PlayClient(p1, ...)

    for _, v4 in pairs(p1:_GetObjects(true)) do
        if v4:IsA("BasePart") then
            if v4.Name ~= "Head" and not (v4.Transparency >= 0.99) then
                local v5 = math.random() < 0.5

                v4.Color = v5 and Color3.fromRGB(247, 42, 55) or Color3.fromRGB(14, 150, 57)
                v4.Material = Enum.Material.SmoothPlastic
                v4.MaterialVariant = v5 and "WrappingPearlescent" or "WrappingPaper"

                for _, child in pairs(script.Textures:GetChildren()) do
                    child:Clone().Parent = v4
                end
            end
        elseif v4:IsA("ParticleEmitter") then
            v4:Destroy()
        elseif v4:IsA("Beam") then
            v4:Destroy()
        elseif v4:IsA("Trail") then
            v4:Destroy()
        end
    end

    p1:CreateSound("rbxassetid://74885181688460", 1.5, 1 + 0.1 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 50
end

return self
end)(SCF_module("Wrapped"))

SCF_Finishers["Yoink"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 9
    -- upvalues: Ragdoll (copy), self (copy)
    local v3 = setmetatable(Ragdoll.new(...), self)

    v3:_Init()

    return v3
end

function self.PlayServer(p1, ...) -- line: 21
    -- upvalues: Ragdoll (copy), Utility (copy)
    Ragdoll.PlayServer(p1, ...)
    Utility:Knockback(p1._is_humanoid and p1._subject.Parent.Head or p1._subject, Random.new():NextUnitVector() * Vector3.new(1, 0, 1) * 50 + Vector3.new(0, 25, 0))
    p1:CreateSound("rbxassetid://127579435864391", 1, 1.5 + 0.25 * math.random(), nil, true, 5)
end

function self._Init(_) -- line: 36
end

return self
end)(SCF_module("Yoink"))

SCF_Finishers["Zombified"] = (function(script)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Ragdoll = SCF_Ragdoll
local Utility = SCF_Utility
local v1 = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
local t1 = {
    Color = Color3.fromRGB(45, 117, 0)
}
local t2 = {
    "rbxassetid://76551122205423",
    "rbxassetid://121329175458153",
    "rbxassetid://86178802108357"
}
local self = setmetatable({}, Ragdoll)

self.__index = self

function self.new(...) -- line: 14
    -- upvalues: Ragdoll (copy), self (copy)
    local v4 = setmetatable(Ragdoll.new(...), self)

    v4:_Init()

    return v4
end

function self.PlayServer(p1, ...) -- line: 26
    -- upvalues: Ragdoll (copy)
    local RootPart = p1._is_humanoid and p1._subject.RootPart or p1._subject

    RootPart.Anchored = true
    wait(9.9)
    RootPart.Anchored = false
    Ragdoll.PlayServer(p1, ...)
end

function self.PlayClient(p2) -- line: 38
    -- upvalues: TweenService (copy), Utility (copy), v1 (copy), t1 (copy), t2 (copy)
    for _, v5 in pairs(p2:_GetObjects()) do
        if v5:IsA("BasePart") then
            TweenService:Create(v5, v1, t1):Play()
        end
    end

    if p2._is_humanoid then
        local Animation = Instance.new("Animation")

        Animation.AnimationId = "rbxassetid://84937348544434"

        local LoadAnimation = p2._subject.LoadAnimation
        local _subject = p2._subject
        local ok, result = pcall(LoadAnimation, _subject, Animation)

        if ok then
            result:Play(0)
        end
    end

    p2:CreateSound("rbxassetid://113907213192044", 1.5, 1, nil, true, 15)
    p2:CreateSound("rbxassetid://103180063975943", 0.25, 0.5 + 0.1 * math.random(), nil, true, 15)
    p2:CreateSound("rbxassetid://84523504613156", 1, 1, nil, true, 15)
    wait(0.8)
    p2:CreateSound("rbxassetid://99312045046993", 1, 1, nil, true, 15)
    wait(0.8)
    p2:CreateSound("rbxassetid://109142509049932", 1, 1, nil, true, 15)
    wait(2.4)

    local v6 = Utility:CloneTable(t2)

    for _ = 1, #t2 do
        p2:CreateSound(table.remove(v6, math.random(#v6)), 0.5, 0.5 + 0.1 * math.random(), nil, true, 5)
        wait(5.7 / #t2)
    end

    p2:CreateSound("rbxassetid://126800102156089", 0.5, 0.75, nil, true, 5)
end

function self._Init(_) -- line: 87
end

return self
end)(SCF_module("Zombified"))

SCF_canElim = {
["Assault Rifle"] = true,
["Battle Axe"] = true,
["Bow"] = true,
["Burst Rifle"] = true,
["Chainsaw"] = true,
["Crossbow"] = true,
["Daggers"] = true,
["Distortion"] = true,
["Elixir"] = true,
["Energy Pistols"] = true,
["Energy Rifle"] = true,
["Exogun"] = true,
["Fists"] = true,
["Flamethrower"] = true,
["Flare Gun"] = true,
["Glass Cannon"] = true,
["Glast Shard"] = true,
["Grenade"] = true,
["Grenade Launcher"] = true,
["Gunblade"] = true,
["Handgun"] = true,
["Katana"] = true,
["Knife"] = true,
["MISSING_WEAPON"] = true,
["Maul"] = true,
["Minigun"] = true,
["Molotov"] = true,
["Paintball Gun"] = true,
["Permafrost"] = true,
["RPG"] = true,
["Revolver"] = true,
["Riot Shield"] = true,
["Satchel"] = true,
["Scepter"] = true,
["Scythe"] = true,
["Shorty"] = true,
["Shotgun"] = true,
["Slingshot"] = true,
["Sniper"] = true,
["Spear"] = true,
["Spray"] = true,
["Subspace Tripmine"] = true,
["Trowel"] = true,
["Uzi"] = true,
["Wildcat"] = true,
}

SCF_finisherIcons = {
["Jolly Judgement"] = "rbxassetid://90321419599834",
["5B Visits"] = "rbxassetid://114699226490363",
["Director's Cut"] = "rbxassetid://103223520666152",
["Elfify"] = "rbxassetid://78997438310487",
["Yoink"] = "rbxassetid://102829647142590",
["Confetti"] = "rbxassetid://104741243211980",
["Hacked"] = "rbxassetid://82426114825564",
["Petrify"] = "rbxassetid://112332768984387",
["Flop"] = "rbxassetid://96328091359909",
["Toot"] = "rbxassetid://140560743648551",
["Spooky Confetti"] = "rbxassetid://86811497624542",
["Batsplosion"] = "rbxassetid://122057521256858",
["Bite"] = "rbxassetid://82133383488216",
["Festive Confetti"] = "rbxassetid://70544145329602",
["Wrapped"] = "rbxassetid://72445331312364",
["Delete"] = "rbxassetid://115854076287500",
["Squawk"] = "rbxassetid://74088341062653",
["Digitize"] = "rbxassetid://108813637747773",
["Chalked"] = "rbxassetid://97485080586138",
["Folded"] = "rbxassetid://77198370089806",
["Very Tragic Banana Peel Accident"] = "rbxassetid://83991814770184",
["For Glory"] = "rbxassetid://118264756096342",
["Warped Away"] = "rbxassetid://77918264482510",
["Blip"] = "rbxassetid://94841086478106",
["Faceplant"] = "rbxassetid://88948574020907",
["Northern Light Show"] = "rbxassetid://131193643081878",
["Coalify"] = "rbxassetid://137288972288796",
["Chill Out"] = "rbxassetid://128662396670227",
["Paparazzi Flash"] = "rbxassetid://115459985337202",
["Spotlight"] = "rbxassetid://115915796108003",
["Sun Rays"] = "rbxassetid://83566863919981",
["Water Balloons"] = "rbxassetid://125829428252147",
["Sizzled"] = "rbxassetid://107854089679944",
["Caked"] = "rbxassetid://131313620853228",
["Freeze"] = "rbxassetid://98529191510110",
["High Gravity"] = "rbxassetid://96732292347041",
["Collapse"] = "rbxassetid://73392477829194",
["Splatter"] = "rbxassetid://102973927915607",
["Tremble"] = "rbxassetid://95468028863260",
["Rush"] = "rbxassetid://126499829143959",
["Midas Touch"] = "rbxassetid://114357416172786",
["Bonesplosion"] = "rbxassetid://130788066745511",
["Lost Soul"] = "rbxassetid://118248684115036",
["Reaper"] = "rbxassetid://127213865323328",
["Frozen"] = "rbxassetid://134114034173010",
["Gingerbreadify"] = "rbxassetid://139642060967648",
["Flick"] = "rbxassetid://91644072854680",
["Heavy Head"] = "rbxassetid://78860800597917",
["Bad Mood"] = "rbxassetid://99622848264737",
["Ascend"] = "rbxassetid://108671357927051",
["Roadrunner"] = "rbxassetid://123109101762106",
["Hooked"] = "rbxassetid://135161057713623",
["Bogey"] = "rbxassetid://78461567525312",
["Warp Sickness"] = "rbxassetid://95052578441962",
["Decorated Player"] = "rbxassetid://105447700906346",
["Snowmanify"] = "rbxassetid://86007852568653",
["Grapple Hooked"] = "rbxassetid://130558454147591",
["Curtain Call"] = "rbxassetid://98383652505998",
["Tumbleweed"] = "rbxassetid://107589458207197",
["Impact Frame"] = "rbxassetid://140448744575617",
["Rising Star"] = "rbxassetid://106582358983229",
["Swept Away"] = "rbxassetid://127179356644083",
["Kiddie Pool"] = "rbxassetid://118146142186862",
["Beach Day"] = "rbxassetid://135822676403654",
["OOF"] = "rbxassetid://126776522933695",
["Ignite"] = "rbxassetid://134442726960420",
["Boogie"] = "rbxassetid://73791204303375",
["Low Gravity"] = "rbxassetid://82935062788662",
["Stiff"] = "rbxassetid://115882469899440",
["Heartbeat"] = "rbxassetid://87519063117594",
["Pixel Coins"] = "rbxassetid://92644850029616",
["Beacon"] = "rbxassetid://98809320060817",
["Erased"] = "rbxassetid://88556189232995",
["Opulent"] = "rbxassetid://101696122903986",
["Orbital Strike"] = "rbxassetid://109881673283194",
["Tough Crowd"] = "rbxassetid://114669648248372",
["BONK!"] = "rbxassetid://99051381910214",
["Darkheart"] = "rbxassetid://108380782682249",
["Balloons"] = "rbxassetid://136702616652550",
["Electrocute"] = "rbxassetid://73752311595809",
["Diamond Hands"] = "rbxassetid://82379000922589",
["RIP"] = "rbxassetid://125413876114976",
["Disintegrate"] = "rbxassetid://122124911858258",
["Broom Ride"] = "rbxassetid://94004294239279",
["Zombified"] = "rbxassetid://118642793984362",
["DRIP"] = "rbxassetid://72617401862034",
["Snowballed"] = "rbxassetid://134500016062172",
["David"] = "rbxassetid://118078924229498",
["Giant Ice Spike"] = "rbxassetid://83215636937328",
["Falling Icicles"] = "rbxassetid://110649955330233",
["Chark Attack"] = "rbxassetid://129157579936707",
["GOOAAALLLL"] = "rbxassetid://84624379263977",
["Crushed"] = "rbxassetid://106966455049956",
["Clapped"] = "rbxassetid://123917282718123",
["Enlightened"] = "rbxassetid://127327248433603",
["Rainbow Barf"] = "rbxassetid://132045014783492",
["Impaled"] = "rbxassetid://138149693939922",
["Spaghettified"] = "rbxassetid://77679769061256",
["Instability"] = "rbxassetid://106971261547575",
["Those Who Know"] = "rbxassetid://87255165853264",
["Sleigh Away"] = "rbxassetid://77610232388349",
["Giant Snowball"] = "rbxassetid://133610440023169",
["Firework Show"] = "rbxassetid://109941967577830",
["Inflate"] = "rbxassetid://97761422504755",
["Dematerialize"] = "rbxassetid://74226415965130",
["Poof"] = "rbxassetid://113497644121357",
["Leprechaunify"] = "rbxassetid://96845292635339",
["Plushify"] = "rbxassetid://135472987617182",
["BANG!"] = "rbxassetid://118036788686497",
["Goofy Brawl"] = "rbxassetid://102633358539415",
["Standing Ovation"] = "rbxassetid://72165736224034",
["Whack A Mole"] = "rbxassetid://102591155581733",
["Spectralized"] = "rbxassetid://120984959862618",
["Loose Coconut"] = "rbxassetid://102463478300973",
["Mow Them Down"] = "rbxassetid://99423466020720",
["Bubble Ball"] = "rbxassetid://136356314854589",
["Whirlpool"] = "rbxassetid://115769602518941",
["Clammed"] = "rbxassetid://125453394404112",
["Acid Splash"] = "rbxassetid://131997354939473",
["Become Bat"] = "rbxassetid://131997354939473",
["Ragdoll"] = "rbxassetid://131997354939473",
["Fall Apart"] = "rbxassetid://131997354939473",
["Every Finisher Ever"] = "rbxassetid://131997354939473",
["Bubblegum"] = "rbxassetid://95870163076585",
["MISSING_FINISHER"] = "rbxassetid://112664260315062",
}


-- ---------- finisher kill detection + local runner ----------
-- credit model: the C7 hitmarker hook stamps SCF_onHitmarker(weapon) whenever a hitmarker
-- sound plays; a tracked humanoid whose Health drops within 0.4s of a stamp is credited
-- as our hit; if it dies within 1.6s of the last credit, it is our kill.
SCF_pending = {}
SCF_cred = setmetatable({}, {__mode = "k"})
SCF_tracked = setmetatable({}, {__mode = "k"})
SCF_hidden = setmetatable({}, {__mode = "k"})
SCF_clones = setmetatable({}, {__mode = "k"})
function SCF_onHitmarker(w)
    if not w then return end
    table.insert(SCF_pending, {t = tick(), w = w, used = false})
    local now = tick()
    for i = #SCF_pending, 1, -1 do
        if now - SCF_pending[i].t > 1.2 then table.remove(SCF_pending, i) end
    end
end
function SCF_creditHit(hum)
    local now = tick()
    for i = #SCF_pending, 1, -1 do
        local e = SCF_pending[i]
        local dt = now - e.t
        if dt <= 0.4 and (not e.used or dt <= 0.12) then
            e.used = true
            SCF_cred[hum] = {t = now, w = e.w}
            return
        end
    end
end
function SCF_hideModel(model)
    if SCF_hidden[model] then return end
    local rec = {parts = {}, dec = {}, gui = {}}
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            table.insert(rec.parts, {d, d.LocalTransparencyModifier})
            d.LocalTransparencyModifier = 1
        elseif d:IsA("Decal") or d:IsA("Texture") then
            table.insert(rec.dec, {d, d.Transparency})
            d.Transparency = 1
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
            table.insert(rec.gui, {d, d.Enabled})
            d.Enabled = false
        end
    end
    SCF_hidden[model] = rec
end
function SCF_unhideModel(model)
    local rec = SCF_hidden[model]
    if not rec then return end
    SCF_hidden[model] = nil
    for _, e in ipairs(rec.parts) do if e[1].Parent then e[1].LocalTransparencyModifier = e[2] end end
    for _, e in ipairs(rec.dec) do if e[1].Parent then e[1].Transparency = e[2] end end
    for _, e in ipairs(rec.gui) do if e[1].Parent then e[1].Enabled = e[2] end end
end
function SCF_stopFinisher(model)
    local rec = SCF_clones[model]
    if rec then
        SCF_clones[model] = nil
        pcall(function() rec.inst:Destroy() end)
        if rec.clone then rec.clone:Destroy() end
    end
    SCF_unhideModel(model)
end
function SCF_runFinisher(name, hum)
    if not name or name == "MISSING_FINISHER" then return end
    local cls = SCF_Finishers[name]
    if not cls then return end
    local model = hum and hum.Parent
    if not model or not model:IsA("Model") or not model:IsDescendantOf(workspace) then return end
    if SCF_hidden[model] then return end
    local ok, clone = pcall(function() return model:Clone() end)
    if not ok or not clone then return end
    local chum = clone:FindFirstChildOfClass("Humanoid")
    if not chum then clone:Destroy() return end
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("Sound") then
            d:Destroy()
        elseif d:IsA("Humanoid") then
            d.BreakJointsOnDeath = false
            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            d.AutoRotate = false
        end
    end
    if not (chum.RootPart or clone:FindFirstChild("HumanoidRootPart")) then clone:Destroy() return end
    clone.Name = "SCF_Body"
    SCF_hideModel(model)
    clone.Parent = workspace
    local ok2, inst = pcall(cls.new, chum, false, k)
    if not ok2 or not inst then
        SCF_unhideModel(model)
        clone:Destroy()
        return
    end
    SCF_clones[model] = {clone = clone, inst = inst}
    task.spawn(function() pcall(inst.PlayServer, inst, true) end)
    task.spawn(function() pcall(inst.PlayClient, inst, true) end)
    task.delay(16, function() SCF_stopFinisher(model) end)
end
function SCF_maybeFinish(hum)
    local cr = SCF_cred[hum]
    if not cr or tick() - cr.t > 1.6 then return end
    local name = ai.Finishers and ai.Finishers[cr.w]
    if not name then return end
    SCF_cred[hum] = nil
    SCF_runFinisher(name, hum)
end
function SCF_trackHum(h)
    if SCF_tracked[h] then return end
    local model = h.Parent
    if not model or not model:IsA("Model") then return end
    if Players:GetPlayerFromCharacter(model) == k then return end
    SCF_tracked[h] = true
    local lastHp = h.Health
    h:GetPropertyChangedSignal("Health"):Connect(function()
        local hp = h.Health
        if hp < lastHp then SCF_creditHit(h) end
        lastHp = hp
        local m = h.Parent
        if hp <= 0 then
            SCF_maybeFinish(h)
        elseif m and SCF_hidden[m] then
            SCF_stopFinisher(m)
            SCF_cred[h] = nil
        end
    end)
    h.Died:Connect(function() SCF_maybeFinish(h) end)
end
for _, d in ipairs(workspace:GetDescendants()) do
    if d:IsA("Humanoid") then SCF_trackHum(d) end
end
workspace.DescendantAdded:Connect(function(d)
    if d:IsA("Humanoid") then SCF_trackHum(d) end
end)
-- manual test: SCF_testOnDummy("Confetti") plays a finisher on a live range dummy clone
function SCF_testOnDummy(name)
    local folder = workspace:FindFirstChild("ShootingRangeEntities")
    local dum = folder and folder:FindFirstChild("Dummy")
    local hum = dum and dum:FindFirstChildOfClass("Humanoid")
    if hum then SCF_runFinisher(name or "Confetti", hum) end
end

-- ---------- NameDisplay (top of Customize) ----------
local function SC_watchNameDisplay(cont)
local function fix(slot)
if slot:IsA("GuiObject") then task.defer(SC_unlockSlot, slot) end
end
for _, s in ipairs(cont:GetChildren()) do fix(s) end
cont.ChildAdded:Connect(fix)
end
-- ---------- lobby "Wraps"/"Charms" buttons: show equipped preview ----------
local SC_lobbyRefreshing = false
local SC_lobbyPreviews = {}
local SC_lobbySkinOrig = setmetatable({}, {__mode = "k"})
SC_refreshLobbyButtons = function()
local mf = SC_mainFrame()
local lobby = mf and mf:FindFirstChild("Lobby")
local btns = lobby and lobby:FindFirstChild("Buttons")
local listF = btns and btns:FindFirstChild("Container")
listF = listF and listF:FindFirstChild("List")
if not listF then return end
local weapon = SC_detailsWeapon() or SC_curWeapon
for _, slot in ipairs(listF:GetChildren()) do
local bw = slot:FindFirstChild("Button")
local cont = bw and bw:FindFirstChild("Container")
local title = cont and cont:FindFirstChild("Title")
local icon = cont and cont:FindFirstChild("Icon")
if title and icon then
local tt = title.Text
local ctype = ((tt == "Wraps" or tt == "Wrap") and "Wrap") or ((tt == "Charms" or tt == "Charm") and "Charm") or nil
if ctype then
local eqn = weapon and SC_getEquipped(weapon, ctype)
local old = SC_lobbyPreviews[ctype]
if old and old.Parent then old:Destroy() end
SC_lobbyPreviews[ctype] = nil
if eqn then
for _, c in ipairs(cont:GetChildren()) do
if c.Name == "CosmeticViewportFrame" and not c:GetAttribute(SC_GEN_ATTR) then c.Visible = false end
end
local fr = SC_makeViewport(eqn, ctype)
if fr then
local uc = fr:FindFirstChildOfClass("UICorner")
if uc then uc.CornerRadius = UDim.new(1, 0) end
fr.Parent = cont
SC_lobbyPreviews[ctype] = fr
icon.ImageTransparency = 1
end
else
for _, c in ipairs(cont:GetChildren()) do
if c.Name == "CosmeticViewportFrame" and not c:GetAttribute(SC_GEN_ATTR) then c.Visible = true end
end
end
elseif (tt == "Finishers" or tt == "Finisher") and weapon then
local eqn = SC_getEquipped(weapon, "Finisher")
local img = eqn and SCF_finisherIcons and SCF_finisherIcons[eqn]
if img then
if not SC_lobbySkinOrig[icon] then SC_lobbySkinOrig[icon] = {icon.Image, icon.ImageTransparency, icon.Size} end
for _, c in ipairs(cont:GetChildren()) do
if c.Name == "CosmeticViewportFrame" and not c:GetAttribute(SC_GEN_ATTR) then c.Visible = false end
end
icon.Image = img
icon.ImageTransparency = 0
elseif SC_lobbySkinOrig[icon] then
local o = SC_lobbySkinOrig[icon]
icon.Image, icon.ImageTransparency, icon.Size = o[1], o[2], o[3]
SC_lobbySkinOrig[icon] = nil
for _, c in ipairs(cont:GetChildren()) do
if c.Name == "CosmeticViewportFrame" and not c:GetAttribute(SC_GEN_ATTR) then c.Visible = true end
end
end
elseif (tt == "Skins" or tt == "Skin") and weapon then
local gx = ai.ActiveSkins[weapon]
local img = gx and af[gx]
if img then
if not SC_lobbySkinOrig[icon] then SC_lobbySkinOrig[icon] = {icon.Image, icon.ImageTransparency, icon.Size} end
icon.Image = img
icon.ImageTransparency = 0
icon.Size = UDim2.new(1.875, 0, 1.875, 0)
elseif SC_lobbySkinOrig[icon] then
local o = SC_lobbySkinOrig[icon]
icon.Image, icon.ImageTransparency, icon.Size = o[1], o[2], o[3]
SC_lobbySkinOrig[icon] = nil
end
end
end
end
end
-- ---------- UI bootstrap (event driven, no polling loops) ----------
task.spawn(function()
local pg = k:WaitForChild("PlayerGui", 30)
local mg = pg and pg:WaitForChild("MainGui", 60)
local mf = mg and mg:WaitForChild("MainFrame", 60)
if not mf then return end
local function chain(root, ...)
local cur = root
for _, n in ipairs({...}) do
cur = cur and cur:WaitForChild(n, 60)
end
return cur
end
task.spawn(function()
local list = chain(mf, "Equipment", "Customize", "Bottom", "Container", "List", "Container")
if list then SC_watchCustomizeList(list) end
end)
task.spawn(function()
local cont = chain(mf, "Equipment", "Customize", "Top", "NameDisplay", "Elements", "Slot", "Container")
if cont then SC_watchNameDisplay(cont) end
end)
-- Collection page (Modules.Pages.Collection): PageFrame.List.Container.{Tabs,Slots,LockedSlots,Search,Divider}.
-- the page frame is not guaranteed to exist (or to be under MainFrame) when we start, and WaitForChild would give up
-- after its timeout -> discover it by shape anywhere under MainGui, now and whenever it appears later.
do
local hookedColl = setmetatable({}, {__mode = "k"})
local function tryHookCollection(cont)
if hookedColl[cont] or not cont:IsA("GuiObject") or cont.Name ~= "Container" then return end
if not (cont:FindFirstChild("Slots") and cont:FindFirstChild("LockedSlots") and cont:FindFirstChild("Tabs")) then return end
local page = cont.Parent and cont.Parent.Parent
if not page or page.Name ~= "Collection" then return end
hookedColl[cont] = true
SC_watchCollection(cont)
end
for _, d in ipairs(mg:GetDescendants()) do tryHookCollection(d) end
mg.DescendantAdded:Connect(function(d)
if d.Name == "Slots" or d.Name == "LockedSlots" or d.Name == "Tabs" then
task.defer(function() if d.Parent then tryHookCollection(d.Parent) end end)
elseif d.Name == "Collection" then
task.defer(function()
local l = d:FindFirstChild("List")
local c = l and l:FindFirstChild("Container")
if c then tryHookCollection(c) end
end)
end
end)
end
task.spawn(function()
local det = chain(mf, "Equipment", "Right", "List", "Container", "Details", "Container", "Title")
if det then
det:GetPropertyChangedSignal("Text"):Connect(function()
if ao[det.Text] then SC_curWeapon = det.Text end
task.defer(SC_refreshLobbyButtons)
end)
if ao[det.Text] then SC_curWeapon = det.Text end
end
end)
task.spawn(function()
local lst = chain(mf, "Lobby", "Buttons", "Container", "List")
if lst then
local eq = mf:FindFirstChild("Equipment")
if eq then eq:GetPropertyChangedSignal("Visible"):Connect(function() task.delay(0.05, SC_refreshLobbyButtons) end) end
local cz = eq and eq:FindFirstChild("Customize")
if cz then cz:GetPropertyChangedSignal("Visible"):Connect(function() task.delay(0.05, SC_refreshLobbyButtons) end) end
lst.ChildAdded:Connect(function() task.delay(0.1, SC_refreshLobbyButtons) end)
local function hookIcons()
for _, slot in ipairs(lst:GetChildren()) do
local bw = slot:FindFirstChild("Button")
local cont = bw and bw:FindFirstChild("Container")
local icon = cont and cont:FindFirstChild("Icon")
if icon and not SC_hooked[icon] then
SC_hooked[icon] = true
icon:GetPropertyChangedSignal("Image"):Connect(function()
if SC_lobbyRefreshing then return end
SC_lobbyRefreshing = true
task.delay(0.05, function() SC_lobbyRefreshing = false SC_refreshLobbyButtons() end)
end)
end
end
end
hookIcons()
lst.ChildAdded:Connect(function() task.defer(hookIcons) end)
task.delay(1, SC_refreshLobbyButtons)
end
end)
end)
-- ---------- Spring (1:1 port of ReplicatedStorage.Modules.Spring) ----------
local SC_Spring = {}
SC_Spring.__index = function(self, key)
if SC_Spring[key] then return SC_Spring[key] end
if key == "Value" or key == "Position" or key == "p" then local p = self:_positionVelocity(self._clock()) return p end
if key == "Velocity" or key == "v" then local _, v = self:_positionVelocity(self._clock()) return v end
if key == "Target" or key == "t" then return self._target end
if key == "Damper" or key == "d" then return self._damper end
if key == "Speed" or key == "s" then return self._speed end
if key == "Clock" then return self._clock end
error(("%q is not a valid member of Spring"):format(tostring(key)), 2)
end
SC_Spring.__newindex = function(self, key, val)
local now = self._clock()
if key == "Value" or key == "Position" or key == "p" then
local _, v = self:_positionVelocity(now)
rawset(self, "_position0", val) rawset(self, "_velocity0", v) rawset(self, "_time0", now)
elseif key == "Velocity" or key == "v" then
local p = self:_positionVelocity(now)
rawset(self, "_position0", p) rawset(self, "_velocity0", val) rawset(self, "_time0", now)
elseif key == "Target" or key == "t" then
local p, v = self:_positionVelocity(now)
rawset(self, "_position0", p) rawset(self, "_velocity0", v) rawset(self, "_target", val) rawset(self, "_time0", now)
elseif key == "Damper" or key == "d" then
local p, v = self:_positionVelocity(now)
rawset(self, "_position0", p) rawset(self, "_velocity0", v) rawset(self, "_damper", val) rawset(self, "_time0", now)
elseif key == "Speed" or key == "s" then
local p, v = self:_positionVelocity(now)
rawset(self, "_position0", p) rawset(self, "_velocity0", v) rawset(self, "_speed", val < 0 and 0 or val) rawset(self, "_time0", now)
else
error(("%q is not a valid member of Spring"):format(tostring(key)), 2)
end
end
function SC_Spring.new(initial, damper, speed, clock)
local v1 = initial or 0
local v2 = clock or os.clock
return setmetatable({_clock = v2, _time0 = v2(), _position0 = v1, _velocity0 = 0 * v1, _target = v1, _damper = damper or 1, _speed = speed or 1}, SC_Spring)
end
function SC_Spring.Impulse(self, vel) self.Velocity = self.Velocity + vel end
function SC_Spring._positionVelocity(self, now)
local p0, v0, tg, d, sp = self._position0, self._velocity0, self._target, self._damper, self._speed
local t = sp * (now - self._time0)
local d2 = d * d
local h, si, co
if d2 < 1 then
h = math.sqrt(1 - d2)
local e = math.exp(-d * t) / h
co = e * math.cos(h * t)
si = e * math.sin(h * t)
elseif d2 == 1 then
h = 1
local e = math.exp(-d * t) / h
co = e
si = e * t
else
h = math.sqrt(d2 - 1)
local u = math.exp((-d + h) * t) / (2 * h)
local v = math.exp((-d - h) * t) / (2 * h)
co = u + v
si = u - v
end
local a0 = h * co + d * si
local a1 = 1 - (h * co + d * si)
local a2 = si / sp
local b0 = -sp * si
local b1 = sp * si
local b2 = h * co - d * si
return a0 * p0 + a1 * tg + a2 * v0, b0 * p0 + b1 * tg + b2 * v0
end
-- ClientViewModel: _sway_spring = Spring.new(Vector2.zero, 0.5, 12.5); every frame
--   _sway_spring.Value += Vector2.new(sway.Y * 0.5, sway.X)   (sway = ClientFighter:GetCameraSway(true) * 35)
--   CurrentSwayValue = _sway_spring.Value * 0.0003
-- GetCameraSway is the per-frame camera rotation delta (yaw, pitch); we measure it from the camera ourselves.
local SC_swaySpring = SC_Spring.new(Vector2.zero, 0.5, 12.5)
local SC_currentSway = Vector2.zero
local SC_lastCamCF = nil
SC_RS:BindToRenderStep("SC_CharmSway", Enum.RenderPriority.Camera.Value + 1, function()
local cam = workspace.CurrentCamera
if not cam then return end
local cf = cam.CFrame
if SC_lastCamCF then
local rel = SC_lastCamCF.Rotation:ToObjectSpace(cf.Rotation)
local rx, ry = rel:ToEulerAnglesYXZ()
local sway = Vector2.new(-ry, rx) * 35
SC_swaySpring.Value = SC_swaySpring.Value + Vector2.new(sway.Y * 0.5, sway.X)
SC_currentSway = SC_swaySpring.Value * 0.0003
end
SC_lastCamCF = cf
end)
-- ---------- in-match: charms on our viewmodels ----------
local SC_liveCharms = setmetatable({}, {__mode = "k"})
local SC_worldVMs = workspace:FindFirstChild("ViewModels") or workspace:WaitForChild("ViewModels", 30)
local function SC_vmWeapon(model)
if string.sub(model.Name, 1, av) ~= au then return nil end
return string.match(string.sub(model.Name, av + 1), "^(.+) %- .+$")
end
local SC_charmForModel, SC_applyWrapTo -- forward
local SC_wrapped = setmetatable({}, {__mode = "k"})
-- the game hides a real charm only via LocalTransparencyModifier and re-asserts it (Charm.SetHidden), so we hide
-- real charms with Transparency/Enabled and remember originals to restore them later.
local SC_hiddenReal = setmetatable({}, {__mode = "k"})
local function SC_isRealCharm(c)
return c:IsA("Model") and SC_charmsFolder and SC_charmsFolder:FindFirstChild(c.Name) ~= nil and not c:GetAttribute(SC_GEN_ATTR)
end
local function SC_hideReal(c)
if SC_hiddenReal[c] then return end
local rec = {}
for _, d in ipairs(c:GetDescendants()) do
if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then rec[d] = {"Transparency", d.Transparency} d.Transparency = 1
elseif d:IsA("Beam") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") then rec[d] = {"Enabled", d.Enabled} d.Enabled = false end
end
SC_hiddenReal[c] = rec
end
local function SC_showReal(c)
local rec = SC_hiddenReal[c]
if not rec then return end
for d, p in pairs(rec) do if d.Parent then pcall(function() d[p[1]] = p[2] end) end end
SC_hiddenReal[c] = nil
end
local function SC_templateFor(model)
local vmName = model.Name:match("^.+ %- (.+)$")
if not vmName then return nil end
for _, v in ipairs(SC_viewModelsAssets:GetDescendants()) do
if v.Name == vmName and v:IsA("Model") and not v.Parent:IsA("Model") then return v end
end
return nil
end
local function SC_findPivotAttachment(model)
local att = model:FindFirstChild("_charm_pivot_attachment", true) or model:FindFirstChild("SC_charm_pivot_attachment", true)
if att then return att end
-- no real charm equipped -> ClientViewModel._Setup destroyed the pivot attachment and the holder (ring).
-- rebuild both from the asset template exactly like the game welds sub-model parts (WeldConstraint to the sub primary).
local vis = model:FindFirstChild("ItemVisual")
if not vis then return nil end
local tmpl = SC_templateFor(model)
if not tmpl then return nil end
local tAtt = tmpl:FindFirstChild("_charm_pivot_attachment", true)
if not tAtt then return nil end
local tSub = tAtt
while tSub.Parent and tSub.Parent ~= tmpl do tSub = tSub.Parent end
if not tSub:IsA("Model") then return nil end
local tSubPrim = tSub:FindFirstChild("Primary")
local liveSub = vis:FindFirstChild(tSub.Name)
if not tSubPrim or not liveSub or not liveSub:IsA("Model") then return nil end
local livePrim = liveSub.PrimaryPart or liveSub:FindFirstChild(tSub.Name .. "Primary") or liveSub:FindFirstChild("Primary")
if not livePrim then return nil end
local function weldPart(d)
d.CastShadow = false; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true
d.CFrame = livePrim.CFrame * tSubPrim.CFrame:ToObjectSpace(d.CFrame)
local w = Instance.new("WeldConstraint")
w.Part0 = livePrim
w.Part1 = d
w.Parent = d
d.Anchored = false
end
local tAm = tAtt:FindFirstAncestor("_charm_attachment_model")
if tAm and tAm:IsDescendantOf(tSub) then
local am = tAm:Clone()
am.Name = "SC_charm_attachment_model"
am:SetAttribute(SC_GEN_ATTR, true)
local a = am:FindFirstChild("_charm_pivot_attachment", true)
if not a then am:Destroy() return nil end
a.Name = "SC_charm_pivot_attachment"
for _, d in ipairs(am:GetDescendants()) do
if d:IsA("BasePart") then weldPart(d) d.LocalTransparencyModifier = 0
elseif d:IsA("Texture") then d.LocalTransparencyModifier = 0 end
end
am.Parent = liveSub
-- holder parts are Wrappable: re-apply the wrap so the ring matches the gun (WrapController only wraps on tag add)
local w = SC_vmWeapon(model)
local wn = w and ai.Wraps[w]
if wn then
SC_wrapped[model] = nil
task.defer(function() if model.Parent then pcall(SC_applyWrapTo, model, wn) end end)
end
return a
end
-- attachment sits directly on a sub-model part: clone it onto the live counterpart
local part
if tAtt.Parent == tSubPrim then part = livePrim else part = liveSub:FindFirstChild(tAtt.Parent.Name, true) end
if not part or not part:IsA("BasePart") then return nil end
local a = tAtt:Clone()
a.Name = "SC_charm_pivot_attachment"
a.Parent = part
return a
end
local function SC_removeCharm(model)
local rec = SC_liveCharms[model]
if rec then
if rec.conn then rec.conn:Disconnect() end
if rec.addConn then rec.addConn:Disconnect() end
if rec.model then rec.model:Destroy() end
SC_liveCharms[model] = nil
end
for _, c in ipairs(model:GetChildren()) do if SC_hiddenReal[c] then SC_showReal(c) end end
end
local function SC_attachCharm(model, name)
if not SC_charmsFolder then return end
local rec = SC_liveCharms[model]
if rec and rec.name == name then return end
SC_removeCharm(model)
if not name then return end
local src = SC_charmsFolder:FindFirstChild(name)
if not src then return end
local att = SC_findPivotAttachment(model)
if not att then return end
-- hide the game's own charm (now and if it shows up later)
for _, c in ipairs(model:GetChildren()) do if SC_isRealCharm(c) then SC_hideReal(c) end end
local addConn = model.ChildAdded:Connect(function(c) task.defer(function() if c.Parent == model and SC_isRealCharm(c) then SC_hideReal(c) end end) end)
local cm = src:Clone()
cm:SetAttribute(SC_GEN_ATTR, true)
local pivotAtt = cm:FindFirstChild("_pivot_attachment", true)
local noPhys = att:GetAttribute("NoPhysics")
if noPhys and cm:FindFirstChild("Hook") then cm.Hook:Destroy() end
local prim = cm:FindFirstChild("Primary")
cm.WorldPivot = (noPhys and prim) and prim.CFrame or (pivotAtt and pivotAtt.WorldCFrame) or cm:GetPivot()
cm.PrimaryPart = nil
for _, d in ipairs(cm:GetDescendants()) do
if d:IsA("BasePart") then
d.CastShadow = false; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; d.Anchored = true
end
end
local hook = cm:FindFirstChild("Hook")
if hook and hook:FindFirstChild("Ring") then hook.Ring.Material = Enum.Material.Glass end
local scale = att:GetAttribute("CharmScale") or 1
if scale ~= 1 then pcall(function() cm:ScaleTo(cm:GetScale() * scale) end) end
cm.Parent = model
-- Charm.Update 1:1 (PlayerScripts.Modules.Charm)
local downCF = CFrame.Angles(0.7853981633974483, 0, 0)
local AXES = {X = Vector3.new(1, 0, 0), Y = Vector3.new(0, 1, 0), Z = Vector3.new(0, 0, 1)}
local TWO_PI = {6.283185307179586, -6.283185307179586}
local orientationSpring = SC_Spring.new(Vector3.new(0, 0, 0), 0.25, 10)
local function charmUpdate(isThirdPerson)
local wc = att.WorldCFrame
if isThirdPerson or noPhys then
cm:PivotTo(wc)
return
end
local lv = wc.LookVector
local v2 = CFrame.new(Vector3.new(0, 0, 0), Vector3.new(lv.X, -1, lv.Z)) * downCF
local sway = CFrame.Angles(0, 0, -SC_currentSway.Y * 5)
orientationSpring.Target = Vector3.new(wc.Rotation:ToObjectSpace(v2 * sway):ToOrientation())
for axis, unit in pairs(AXES) do
for _, twoPi in ipairs(TWO_PI) do
local val = orientationSpring.Value
local tgt = orientationSpring.Target
local diff = math.abs(val[axis] - (tgt[axis] + twoPi))
if diff < math.abs(val[axis] - tgt[axis]) then
orientationSpring.Value = orientationSpring.Value - unit * twoPi
end
end
end
local o = orientationSpring.Value
cm:PivotTo(wc * CFrame.fromOrientation(o.X, o.Y, o.Z))
end
-- ClientViewModel.Update defers Charm.Update(dt, not IsActuallyFirstPerson) after it positions the viewmodel
local conn = SC_RS.RenderStepped:Connect(function()
if not cm.Parent then return end
if not att.Parent then
if model.Parent and SC_liveCharms[model] and SC_liveCharms[model].model == cm then
SC_removeCharm(model)
task.delay(0.1, function() if model.Parent then pcall(SC_charmForModel, model) end end)
end
return
end
local fp = model.Parent and model.Parent.Name == "FirstPerson"
task.defer(charmUpdate, not fp)
end)
SC_liveCharms[model] = {name = name, model = cm, conn = conn, att = att, addConn = addConn}
end
SC_charmForModel = function(model)
local weapon = SC_vmWeapon(model)
if not weapon then return end
local name = ai.Charms[weapon]
if name and model:FindFirstChild("ItemVisual") then SC_attachCharm(model, name) else SC_removeCharm(model) end
end
SC_applyCharmAll = function()
if not SC_worldVMs then return end
for _, m in ipairs(SC_worldVMs:GetDescendants()) do
if m:IsA("Model") and SC_vmWeapon(m) then pcall(SC_charmForModel, m) end
end
end
-- ---------- in-match: wraps (viewmodel, world/third-person gun, projectiles, thrown models) ----------
-- WrapController._WrapThis records "original" properties every time the tag is added and never cleans the
-- previous wrap's textures, so re-tagging a model stacks wraps. we keep our own snapshot (same fields as
-- WrapController.RecordOriginalWrapProperties) and reset the model ourselves before every re-tag.
local SC_wrapOrig = setmetatable({}, {__mode = "k"})
local function SC_snapshotWrap(model)
if SC_wrapOrig[model] then return SC_wrapOrig[model] end
local rec = {}
local list = model:GetDescendants()
table.insert(list, model)
for _, v in ipairs(list) do
if v:HasTag("Wrappable") then
local props
if v:IsA("BasePart") then
props = {Material = v.Material, MaterialVariant = v.MaterialVariant, Color = v.Color, Transparency = v.Transparency, Reflectance = v.Reflectance}
if v:IsA("MeshPart") then props.TextureID = v.TextureID end
elseif v:IsA("Decal") or v:IsA("Texture") then
props = {Color3 = v.Color3, Transparency = v.Transparency}
elseif v:IsA("Beam") or v:IsA("Trail") or v:IsA("ParticleEmitter") then
props = {Color = v.Color, Transparency = v.Transparency, LightEmission = v.LightEmission}
elseif v:IsA("Frame") then
props = {BackgroundColor3 = v.BackgroundColor3, BackgroundTransparency = v.BackgroundTransparency}
elseif v:IsA("ImageLabel") then
props = {ImageColor3 = v.ImageColor3, ImageTransparency = v.ImageTransparency}
elseif v:IsA("Light") then
props = {Color = v.Color, Brightness = v.Brightness}
elseif v:IsA("RopeConstraint") or v:IsA("SpringConstraint") then
props = {Color = v.Color}
end
if props then
local kids = {}
for _, c in ipairs(v:GetChildren()) do kids[c] = true end
rec[v] = {props = props, kids = kids}
end
end
end
SC_wrapOrig[model] = rec
return rec
end
local function SC_resetWrapModel(model)
local rec = SC_wrapOrig[model]
if not rec then return end
for inst, r in pairs(rec) do
if inst.Parent then
for k, val in pairs(r.props) do pcall(function() inst[k] = val end) end
for _, c in ipairs(inst:GetChildren()) do
if not r.kids[c] and (c:IsA("Texture") or c:IsA("Decal")) then c:Destroy() end
end
for c in pairs(r.kids) do
if c:IsA("SurfaceAppearance") and c.Parent ~= inst then pcall(function() c.Parent = inst end) end
end
end
end
end
local function SC_tagWrap(model, wrapName)
SC_snapshotWrap(model)
SC_resetWrapModel(model)
if SC_CS:HasTag(model, "WrapThis") then SC_CS:RemoveTag(model, "WrapThis") end
if wrapName then
model:SetAttribute("WrapName", wrapName)
SC_CS:AddTag(model, "WrapThis")
else
model:SetAttribute("WrapName", nil)
end
end
SC_applyWrapTo = function(model, wrapName)
if SC_wrapped[model] == wrapName then return end
SC_wrapped[model] = wrapName
SC_tagWrap(model, wrapName)
end
local function SC_wrapViewModel(model)
local weapon = SC_vmWeapon(model)
if not weapon then return end
local wrapName = ai.Wraps[weapon]
if not wrapName then return end
-- wrap the WHOLE model, exactly like the game (WrapController:RecordOriginalWrapProperties(p1.Model)).
-- ItemVisual-only wrapping missed arm-based skins (Fists/melee) whose Wrappable MeshParts live in
-- LeftArm._left_arm / RightArm._right_arm submodels, not inside the (empty) ItemVisual.
SC_applyWrapTo(model, wrapName)
end
SC_applyWrapAll = function()
if not SC_worldVMs then return end
for _, m in ipairs(SC_worldVMs:GetDescendants()) do
if m:IsA("Model") and SC_vmWeapon(m) then pcall(SC_wrapViewModel, m) end
end
end
-- projectiles / thrown models: the game clones Assets.Throwables/Projectiles into workspace; name = viewmodel/skin name
local SC_projNames = {}
local SC_recentHeld = {}
local function SC_indexProjectiles()
for _, fo in ipairs({SC_throwables, SC_projectiles}) do
if fo then for _, c in ipairs(fo:GetChildren()) do SC_projNames[c.Name] = true end end
end
end
SC_indexProjectiles()
local function SC_weaponFromVMName(vmName)
if ao[vmName] then return vmName end
local s = SC_COS.Skin[vmName]
if s then return s.I end
for base, sk in pairs(ai.ActiveSkins) do if sk == vmName then return base end end
return nil
end
local function SC_onWorldChild(inst)
if not inst:IsA("Model") then return end
if not SC_projNames[inst.Name] then return end
if not inst:FindFirstChildWhichIsA("BasePart", true) then return end
local weapon = SC_weaponFromVMName(inst.Name)
if not weapon then return end
if as ~= weapon and (tick() - (SC_recentHeld[weapon] or 0)) > 15 then return end
local wrapName = ai.Wraps[weapon]
if wrapName then SC_applyWrapTo(inst, wrapName) end
end
-- synchronous on purpose: Gun._ProjectileEffect does `model.Parent = workspace` then ApplyWrap in the same frame, and
-- WrapController wraps a "WrapThis" tag the instant it is added, so tagging inside ChildAdded = wrapped on frame 0.
workspace.ChildAdded:Connect(function(inst) pcall(SC_onWorldChild, inst) end)
-- viewmodel lifecycle (first person + third person folders)
task.spawn(function()
if not SC_worldVMs then return end
local function hook(model)
if not model:IsA("Model") or not SC_vmWeapon(model) then return end
task.defer(function()
local vis = model:FindFirstChild("ItemVisual") or model:WaitForChild("ItemVisual", 5)
if not vis then return end
task.wait()
pcall(SC_charmForModel, model)
pcall(SC_wrapViewModel, model)
for _ = 1, 4 do
task.wait(0.25)
if not model.Parent then return end
local w = SC_vmWeapon(model)
if w and ai.Charms[w] and not SC_liveCharms[model] then pcall(SC_charmForModel, model) end
end
end)
end
SC_worldVMs.DescendantAdded:Connect(function(m) if m:IsA("Model") then local w = SC_vmWeapon(m) if w then SC_recentHeld[w] = tick() end end hook(m) end)
SC_worldVMs.DescendantRemoving:Connect(function(m) if m:IsA("Model") then local w = SC_vmWeapon(m) if w then SC_recentHeld[w] = tick() end end end)
for _, m in ipairs(SC_worldVMs:GetDescendants()) do hook(m) end
end)
-- ---------- floating loadout model in workspace (the gun shown in the Weapons screen) ----------
local SC_floatCharm = nil
local SC_floatModel = nil
local function SC_floatingWeapon(model)
if ao[model.Name] then return model.Name end
local sk = SC_COS.Skin[model.Name]
if sk then return sk.I end
return nil
end
-- StaticViewModel._UpdateWrap (SetWrap / SetLocked / the game's own select-preview) calls
-- WrapController:ApplyWrap(_original_wrap_properties, gameWrap) on the floating model AFTER we tagged it, which resets
-- every Wrappable part to the game's recorded originals and wipes our wrap. watch one part and re-assert.
local SC_floatWatch = setmetatable({}, {__mode = "k"})
local function SC_floatSnapshot(parts)
local t = {}
for i, p in ipairs(parts) do t[i] = {p.Color, p.Material, p.Transparency, #p:GetChildren()} end
return t
end
local function SC_floatMatches(parts, exp)
if not exp then return true end
for i, p in ipairs(parts) do
local e = exp[i]
if not p.Parent then return true end
if p.Color ~= e[1] or p.Material ~= e[2] or math.abs(p.Transparency - e[3]) > 0.001 or #p:GetChildren() ~= e[4] then return false end
end
return true
end
local function SC_floatApplyWrap(model, wrapName)
local w = SC_floatWatch[model]
if not w then
local parts = {}
for _, d in ipairs(model:GetDescendants()) do
if d:IsA("BasePart") and d:HasTag("Wrappable") and d.Transparency < 1 then parts[#parts + 1] = d end
end
w = {parts = parts, busy = false, expected = nil, conns = {}, pending = false, last = 0}
SC_floatWatch[model] = w
-- WrapController.ResetWrap/ApplyWrap set Color, Transparency, Reflectance, Material, ... part by part in one loop.
-- re-applying synchronously from inside the first property change would be overwritten by the rest of that loop, so
-- verify + re-apply one step later (task.defer), once per burst.
local function changed()
if w.busy or w.pending or not model.Parent then return end
w.pending = true
task.defer(function()
w.pending = false
if w.busy or not model.Parent or not w.expected then return end
if SC_floatMatches(w.parts, w.expected) then return end
local wn = ai.Wraps[SC_floatingWeapon(model) or ""]
if not wn or tick() - w.last < 0.05 then return end
SC_wrapped[model] = wn
SC_floatApplyWrap(model, wn)
end)
end
for _, part in ipairs(parts) do
for _, prop in ipairs({"Color", "Material", "Transparency"}) do
table.insert(w.conns, part:GetPropertyChangedSignal(prop):Connect(changed))
end
table.insert(w.conns, part.ChildAdded:Connect(changed))
table.insert(w.conns, part.ChildRemoved:Connect(changed))
end
model.Destroying:Connect(function()
for _, c in ipairs(w.conns) do c:Disconnect() end
SC_floatWatch[model] = nil
end)
end
w.busy = true
SC_tagWrap(model, wrapName)
-- CollectionService's InstanceAdded signal is synchronous: WrapController has fully applied the wrap by now
w.expected = wrapName and SC_floatSnapshot(w.parts) or nil
w.last = tick()
w.busy = false
end
local function SC_dressFloating(model)
local weapon = SC_floatingWeapon(model)
if not weapon then return end
if not model:FindFirstChild("Body") and not model:FindFirstChildWhichIsA("BasePart", true) then return end
SC_floatModel = model
-- wrap
local wrapName = ai.Wraps[weapon]
if SC_wrapped[model] ~= wrapName then
SC_wrapped[model] = wrapName
SC_floatApplyWrap(model, wrapName)
end
-- charm
if SC_floatCharm and SC_floatCharm.Parent then SC_floatCharm:Destroy() end
SC_floatCharm = nil
local charmName = ai.Charms[weapon]
local att = model:FindFirstChild("_charm_pivot_attachment", true)
if charmName and att and SC_charmsFolder and SC_charmsFolder:FindFirstChild(charmName) then
-- hide game's charm (if it placed one) and the attachment model when the game hides it
for _, c in ipairs(workspace:GetChildren()) do
if c:IsA("Model") and c ~= model and SC_charmsFolder:FindFirstChild(c.Name) and not c:GetAttribute(SC_GEN_ATTR) then
for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
end
end
local cm = SC_charmsFolder[charmName]:Clone()
cm:SetAttribute(SC_GEN_ATTR, true)
local pivotAtt = cm:FindFirstChild("_pivot_attachment", true)
local noPhys = att:GetAttribute("NoPhysics")
if noPhys and cm:FindFirstChild("Hook") then cm.Hook:Destroy() end
local prim = cm:FindFirstChild("Primary")
cm.WorldPivot = (noPhys and prim) and prim.CFrame or (pivotAtt and pivotAtt.WorldCFrame) or cm:GetPivot()
cm.PrimaryPart = nil
for _, d in ipairs(cm:GetDescendants()) do
if d:IsA("BasePart") then d.CastShadow = false; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false; d.Massless = true; d.Anchored = true end
end
if cm:FindFirstChild("Hook") and cm.Hook:FindFirstChild("Ring") then cm.Hook.Ring.Material = Enum.Material.Glass end
local scale = att:GetAttribute("CharmScale") or 1
if scale ~= 1 then pcall(function() cm:ScaleTo(cm:GetScale() * scale) end) end
local mscale = 1
pcall(function() mscale = model:GetScale() end)
if mscale ~= 1 then pcall(function() cm:ScaleTo(cm:GetScale() * mscale) end) end
cm.Parent = workspace
SC_floatCharm = cm
-- Charm.Update 1:1 (StaticViewModel calls Charm:Update(dt) -> physics path, no ClientViewModel so no sway term)
local downCF = CFrame.Angles(0.7853981633974483, 0, 0)
local AXES = {X = Vector3.new(1, 0, 0), Y = Vector3.new(0, 1, 0), Z = Vector3.new(0, 0, 1)}
local TWO_PI = {6.283185307179586, -6.283185307179586}
local orientationSpring = SC_Spring.new(Vector3.new(0, 0, 0), 0.25, 10)
local conn
conn = SC_RS.RenderStepped:Connect(function()
if not cm.Parent or not att.Parent or not model.Parent then
conn:Disconnect()
if cm.Parent then cm:Destroy() end
return
end
local wc = att.WorldCFrame
if noPhys then cm:PivotTo(wc) return end
local lv = wc.LookVector
local v2 = CFrame.new(Vector3.new(0, 0, 0), Vector3.new(lv.X, -1, lv.Z)) * downCF
orientationSpring.Target = Vector3.new(wc.Rotation:ToObjectSpace(v2):ToOrientation())
for axis, unit in pairs(AXES) do
for _, twoPi in ipairs(TWO_PI) do
local val = orientationSpring.Value
local tgt = orientationSpring.Target
if math.abs(val[axis] - (tgt[axis] + twoPi)) < math.abs(val[axis] - tgt[axis]) then
orientationSpring.Value = orientationSpring.Value - unit * twoPi
end
end
end
local o = orientationSpring.Value
cm:PivotTo(wc * CFrame.fromOrientation(o.X, o.Y, o.Z))
end)
end
-- charm holder (the game's _charm_attachment_model): the game only toggles LocalTransparencyModifier
-- (0 with a charm, 1 without). never touch Transparency - the holder's Primary is an invisible cube.
local am = model:FindFirstChild("_charm_attachment_model", true)
if am then
local show = SC_floatCharm ~= nil
if not show then
for _, c in ipairs(workspace:GetChildren()) do
if c:IsA("Model") and c ~= model and SC_charmsFolder and SC_charmsFolder:FindFirstChild(c.Name) and not c:GetAttribute(SC_GEN_ATTR) then show = true break end
end
end
for _, d in ipairs(am:GetDescendants()) do
if d:IsA("BasePart") or d:IsA("Texture") then d.LocalTransparencyModifier = show and 0 or 1 end
end
end
end
SC_refreshFloating = function()
for _, c in ipairs(workspace:GetChildren()) do
if c:IsA("Model") and SC_floatingWeapon(c) and not c:FindFirstChildOfClass("Humanoid") and not (SC_projNames[c.Name] and not c:FindFirstChild("Body")) then pcall(SC_dressFloating, c) end
end
end
workspace.ChildAdded:Connect(function(c)
-- projectile models share the weapon's name (Assets.Projectiles.Slingshot); the floating loadout gun has a Body sub-model
if c:IsA("Model") and SC_floatingWeapon(c) and not (SC_projNames[c.Name] and not c:FindFirstChild("Body")) then
task.defer(function() task.wait(0.05) pcall(SC_dressFloating, c) end)
end
end)
workspace.ChildRemoved:Connect(function(c)
if c == SC_floatModel and SC_floatCharm then SC_floatCharm:Destroy() SC_floatCharm = nil SC_floatModel = nil end
end)
task.delay(2, SC_refreshFloating)
-- ---------- Keyper tracer (recreated from ViewModels.Sniper.Keyper.CustomTracers) ----------
-- the game only runs CustomTracers when the real Keyper viewmodel class is active. with a swapped skin the base Sniper
-- class plays the normal beam tracer, so we mute that beam and draw the Keyper neon bar ourselves.
local SC_tracerTemplate = SC_misc and SC_misc:FindFirstChild("TracerEffect")
local function SC_renderstepFor(from, to, speed, fn)
local sum = from
while true do
if speed > 0 and to < sum then fn(to) return end
if fn(sum) then return end
local t0 = tick()
SC_RS.Heartbeat:Wait()
sum = sum + speed * (tick() - t0) * 60
end
end
local function SC_keyperTracer(startPos, endPos, wrapName)
local Magnitude = (startPos - endPos).Magnitude
local Part = Instance.new("Part")
Part.CastShadow = false; Part.CanCollide = false; Part.CanTouch = false; Part.CanQuery = false; Part.Anchored = true
Part.Color = Color3.fromRGB(255, 176, 112)
Part:SetAttribute("IgnoreTransparency", true)
Part:AddTag("Wrappable")
Part:SetAttribute("WrapGroup", 3)
Part.Size = Vector3.new(0.01, 0.01, 0.01)
Part.CFrame = CFrame.new(endPos, startPos)
Part.Parent = workspace
SC_Debris:AddItem(Part, 10)
if wrapName then
Part:SetAttribute("WrapName", wrapName)
SC_CS:AddTag(Part, "WrapThis")
task.wait()
end
Part.Material = Enum.Material.Neon
Part.MaterialVariant = ""
task.spawn(function()
SC_renderstepFor(0, 100, 2, function(p)
if not Part.Parent then return true end
local v1 = p / 100
local v2 = (1 - v1) ^ 4
Part.Size = Vector3.new(0.01 + 1 * v2, 0.01 + 1 * v2, Magnitude * (1 - v1 ^ 4) - 5)
Part.CFrame = CFrame.new(endPos, startPos) * CFrame.new(0, 0, -Part.Size.Z / 2)
end)
Part:Destroy()
end)
end
local function SC_muzzlePosition()
if not SC_worldVMs then return nil end
local fp = SC_worldVMs:FindFirstChild("FirstPerson")
local holder = fp or SC_worldVMs
for _, m in ipairs(SC_worldVMs:GetDescendants()) do
if m:IsA("Model") and SC_vmWeapon(m) == as then
local sum, n = Vector3.new(), 0
for _, d in ipairs(m:GetDescendants()) do
if d:IsA("Attachment") and d.Name == "_muzzle" then sum = sum + d.WorldPosition n = n + 1 end
end
if n > 0 then return sum / n end
end
end
return nil
end
local SC_CUSTOM_TRACER = {["Keyper"] = true}
local function SC_scopeVisible()
if not SC_itemInterfaces then return false end
for _, fr in ipairs(SC_itemInterfaces:GetChildren()) do
local mouse = fr:FindFirstChild("Mouse")
local sc = mouse and mouse:FindFirstChild("Scope")
if sc and sc.Visible and fr.Visible then return true, sc end
end
return false
end
-- local shot timestamp (set by SC_noteAnim on *_shoot* animations) - tracers of OTHER players clone the same template
-- into workspace, so we only take tracers that follow our own shot and start at our own muzzle.
local function SC_envID()
local inst = k.Character
while inst and inst ~= workspace and inst ~= game do
local v = inst:GetAttribute("EnvironmentID")
if v ~= nil then return v end
inst = inst.Parent
end
return nil
end
-- Gun._LocalTracers -> GameplayUtility:GetEntitiesFromRaycast -> Utility:Raycast(pos, pos+dir, dist, whitelist, Include)
-- whitelist = CollectionService:GetTagged("RaycastWhitelist"..envID) + valid-target entity hitboxes ("EntityHitbox").
-- Include filter => the viewmodel / own character can never be hit.
local function SC_gameRaycast(origin, dir)
local wl = SC_CS:GetTagged("RaycastWhitelist" .. tostring(SC_envID() or ""))
local ch = k.Character
local myTeam = k:GetAttribute("TeamID")
for _, hb in ipairs(SC_CS:GetTagged("EntityHitbox")) do
if not (ch and hb:IsDescendantOf(ch)) then
local ent = hb
while ent and not ent:HasTag("Entity") do ent = ent.Parent end
local pl = ent and game:GetService("Players"):GetPlayerFromCharacter(ent)
if not (pl and myTeam ~= nil and pl:GetAttribute("TeamID") == myTeam) then table.insert(wl, hb) end
end
end
local params = RaycastParams.new()
params.FilterDescendantsInstances = wl
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true
local r = workspace:Raycast(origin, dir * 2000, params)
return r and r.Position or (origin + dir * 2000)
end
workspace.ChildAdded:Connect(function(inst)
if not SC_tracerTemplate or inst.Name ~= SC_tracerTemplate.Name or not inst:IsA("BasePart") then return end
local weapon = as
local gx = weapon and ai.ActiveSkins[weapon]
if not gx or not (SC_CUSTOM_TRACER[gx] or (SC_tracerColors and SC_tracerColors[gx])) then return end
-- only OUR shot: Gun.StartShooting plays Shoot1 (-> SC_lastShotT) right before _LocalTracers; other players' tracers
-- arrive from replication at any time and start at their third-person muzzle, not ours.
if tick() - (SC_lastShotT or 0) > 0.3 then return end
local a1 = inst:FindFirstChild("Attachment1")
local a0 = inst:FindFirstChild("Attachment0")
if not a1 or not a0 then return end
local cam = workspace.CurrentCamera
task.defer(function()
-- after one defer TracerEffect.Play has run its first update: Attachment1 == the game's MuzzlePosition for this shot
-- and (Attachment0 - Attachment1).Unit == the exact muzzle->hit direction. we re-run the game's own include-raycast
-- along that line to get the hit point NOW instead of waiting for the beam to travel.
if not a1.Parent or not a0.Parent then return end
local p0 = a1.WorldPosition
if (p0 - cam.CFrame.Position).Magnitude > 8 then return end -- not from our first-person muzzle -> someone else's shot
local seg = a0.WorldPosition - p0
if seg.Magnitude < 0.05 then return end
local dir = seg.Unit
-- (2026 patch) plain beam recolor for skins with a custom friendly tracer color (no Keyper template)
if not SC_CUSTOM_TRACER[gx] then
local c3 = SC_tracerColors[gx]
local col = Color3.fromRGB(c3[1], c3[2], c3[3])
for _, d in ipairs(inst:GetDescendants()) do
if d:IsA("Beam") then d.Color = ColorSequence.new(col) elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then d.Color = col end
end
return
end
-- this is the base weapon's default beam tracer: hide it, draw the skin's tracer instead
for _, d in ipairs(inst:GetDescendants()) do
if d:IsA("Beam") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Trail") then d.Enabled = false end
end
local endPos = SC_gameRaycast(p0, dir)
-- Keyper.CustomTracers: if IsAiming, wait for it to flip (FinishAiming is deferred right after the shot) + 0.06s,
-- then read GetMuzzlePosition() again; otherwise play immediately.
local startPos = p0
if SC_scopeVisible() then
task.wait(0.06)
SC_RS.Heartbeat:Wait()
startPos = SC_muzzlePosition() or p0
end
local sp = startPos + cam.CFrame.RightVector * 0.1
if (endPos - sp).Magnitude < 1 then return end
SC_keyperTracer(sp, endPos, ai.Wraps[weapon])
end)
end)
-- ---------- explosions (grenade / rpg / launcher / satchel / freeze ray / exogun / distortion / tripmine / molotov) ----------
local SC_soundGroup = nil
local function SC_snd(id, vol, pitch, parent)
local s = Instance.new("Sound")
s.SoundId = id
s.Volume = vol or 1
s.PlaybackSpeed = pitch or 1
s.RollOffMinDistance = 50
s.RollOffMaxDistance = 400
s.RollOffMode = Enum.RollOffMode.Inverse
s:SetAttribute("SC_Extra", true)
SC_applySoundGroup(s)
s.Parent = parent
s:Play()
SC_Debris:AddItem(s, 10)
return s
end
local function SC_scaleEmitter(v, s)
local kps = {}
for _, kp in ipairs(v.Size.Keypoints) do kps[#kps + 1] = NumberSequenceKeypoint.new(kp.Time, kp.Value * s, kp.Envelope * s) end
v.Size = NumberSequence.new(kps)
v.Speed = NumberRange.new(v.Speed.Min * s, v.Speed.Max * s)
v.Acceleration = v.Acceleration * s ^ 2
end
local function SC_playParticles(root)
local list = root:GetDescendants()
table.insert(list, root)
for _, v in ipairs(list) do
if v:IsA("ParticleEmitter") then
local cnt = v:GetAttribute("EmitCount") or 0
local dl = v:GetAttribute("EmitDelay") or 0
local dur = v:GetAttribute("EmitDuration") or 0
if dl > 0 then task.delay(dl, function() pcall(v.Emit, v, cnt) end) else task.spawn(function() pcall(v.Emit, v, cnt) end) end
if dur > 0 then task.defer(function() v.Enabled = true task.wait(dur) v.Enabled = false end) end
elseif v:IsA("Light") then
local b = v:GetAttribute("Brightness") or 0
local ds = v:GetAttribute("DecaySpeed") or 1
task.spawn(function()
v.Brightness = b
v.Enabled = true
local t0 = tick()
local dur = 1 / (10 * ds) * 100 / 60
while tick() - t0 < dur and v.Parent do
v.Brightness = b * (1 - (tick() - t0) / dur)
SC_RS.RenderStepped:Wait()
end
if v.Parent then v.Brightness = 0 v.Enabled = false end
end)
end
end
end
local function SC_makeHolder(pos, orient)
local p = Instance.new("Part")
p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Anchored = true; p.Transparency = 1
p.Size = Vector3.new(1, 1, 1)
p.CFrame = orient and (CFrame.new(pos) * CFrame.fromOrientation(1.5707963267948966, 1.5707963267948966, 0)) or CFrame.new(pos)
p.Parent = workspace
SC_Debris:AddItem(p, 6)
return p
end
local function SC_playSkinExplosion(cfg, pos, radius)
local holder
if cfg.E and SC_misc then
local src = SC_misc:FindFirstChild(cfg.E)
if src then
if cfg.M == "attachment" then
local att = src:FindFirstChild("Attachment") or src:FindFirstChildOfClass("Attachment")
holder = SC_makeHolder(pos, cfg.O)
if att then
local c = att:Clone()
for _, v in ipairs(c:GetChildren()) do if v:IsA("ParticleEmitter") then SC_scaleEmitter(v, radius / cfg.S) end end
local pl = c:FindFirstChildOfClass("PointLight")
if pl then pl.Range = radius * 2 end
c.Parent = holder
SC_playParticles(c)
end
elseif cfg.M == "children" then
holder = SC_makeHolder(pos, cfg.O)
for _, v in ipairs(src:GetChildren()) do v:Clone().Parent = holder end
for _, v in ipairs(holder:GetDescendants()) do if v:IsA("ParticleEmitter") then SC_scaleEmitter(v, radius / cfg.S) end end
SC_playParticles(holder)
else -- "part": whole part cloned
holder = src:Clone()
holder.CFrame = CFrame.new(pos)
holder.Parent = workspace
SC_Debris:AddItem(holder, 6)
local att = holder:FindFirstChild("Attachment")
for _, v in ipairs(holder:GetDescendants()) do if v:IsA("ParticleEmitter") then SC_scaleEmitter(v, radius / cfg.S) end end
SC_playParticles(att or holder)
end
end
end
if not holder then holder = SC_makeHolder(pos, false) end
if cfg.D then
for _, d in ipairs(cfg.D) do
local vol = d[2] + d[3] * math.random()
local pitch = d[4] + d[5] * math.random()
if cfg.R then
for i = 0, cfg.R - 1 do task.delay(i * (cfg.RD or 0.2), function() if holder.Parent then SC_snd(d[1], vol, d[4] + d[5] * math.random(), holder) end end) end
else
SC_snd(d[1], vol, pitch, holder)
end
end
end
if cfg.P then
for i = 1, cfg.PC or 1 do
task.delay(0, function() if holder.Parent then SC_snd(cfg.P[math.random(#cfg.P)], cfg.PV or 1, cfg.PP[1] + cfg.PP[2] * math.random(), holder) end end)
end
end
if cfg.RX then
local ex = Instance.new("Explosion")
ex.BlastRadius = radius; ex.BlastPressure = 0; ex.ExplosionType = Enum.ExplosionType.NoCraters; ex.Position = pos; ex.Parent = workspace
SC_Debris:AddItem(ex, 5)
end
return holder
end
-- explosions we need to replace are created by the game as (a) invisible Parts with the base explosion sound, or (b) named
-- Misc parts (e.g. "ExogunExplosionParticles") cloned into workspace. we detect both and swap them for the skin version.
local SC_BASE_SND = {
["rbxassetid://13455969017"] = true, -- Grenade/RPG/GL/Satchel default
["rbxassetid://17167035482"] = true, -- Molotov
["rbxassetid://18429092842"] = true, -- Freeze Ray
["rbxassetid://17245106793"] = true, -- Exogun
["rbxassetid://97822830667649"] = true, -- Distortion
["rbxassetid://11984351"] = true, -- Tripmine
["rbxassetid://11984254"] = true,
}
local SC_BASE_PARTNAME = {ExogunExplosionParticles = "Exogun", DistortionExplosionParticles = "Distortion", FreezeRayExplosionEffect = "Freeze Ray", SubspaceTripmineExplosion = "Subspace Tripmine"}
local SC_baseRadius = {Grenade = 16, Molotov = 16, Satchel = 12, ["Subspace Tripmine"] = 12, RPG = 16, ["Grenade Launcher"] = 14, Exogun = 6.28, ["Freeze Ray"] = 16, Distortion = 4}
local SC_recentExpl = {}
local function SC_activeExplosionSkin()
-- which of our skinned explosive weapons is currently held (or was held very recently, projectiles fly after unequip)
local w = as
local gx = w and ai.ActiveSkins[w]
local cfg = gx and SC_EXPL[gx]
if cfg and cfg.B == w then return w, gx, cfg end
local best, bt = nil, 0
for weapon, t in pairs(SC_recentExpl) do
if tick() - t < 20 and t > bt then best, bt = weapon, t end
end
if best then
local g2 = ai.ActiveSkins[best]
local c2 = g2 and SC_EXPL[g2]
if c2 then return best, g2, c2 end
end
return nil
end
-- track last-held weapons for late detonations
task.spawn(function()
local fp = SC_worldVMs and (SC_worldVMs:FindFirstChild("FirstPerson") or SC_worldVMs:WaitForChild("FirstPerson", 30))
if not fp then return end
fp.ChildAdded:Connect(function(m) local w = SC_vmWeapon(m) if w and SC_baseRadius[w] then SC_recentExpl[w] = tick() end end)
fp.ChildRemoved:Connect(function(m) local w = SC_vmWeapon(m) if w and SC_baseRadius[w] then SC_recentExpl[w] = tick() end end)
end)
local SC_mutedExpl = setmetatable({}, {__mode = "k"})
local function SC_muteDefault(holder)
if SC_mutedExpl[holder] then return end
SC_mutedExpl[holder] = true
for _, d in ipairs(holder:GetDescendants()) do
if d:IsA("ParticleEmitter") then d.Enabled = false d:Clear() elseif d:IsA("Light") then d.Enabled = false d.Brightness = 0 elseif d:IsA("Sound") and not d:GetAttribute("SC_Extra") then d.Volume = 0 d:Stop() end
end
holder.DescendantAdded:Connect(function(d)
if d:IsA("ParticleEmitter") then d.Enabled = false task.defer(function() d:Clear() end) elseif d:IsA("Light") then d.Enabled = false elseif d:IsA("Sound") and not d:GetAttribute("SC_Extra") then d.Volume = 0 task.defer(function() d:Stop() end) end
end)
end
local function SC_handleExplosionHolder(holder, weaponHint)
local weapon, gx, cfg = SC_activeExplosionSkin()
if weaponHint then
local g2 = ai.ActiveSkins[weaponHint]
local c2 = g2 and SC_EXPL[g2]
if c2 then weapon, gx, cfg = weaponHint, g2, c2 end
end
if not cfg then return end
if cfg.N then return end -- nuke: handled by game already
if cfg.B ~= weapon then return end
if cfg.DV then
-- keeps default visual+sound but adds the skin's own sound layer (e.g. Frozen Grenade)
if cfg.D then for _, d in ipairs(cfg.D) do SC_snd(d[1], d[2] + d[3] * math.random(), d[4] + d[5] * math.random(), holder) end end
return
end
if cfg.B == "Molotov" then
-- molotov: the game already picks MolotovExplosionEffects[skin] via our name swap; only add the extra skin sound
if cfg.D then for _, d in ipairs(cfg.D) do SC_snd(d[1], d[2] + d[3] * math.random(), d[4] + d[5] * math.random(), holder) end end
return
end
local radius = SC_baseRadius[weapon] or 16
if cfg.A then
-- add-only: game's base effect stays, we add the extra sound layer
if cfg.D then for _, d in ipairs(cfg.D) do SC_snd(d[1], d[2] + d[3] * math.random(), d[4] + d[5] * math.random(), holder) end end
return
end
SC_muteDefault(holder)
SC_playSkinExplosion(cfg, holder.Position, radius)
end
workspace.ChildAdded:Connect(function(inst)
if not inst:IsA("BasePart") then return end
local hint = SC_BASE_PARTNAME[inst.Name]
if hint then
task.defer(SC_handleExplosionHolder, inst, hint)
return
end
if inst.Name ~= "Part" or inst.Transparency < 1 then return end
-- invisible explosion holder: wait for its sound child
local c
c = inst.ChildAdded:Connect(function(ch)
if ch:IsA("Sound") and SC_BASE_SND[ch.SoundId] and not ch:GetAttribute("SC_Extra") then
c:Disconnect()
SC_handleExplosionHolder(inst, nil)
end
end)
task.delay(1, function() if c.Connected then c:Disconnect() end end)
end)
-- (2026 patch) world-positioned skin sounds: Maul slam, Paintball splat, Flashbang flash, Tripmine hide
workspace.DescendantAdded:Connect(function(inst)
if not inst:IsA("Sound") or inst:GetAttribute("SC_Extra") then return end
local sid = inst.SoundId
local w = as
local gx = w and ai.ActiveSkins[w]
if not gx then return end
if sid == "rbxassetid://72483809453170" or sid == "rbxassetid://129922197154277" then
local s = SC_SLAM and SC_SLAM[gx]
if not s then return end
if s.volScale and s.volScale ~= 1 then inst.Volume = inst.Volume * s.volScale end
if sid == "rbxassetid://72483809453170" and s.D then
for _, e in ipairs(s.D) do SC_snd(e[1], e[2] + (e[3] or 0) * math.random(), e[4] + (e[5] or 0) * math.random(), inst.Parent) end
end
elseif sid == "rbxassetid://14778230670" then
local f = SC_flashTbl and SC_flashTbl[gx]
if f then
if f.mode == "replace" then inst.SoundId = f.id inst.Volume = f.vol
else SC_snd(f.id, f.vol, 1, inst.Parent) end
end
elseif sid == "rbxassetid://11956590" then
if gx == "Don't Press" then inst.SoundId = "rbxassetid://17675605394" inst.PlaybackSpeed = 1.25 end
else
local ws = SC_worldSwapTbl and SC_worldSwapTbl[gx] and SC_worldSwapTbl[gx][sid]
if ws then inst.SoundId = ws.id inst.Volume = ws.vol inst.PlaybackSpeed = ws.pitch + (ws.pitchRand or 0) * math.random() end
end
end)

end -- SC ui_logic scope
local function dl()
if ar then return ar end
local fd, gc = pcall(function()
return k
:WaitForChild("PlayerScripts", 3)
:WaitForChild("Modules", 3)
:WaitForChild("ClientReplicatedClasses", 3)
:WaitForChild("ClientFighter", 3)
:WaitForChild("ClientItem", 3)
end)
if fd and gc then ar = gc end
return ar
end
local function fv(ix)
for k in next, az do az[k] = nil end
if not ix then return end
local gx = ai.ActiveSkins[ix]
if not gx then return end
local gf = ag[gx]
if not gf then return end
for base, fw in next, gf do az[base] = fw end
end
local function fk(et)
local cc = dl()
if not cc then return end
for _, fc in next, cc:GetChildren() do
if fc:IsA("Sound") then
local fw = et[fc.SoundId]
if fw then fc.SoundId = fw end
end
end
end
local function bv(it, fx)
local gd = {}
for base, sk in next, fx do gd[sk] = base end
ge[it] = gd
return gd
end
local function db()
if aw then return end
local cc = dl()
if not cc then return end
aw = cc.ChildAdded:Connect(function(fc)
if fc:IsA("Sound") then SC_onSound(fc, as, az) end
end)
-- (2026 patch) hitmarker skins (sounds spawn under ItemInterface, a descendant of ClientItem)
cc.DescendantAdded:Connect(function(fc)
if not fc:IsA("Sound") or fc:GetAttribute("SC_Extra") then return end
local w = as
local sid = fc.SoundId
local isHead = (sid == "rbxassetid://16537449730")
local isBody = (sid == "rbxassetid://13110130082")
if (isHead or isBody) and SCF_onHitmarker then SCF_onHitmarker(w) end
local gx = w and ai.ActiveSkins[w]
local hm = gx and SC_hitmarker and SC_hitmarker[gx]
if not hm then return end
if not (isHead or isBody) then return end
if hm.mode == "replaceNonHead" and isBody then
fc.SoundId = hm.id
fc.Volume = hm.vol or 1.5
fc.PlaybackSpeed = (hm.pitch or 1) + (hm.pitchRand or 0) * math.random()
elseif hm.mode == "add" and hm.extra then
for _, e in ipairs(hm.extra) do
if (not e.headshot) or isHead then
local c = Instance.new("Sound")
c.SoundId = e.id
c.Volume = e.vol or 1
c.PlaybackSpeed = (e.pitch or 1) + (e.pitchRand or 0) * math.random()
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
c.Parent = fc.Parent
task.defer(function() pcall(function() c:Play() end) end)
SC_Debris:AddItem(c, 5)
end
end
end
end)
end
local function hk()
task.spawn(function()
local di = at
if not di then
local ih = workspace:FindFirstChild("ViewModels") or workspace:WaitForChild("ViewModels", 10)
if not ih then return end
di = ih:FindFirstChild("FirstPerson") or ih:WaitForChild("FirstPerson", 10)
if not di then return end
at = di
end
local function fj(ey)
if string.sub(ey, 1, av) ~= au then return nil end
local ga = string.sub(ey, av + 1)
return string.match(ga, "^(.+) %- .+$")
end
di.ChildAdded:Connect(function(bz)
local iz = fj(bz.Name)
if not iz then return end
as = iz
fv(iz)
fk(az)
end)
di.ChildRemoved:Connect(function(bz)
local iz = fj(bz.Name)
if iz then SC_stopAllExtras(iz) end
if iz == as then
as = nil
for k in next, az do az[k] = nil end
end
end)
for _, bz in next, di:GetChildren() do
local iz = fj(bz.Name)
if iz then
as = iz
fv(iz)
break
end
end
end)
end
task.spawn(function()
dl()
db()
hk()
end)
bk = function(it, gx, cy)
if cy and gx then
local fx = ag[gx]
if not fx then return end
bv(it, fx)
if as == it then
fv(it)
fk(az)
end
else
local fx = gx and ag[gx]
if fx then
if as == it then
local gd = ge[it] or bv(it, fx)
fk(gd)
for k in next, az do az[k] = nil end
end
ge[it] = nil
end
end
end
local function gu(ew, ev)
local cn = 0
for _, v in ipairs(ew:GetDescendants()) do
if (v:IsA("MeshPart") or v:IsA("BasePart") or v:IsA("Part")) and not string.find(string.lower(v.Name), "primary") then
v.Material = Enum.Material[ev]
cn = cn + 1
end
end
return cn
end
local function gw(ew, ic)
local cn = 0
for _, v in ipairs(ew:GetDescendants()) do
if (v:IsA("MeshPart") or v:IsA("BasePart") or v:IsA("Part")) and not string.find(string.lower(v.Name), "primary") then
v.Transparency = ic / 100
cn = cn + 1
end
end
return cn
end
local function ia()
if not ai.MaterialEnabled then return end
local id = ReplicatedStorage.Assets.Temp.ViewModels
for _, ih in ipairs(id:GetChildren()) do
if string.find(ih.Name, m .. " -", 1, true) == 1 then
local ig = ih:FindFirstChild("ItemVisual")
if ig then
gu(ig, ai.CurrentMaterial)
gw(ig, ai.Transparency)
end
end
end
end
local function gg()
Lighting.GlobalShadows = false
Lighting.FogEnd = 100000
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(178, 178, 178)
Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
for _, effect in ipairs(Lighting:GetChildren()) do
if effect:IsA("PostEffect") or effect:IsA("BlurEffect") or effect:IsA("SunRaysEffect")
or effect:IsA("ColorCorrectionEffect") or effect:IsA("BloomEffect") or effect:IsA("DepthOfFieldEffect") then
effect.Enabled = false
end
end
workspace.Terrain.WaterWaveSize = 0
workspace.Terrain.WaterWaveSpeed = 0
workspace.Terrain.WaterReflectance = 0
workspace.Terrain.WaterTransparency = 0
workspace.StreamingEnabled = true
local ds = UserSettings():GetService("UserGameSettings")
ds.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
settings().Rendering.QualityLevel = 1
settings().Rendering.EnableFRM = false
settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Disabled
settings().Physics.AllowSleep = true
for _, v in ipairs(workspace:GetDescendants()) do
local cd = v.ClassName
if v:IsA("BasePart") then
v.CastShadow = false
if cd == "MeshPart" then
v.RenderFidelity = Enum.RenderFidelity.Automatic
v.TextureID = ""
end
elseif cd == "Texture" or cd == "Decal" then
v.Transparency = 1
elseif cd == "ParticleEmitter" or cd == "Trail" or cd == "Beam"
or cd == "BillboardGui" or cd == "SurfaceGui" then
v.Enabled = false
end
end
end
task.defer(function()
task.wait(1)
for it, gx in pairs(ai.ActiveSkins) do
bj(it, gx, true)
end
if ai.MaterialEnabled then
ia()
end
hl()
task.spawn(function()
while true do
task.wait(3)
local pg = k:FindFirstChild("PlayerGui")
local mg = pg and pg:FindFirstChild("MainGui")
local mf = mg and mg:FindFirstChild("MainFrame")
local eq = mf and mf:FindFirstChild("Equipment")
if eq and eq.Visible then
for it, gx in pairs(ai.ActiveSkins) do
hy(it, gx)
hx(it, gx)
end
end
end
end)
end)
local b = {}
do
b["assaultrifle_ak47_shoot1"] = "rbxassetid://13010911854"
b["assaultrifle_akey47_equip"] = "rbxassetid://13010870236"
b["assaultrifle_akey47_inspect"] = "rbxassetid://13010893629"
b["assaultrifle_akey47_reload"] = "rbxassetid://13010900962"
b["assaultrifle_akey47_shoot1"] = "rbxassetid://13010911854"
b["assaultrifle_aug_equip"] = "rbxassetid://18875555761"
b["assaultrifle_aug_idle"] = "rbxassetid://18875814511"
b["assaultrifle_aug_inspect"] = "rbxassetid://18875805841"
b["assaultrifle_aug_reload"] = "rbxassetid://18887149414"
b["assaultrifle_aug_shoot1"] = "rbxassetid://18875560888"
b["assaultrifle_aug_sprint"] = "rbxassetid://18875820949"
b["assaultrifle_augmentedrifle_equip"] = "rbxassetid://18875555761"
b["assaultrifle_augmentedrifle_idle"] = "rbxassetid://18875814511"
b["assaultrifle_augmentedrifle_inspect"] = "rbxassetid://18875805841"
b["assaultrifle_augmentedrifle_reload"] = "rbxassetid://18887149414"
b["assaultrifle_augmentedrifle_shoot1"] = "rbxassetid://18875560888"
b["assaultrifle_augmentedrifle_sprint"] = "rbxassetid://18875820949"
b["assaultrifle_boneclawrifle_shoot1"] = "rbxassetid://13010911854"
b["assaultrifle_drumgun_equip"] = "rbxassetid://113547428826965"
b["assaultrifle_drumgun_idle"] = "rbxassetid://102761331433561"
b["assaultrifle_drumgun_inspect"] = "rbxassetid://136686405315688"
b["assaultrifle_drumgun_reload"] = "rbxassetid://137086406367920"
b["assaultrifle_drumgun_shoot1"] = "rbxassetid://114667858672789"
b["assaultrifle_drumgun_sprint"] = "rbxassetid://136149905686215"
b["assaultrifle_equip"] = "rbxassetid://13010870236"
b["assaultrifle_gingerbreadaug_equip"] = "rbxassetid://18875555761"
b["assaultrifle_gingerbreadaug_idle"] = "rbxassetid://18875814511"
b["assaultrifle_gingerbreadaug_inspect"] = "rbxassetid://18875805841"
b["assaultrifle_gingerbreadaug_reload"] = "rbxassetid://18887149414"
b["assaultrifle_gingerbreadaug_shoot1"] = "rbxassetid://18875560888"
b["assaultrifle_gingerbreadaug_sprint"] = "rbxassetid://18875820949"
b["assaultrifle_gingerbreadaugmentedrifle_equip"] = "rbxassetid://18875555761"
b["assaultrifle_gingerbreadaugmentedrifle_idle"] = "rbxassetid://18875814511"
b["assaultrifle_gingerbreadaugmentedrifle_inspect"] = "rbxassetid://18875805841"
b["assaultrifle_gingerbreadaugmentedrifle_reload"] = "rbxassetid://18887149414"
b["assaultrifle_gingerbreadaugmentedrifle_shoot1"] = "rbxassetid://18875560888"
b["assaultrifle_gingerbreadaugmentedrifle_sprint"] = "rbxassetid://18875820949"
b["assaultrifle_idle"] = "rbxassetid://13010885336"
b["assaultrifle_inspect"] = "rbxassetid://13010893629"
b["assaultrifle_pearlrifle_shoot1"] = "rbxassetid://13010911854"
b["assaultrifle_reload"] = "rbxassetid://13010900962"
b["assaultrifle_shoot1"] = "rbxassetid://13010911854"
b["assaultrifle_sprint"] = "rbxassetid://13010904196"
b["assaultrifle_tommygun_equip"] = "rbxassetid://113547428826965"
b["assaultrifle_tommygun_equip_empty"] = "rbxassetid://116998046735700"
b["assaultrifle_tommygun_idle"] = "rbxassetid://102761331433561"
b["assaultrifle_tommygun_idle_empty"] = "rbxassetid://110157627168165"
b["assaultrifle_tommygun_inspect"] = "rbxassetid://136686405315688"
b["assaultrifle_tommygun_inspect_empty"] = "rbxassetid://86375930369491"
b["assaultrifle_tommygun_reload"] = "rbxassetid://137086406367920"
b["assaultrifle_tommygun_reload_empty"] = "rbxassetid://113855213548942"
b["assaultrifle_tommygun_shoot1"] = "rbxassetid://114667858672789"
b["assaultrifle_tommygun_shoot_final"] = "rbxassetid://124757946965274"
b["assaultrifle_tommygun_sprint"] = "rbxassetid://136149905686215"
b["assaultrifle_tommygun_sprint_empty"] = "rbxassetid://93115674719850"
b["battleaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_balloonaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_balloonaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_balloonaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_banaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_banaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_banaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_ceruleanaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_ceruleanaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_ceruleanaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_equip"] = "rbxassetid://85516047468034"
b["battleaxe_idle"] = "rbxassetid://108689983824240"
b["battleaxe_inspect"] = "rbxassetid://129465959541316"
b["battleaxe_keyttleaxe_attack1"] = "rbxassetid://118334586871272"
b["battleaxe_keyttleaxe_attack2"] = "rbxassetid://102851800593489"
b["battleaxe_keyttleaxe_equip"] = "rbxassetid://134736048588578"
b["battleaxe_keyttleaxe_idle"] = "rbxassetid://94042066486965"
b["battleaxe_keyttleaxe_inspect"] = "rbxassetid://94531213270822"
b["battleaxe_keyttleaxe_spinattack"] = "rbxassetid://83184654306176"
b["battleaxe_keyttleaxe_sprint"] = "rbxassetid://75970043519488"
b["battleaxe_mimicaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_mimicaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_mimicaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_nordicaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_nordicaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_nordicaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_sprint"] = "rbxassetid://83723974708797"
b["battleaxe_theshred_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_theshred_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_theshred_inspect"] = "rbxassetid://119530424313850"
b["battleaxe_theshred_spinattack"] = "rbxassetid://88842201450798"
b["battleaxe_tikiaxe_attack1"] = "rbxassetid://109733633551931"
b["battleaxe_tikiaxe_attack2"] = "rbxassetid://73035390792843"
b["battleaxe_tikiaxe_equip"] = "rbxassetid://85516047468034"
b["battleaxe_tikiaxe_spinattack"] = "rbxassetid://88842201450798"
b["bow_balloonbow_charge_release"] = "rbxassetid://13676498915"
b["bow_balloonbow_equip"] = "rbxassetid://13642496052"
b["bow_balloonbow_reload"] = "rbxassetid://13642520989"
b["bow_balloonbow_shoot1"] = "rbxassetid://13642513747"
b["bow_batbow_charge_release"] = "rbxassetid://13676498915"
b["bow_batbow_equip"] = "rbxassetid://13642496052"
b["bow_batbow_shoot1"] = "rbxassetid://13642513747"
b["bow_belovedbow_charge_release"] = "rbxassetid://13676498915"
b["bow_belovedbow_equip"] = "rbxassetid://13642496052"
b["bow_belovedbow_shoot1"] = "rbxassetid://13642513747"
b["bow_charge"] = "rbxassetid://13676489206"
b["bow_charge_loop"] = "rbxassetid://13676495796"
b["bow_charge_release"] = "rbxassetid://13676498915"
b["bow_dreambow_charge_release"] = "rbxassetid://13676498915"
b["bow_dreambow_equip"] = "rbxassetid://13642496052"
b["bow_dreambow_shoot1"] = "rbxassetid://13642513747"
b["bow_equip"] = "rbxassetid://13642496052"
b["bow_frostbitebow_charge_release"] = "rbxassetid://13676498915"
b["bow_frostbitebow_equip"] = "rbxassetid://13642496052"
b["bow_frostbitebow_shoot1"] = "rbxassetid://13642513747"
b["bow_idle"] = "rbxassetid://13642501577"
b["bow_inspect"] = "rbxassetid://13642509258"
b["bow_keybow_charge"] = "rbxassetid://131280856943088"
b["bow_keybow_charge_loop"] = "rbxassetid://122553378232337"
b["bow_keybow_charge_release"] = "rbxassetid://119256598220992"
b["bow_keybow_equip"] = "rbxassetid://136030150879596"
b["bow_keybow_idle"] = "rbxassetid://74371389482037"
b["bow_keybow_inspect"] = "rbxassetid://139932086040651"
b["bow_keybow_inspect_empty"] = "rbxassetid://130279781816659"
b["bow_keybow_inspect_rare"] = "rbxassetid://91971620850946"
b["bow_keybow_reload"] = "rbxassetid://133326669224875"
b["bow_keybow_shoot1"] = "rbxassetid://125660443379764"
b["bow_keybow_sprint"] = "rbxassetid://99840869142012"
b["bow_palmbow_charge_release"] = "rbxassetid://13676498915"
b["bow_palmbow_equip"] = "rbxassetid://13642496052"
b["bow_palmbow_shoot1"] = "rbxassetid://13642513747"
b["bow_ravenbow_equip"] = "rbxassetid://13642496052"
b["bow_reload"] = "rbxassetid://13642520989"
b["bow_shoot1"] = "rbxassetid://13642513747"
b["bow_sprint"] = "rbxassetid://13642505018"
b["burstrifle_aquaburst_shoot1"] = "rbxassetid://13204428113"
b["burstrifle_bullpupburst_equip"] = "rbxassetid://127566905137304"
b["burstrifle_bullpupburst_idle"] = "rbxassetid://140530564891164"
b["burstrifle_bullpupburst_inspect"] = "rbxassetid://103143768895353"
b["burstrifle_bullpupburst_reload"] = "rbxassetid://106301555292110"
b["burstrifle_bullpupburst_shoot1"] = "rbxassetid://131175568572355"
b["burstrifle_bullpupburst_sprint"] = "rbxassetid://110139628545829"
b["burstrifle_electrorifle_reload"] = "rbxassetid://13204413250"
b["burstrifle_electrorifle_shoot1"] = "rbxassetid://13204428113"
b["burstrifle_equip"] = "rbxassetid://13204376695"
b["burstrifle_famas_equip"] = "rbxassetid://127566905137304"
b["burstrifle_famas_idle"] = "rbxassetid://140530564891164"
b["burstrifle_famas_inspect"] = "rbxassetid://103143768895353"
b["burstrifle_famas_reload"] = "rbxassetid://106301555292110"
b["burstrifle_famas_reload_empty"] = "rbxassetid://137052028272348"
b["burstrifle_famas_shoot1"] = "rbxassetid://131175568572355"
b["burstrifle_famas_sprint"] = "rbxassetid://110139628545829"
b["burstrifle_idle"] = "rbxassetid://13204384262"
b["burstrifle_inspect"] = "rbxassetid://13204401654"
b["burstrifle_keystrifle_equip"] = "rbxassetid://105402901613987"
b["burstrifle_keystrifle_idle"] = "rbxassetid://93156459127482"
b["burstrifle_keystrifle_inspect"] = "rbxassetid://130335149853469"
b["burstrifle_keystrifle_reload"] = "rbxassetid://73026124060302"
b["burstrifle_keystrifle_shoot1"] = "rbxassetid://93585501212722"
b["burstrifle_keystrifle_sprint"] = "rbxassetid://123663852199231"
b["burstrifle_pineburst_shoot1"] = "rbxassetid://13204428113"
b["burstrifle_pixelburst_equip"] = "rbxassetid://96027715467221"
b["burstrifle_pixelburst_idle"] = "rbxassetid://77419114573216"
b["burstrifle_pixelburst_inspect"] = "rbxassetid://89127204291789"
b["burstrifle_pixelburst_reload"] = "rbxassetid://118150505413279"
b["burstrifle_pixelburst_shoot1"] = "rbxassetid://118071222377726"
b["burstrifle_pixelburst_sprint"] = "rbxassetid://104805713538359"
b["burstrifle_reload"] = "rbxassetid://13204413250"
b["burstrifle_sandbullpupburst_equip"] = "rbxassetid://127566905137304"
b["burstrifle_sandbullpupburst_idle"] = "rbxassetid://140530564891164"
b["burstrifle_sandbullpupburst_inspect"] = "rbxassetid://103143768895353"
b["burstrifle_sandbullpupburst_reload"] = "rbxassetid://106301555292110"
b["burstrifle_sandbullpupburst_shoot1"] = "rbxassetid://131175568572355"
b["burstrifle_sandbullpupburst_sprint"] = "rbxassetid://110139628545829"
b["burstrifle_sandfamas_equip"] = "rbxassetid://127566905137304"
b["burstrifle_sandfamas_idle"] = "rbxassetid://140530564891164"
b["burstrifle_sandfamas_inspect"] = "rbxassetid://103143768895353"
b["burstrifle_sandfamas_reload"] = "rbxassetid://106301555292110"
b["burstrifle_sandfamas_reload_empty"] = "rbxassetid://137052028272348"
b["burstrifle_sandfamas_shoot1"] = "rbxassetid://131175568572355"
b["burstrifle_sandfamas_sprint"] = "rbxassetid://110139628545829"
b["burstrifle_shoot1"] = "rbxassetid://13204428113"
b["burstrifle_spectralburst_shoot1"] = "rbxassetid://13204428113"
b["burstrifle_sprint"] = "rbxassetid://13204420463"
b["chainsaw_attack1"] = "rbxassetid://13592837146"
b["chainsaw_attack2"] = "rbxassetid://13592839019"
b["chainsaw_buzzsaw_attack1"] = "rbxassetid://115238100942031"
b["chainsaw_buzzsaw_attack2"] = "rbxassetid://106271546194776"
b["chainsaw_buzzsaw_equip"] = "rbxassetid://104765805760754"
b["chainsaw_buzzsaw_hold_finish"] = "rbxassetid://84141669226809"
b["chainsaw_buzzsaw_hold_loop"] = "rbxassetid://71978100155149"
b["chainsaw_buzzsaw_hold_start"] = "rbxassetid://72813856622105"
b["chainsaw_buzzsaw_idle"] = "rbxassetid://84690854234268"
b["chainsaw_buzzsaw_inspect"] = "rbxassetid://125038435858226"
b["chainsaw_buzzsaw_sprint"] = "rbxassetid://110960686996071"
b["chainsaw_equip"] = "rbxassetid://13592814661"
b["chainsaw_festivebuzzsaw_attack1"] = "rbxassetid://115238100942031"
b["chainsaw_festivebuzzsaw_attack2"] = "rbxassetid://106271546194776"
b["chainsaw_festivebuzzsaw_equip"] = "rbxassetid://104765805760754"
b["chainsaw_festivebuzzsaw_hold_finish"] = "rbxassetid://84141669226809"
b["chainsaw_festivebuzzsaw_hold_loop"] = "rbxassetid://71978100155149"
b["chainsaw_festivebuzzsaw_hold_start"] = "rbxassetid://72813856622105"
b["chainsaw_festivebuzzsaw_idle"] = "rbxassetid://84690854234268"
b["chainsaw_festivebuzzsaw_inspect"] = "rbxassetid://125038435858226"
b["chainsaw_festivebuzzsaw_sprint"] = "rbxassetid://110960686996071"
b["chainsaw_handsaws_attack1"] = "rbxassetid://18768589465"
b["chainsaw_handsaws_attack2"] = "rbxassetid://18768596653"
b["chainsaw_handsaws_equip"] = "rbxassetid://18768563958"
b["chainsaw_handsaws_hold_finish"] = "rbxassetid://18768647131"
b["chainsaw_handsaws_hold_loop"] = "rbxassetid://18768640190"
b["chainsaw_handsaws_hold_start"] = "rbxassetid://18768627836"
b["chainsaw_handsaws_idle"] = "rbxassetid://18768614714"
b["chainsaw_handsaws_inspect"] = "rbxassetid://18768601757"
b["chainsaw_handsaws_sprint"] = "rbxassetid://18769286361"
b["chainsaw_hold_finish"] = "rbxassetid://13592854657"
b["chainsaw_hold_loop"] = "rbxassetid://13592852203"
b["chainsaw_hold_start"] = "rbxassetid://13592848848"
b["chainsaw_idle"] = "rbxassetid://13592826733"
b["chainsaw_inspect"] = "rbxassetid://13592833402"
b["chainsaw_megadrill_attack1"] = "rbxassetid://91522107959844"
b["chainsaw_megadrill_attack2"] = "rbxassetid://124800571097886"
b["chainsaw_megadrill_equip"] = "rbxassetid://138372275073193"
b["chainsaw_megadrill_hold_finish"] = "rbxassetid://71679978204304"
b["chainsaw_megadrill_hold_loop"] = "rbxassetid://114437991323948"
b["chainsaw_megadrill_hold_start"] = "rbxassetid://133316959169350"
b["chainsaw_megadrill_idle"] = "rbxassetid://140629755205961"
b["chainsaw_megadrill_inspect"] = "rbxassetid://100278468126849"
b["chainsaw_megadrill_sprint"] = "rbxassetid://97696205442716"
b["chainsaw_sprint"] = "rbxassetid://13592830532"
b["crossbow_archcrossbow_equip"] = "rbxassetid://75912270381788"
b["crossbow_archcrossbow_idle"] = "rbxassetid://139012099919554"
b["crossbow_archcrossbow_inspect"] = "rbxassetid://76999540737871"
b["crossbow_archcrossbow_inspect_empty"] = "rbxassetid://117878629142097"
b["crossbow_archcrossbow_reload"] = "rbxassetid://107693118046922"
b["crossbow_archcrossbow_shoot1"] = "rbxassetid://133769779992853"
b["crossbow_archcrossbow_sprint"] = "rbxassetid://75736189275330"
b["crossbow_campfirecrossbow_equip"] = "rbxassetid://112687956509295"
b["crossbow_equip"] = "rbxassetid://112687956509295"
b["crossbow_frostbitecrossbow_equip"] = "rbxassetid://112687956509295"
b["crossbow_frostbitecrossbow_reload"] = "rbxassetid://110216216870037"
b["crossbow_frostbitecrossbow_shoot1"] = "rbxassetid://70595132902958"
b["crossbow_harpooncrossbow_equip"] = "rbxassetid://113634615351386"
b["crossbow_harpooncrossbow_idle"] = "rbxassetid://100027877564133"
b["crossbow_harpooncrossbow_inspect"] = "rbxassetid://75870947119848"
b["crossbow_harpooncrossbow_reload"] = "rbxassetid://99318049380818"
b["crossbow_harpooncrossbow_shoot1"] = "rbxassetid://89736046636380"
b["crossbow_harpooncrossbow_sprint"] = "rbxassetid://97248315287958"
b["crossbow_idle"] = "rbxassetid://104427457349511"
b["crossbow_inspect"] = "rbxassetid://133850935692254"
b["crossbow_pixelcrossbow_equip"] = "rbxassetid://103643750042150"
b["crossbow_pixelcrossbow_idle"] = "rbxassetid://106311811493877"
b["crossbow_pixelcrossbow_inspect"] = "rbxassetid://71813324759745"
b["crossbow_pixelcrossbow_reload"] = "rbxassetid://92452742658438"
b["crossbow_pixelcrossbow_shoot1"] = "rbxassetid://98701983274324"
b["crossbow_pixelcrossbow_sprint"] = "rbxassetid://76742496944263"
b["crossbow_reload"] = "rbxassetid://110216216870037"
b["crossbow_shoot1"] = "rbxassetid://70595132902958"
b["crossbow_spidercrossbow_equip"] = "rbxassetid://113634615351386"
b["crossbow_spidercrossbow_idle"] = "rbxassetid://100027877564133"
b["crossbow_spidercrossbow_inspect"] = "rbxassetid://75870947119848"
b["crossbow_spidercrossbow_reload"] = "rbxassetid://99318049380818"
b["crossbow_spidercrossbow_shoot1"] = "rbxassetid://89736046636380"
b["crossbow_spidercrossbow_sprint"] = "rbxassetid://97248315287958"
b["crossbow_sprint"] = "rbxassetid://77438855428730"
b["crossbow_violincrossbow_idle"] = "rbxassetid://115670597903376"
b["crossbow_violincrossbow_inspect_rare"] = "rbxassetid://109479622157514"
b["crossbow_violincrossbow_reload"] = "rbxassetid://110216216870037"
b["crossbow_violincrossbow_shoot1"] = "rbxassetid://70595132902958"
b["daggers_aces_equip"] = "rbxassetid://129248911141724"
b["daggers_aces_reload"] = "rbxassetid://129248911141724"
b["daggers_aces_shoot1"] = "rbxassetid://136507313237137"
b["daggers_aces_shoot2"] = "rbxassetid://91782309305074"
b["daggers_batdaggers_shoot1"] = "rbxassetid://136507313237137"
b["daggers_batdaggers_shoot2"] = "rbxassetid://91782309305074"
b["daggers_brokenhearts_equip"] = "rbxassetid://129248911141724"
b["daggers_brokenhearts_reload"] = "rbxassetid://129248911141724"
b["daggers_brokenhearts_shoot1"] = "rbxassetid://136507313237137"
b["daggers_brokenhearts_shoot2"] = "rbxassetid://91782309305074"
b["daggers_cookies_equip"] = "rbxassetid://129248911141724"
b["daggers_cookies_reload"] = "rbxassetid://129248911141724"
b["daggers_crystaldaggers_equip"] = "rbxassetid://129248911141724"
b["daggers_crystaldaggers_inspect"] = "rbxassetid://76331161535117"
b["daggers_crystaldaggers_reload"] = "rbxassetid://129248911141724"
b["daggers_crystaldaggers_shoot1"] = "rbxassetid://136507313237137"
b["daggers_crystaldaggers_shoot2"] = "rbxassetid://91782309305074"
b["daggers_curseddaggers_equip"] = "rbxassetid://129248911141724"
b["daggers_curseddaggers_reload"] = "rbxassetid://129248911141724"
b["daggers_curseddaggers_shoot1"] = "rbxassetid://136507313237137"
b["daggers_curseddaggers_shoot2"] = "rbxassetid://91782309305074"
b["daggers_equip"] = "rbxassetid://129248911141724"
b["daggers_idle"] = "rbxassetid://119886777451265"
b["daggers_inspect"] = "rbxassetid://76331161535117"
b["daggers_keynais_equip"] = "rbxassetid://92527815421098"
b["daggers_keynais_idle"] = "rbxassetid://95318866540833"
b["daggers_keynais_inspect"] = "rbxassetid://138921174963297"
b["daggers_keynais_reload"] = "rbxassetid://92527815421098"
b["daggers_keynais_shoot1"] = "rbxassetid://95472048087093"
b["daggers_keynais_shoot2"] = "rbxassetid://77149665703840"
b["daggers_keynais_sprint"] = "rbxassetid://111373555305620"
b["daggers_paperplanes_equip"] = "rbxassetid://129248911141724"
b["daggers_paperplanes_reload"] = "rbxassetid://129248911141724"
b["daggers_reload"] = "rbxassetid://129248911141724"
b["daggers_shoot1"] = "rbxassetid://136507313237137"
b["daggers_shoot2"] = "rbxassetid://91782309305074"
b["daggers_shurikens_shoot1"] = "rbxassetid://136507313237137"
b["daggers_shurikens_shoot2"] = "rbxassetid://91782309305074"
b["daggers_sprint"] = "rbxassetid://107117835992268"
b["daggers_toaster_equip"] = "rbxassetid://81406268383855"
b["daggers_toaster_idle"] = "rbxassetid://84937938029614"
b["daggers_toaster_inspect"] = "rbxassetid://82081770735552"
b["daggers_toaster_inspect_empty"] = "rbxassetid://113139492874480"
b["daggers_toaster_reload"] = "rbxassetid://81406268383855"
b["daggers_toaster_shoot1"] = "rbxassetid://98278642693690"
b["daggers_toaster_shoot2"] = "rbxassetid://97006916290029"
b["daggers_toaster_sprint"] = "rbxassetid://111879190779117"
b["distortion_bubbledistortion_inspect"] = "rbxassetid://77474024880963"
b["distortion_bubbledistortion_shoot1"] = "rbxassetid://122042727533904"
b["distortion_electropunkdistortion_inspect"] = "rbxassetid://77474024880963"
b["distortion_electropunkdistortion_shoot1"] = "rbxassetid://122042727533904"
b["distortion_equip"] = "rbxassetid://85438719166528"
b["distortion_idle"] = "rbxassetid://111873368548470"
b["distortion_inspect"] = "rbxassetid://128045595599336"
b["distortion_inspect2"] = "rbxassetid://77474024880963"
b["distortion_magmadistortion_inspect"] = "rbxassetid://77474024880963"
b["distortion_plasmadistortion_inspect"] = "rbxassetid://77474024880963"
b["distortion_shoot1"] = "rbxassetid://122042727533904"
b["distortion_sprint"] = "rbxassetid://132621333577228"
b["elixir_archmolotov_equip"] = "rbxassetid://105286328461293"
b["elixir_campfirestick_equip"] = "rbxassetid://14509948480"
b["elixir_cuddlebomb_equip"] = "rbxassetid://79844736691092"
b["elixir_equip"] = "rbxassetid://14509948480"
b["elixir_fizzbomb_equip"] = "rbxassetid://106136416209642"
b["elixir_hotcoals_equip"] = "rbxassetid://131765857557768"
b["elixir_jinglegrenade_equip"] = "rbxassetid://14509948480"
b["elixir_keynade_equip"] = "rbxassetid://99784649946058"
b["elixir_pixelflashbang_equip"] = "rbxassetid://136753110631418"
b["elixir_pizzabox_equip"] = "rbxassetid://128110109032193"
b["elixir_shipinabottle_equip"] = "rbxassetid://108738829723811"
b["elixir_suspiciousgift_equip"] = "rbxassetid://14509948480"
b["elixir_teleportdisc_equip"] = "rbxassetid://83325587921561"
b["elixir_warpeye_equip"] = "rbxassetid://136448352154525"
b["elixir_warpstar_equip"] = "rbxassetid://125008724396129"
b["energypistols_enerkeypistols_equip"] = "rbxassetid://75679165429991"
b["energypistols_enerkeypistols_idle"] = "rbxassetid://138963555061016"
b["energypistols_enerkeypistols_inspect"] = "rbxassetid://116012749849360"
b["energypistols_enerkeypistols_shoot1"] = "rbxassetid://82652354458592"
b["energypistols_enerkeypistols_sprint"] = "rbxassetid://87938748663259"
b["energypistols_equip"] = "rbxassetid://77364542705513"
b["energypistols_hydropistols_shoot1"] = "rbxassetid://106792693952041"
b["energypistols_hyperlaserguns_equip"] = "rbxassetid://77364542705513"
b["energypistols_hyperlaserguns_shoot1"] = "rbxassetid://106792693952041"
b["energypistols_idle"] = "rbxassetid://138266300610910"
b["energypistols_inspect"] = "rbxassetid://79031054510997"
b["energypistols_shoot1"] = "rbxassetid://106792693952041"
b["energypistols_solpistols_shoot1"] = "rbxassetid://106792693952041"
b["energypistols_soulpistols_equip"] = "rbxassetid://77364542705513"
b["energypistols_soulpistols_shoot1"] = "rbxassetid://106792693952041"
b["energypistols_sprint"] = "rbxassetid://104175020865838"
b["energypistols_voidpistols_equip"] = "rbxassetid://77364542705513"
b["energypistols_voidpistols_inspect"] = "rbxassetid://79031054510997"
b["energypistols_voidpistols_shoot1"] = "rbxassetid://106792693952041"
b["energyrifle_enerkeyrifle_equip"] = "rbxassetid://82205925861570"
b["energyrifle_enerkeyrifle_idle"] = "rbxassetid://112905864696060"
b["energyrifle_enerkeyrifle_inspect"] = "rbxassetid://124506685526634"
b["energyrifle_enerkeyrifle_shoot1"] = "rbxassetid://133725406904679"
b["energyrifle_enerkeyrifle_sprint"] = "rbxassetid://121262348156023"
b["energyrifle_equip"] = "rbxassetid://72422642343011"
b["energyrifle_hydrorifle_shoot1"] = "rbxassetid://74256235556369"
b["energyrifle_idle"] = "rbxassetid://75168005748198"
b["energyrifle_inspect"] = "rbxassetid://127570025528282"
b["energyrifle_shoot1"] = "rbxassetid://74256235556369"
b["energyrifle_solrifle_shoot1"] = "rbxassetid://74256235556369"
b["energyrifle_soulrifle_equip"] = "rbxassetid://72422642343011"
b["energyrifle_soulrifle_shoot1"] = "rbxassetid://74256235556369"
b["energyrifle_sprint"] = "rbxassetid://126376329489698"
b["energyrifle_voidrifle_equip"] = "rbxassetid://72422642343011"
b["energyrifle_voidrifle_shoot1"] = "rbxassetid://74256235556369"
b["exogun_equip"] = "rbxassetid://17265973154"
b["exogun_idle"] = "rbxassetid://17265982767"
b["exogun_inspect"] = "rbxassetid://17265985966"
b["exogun_pearlexogun_reload"] = "rbxassetid://17266003293"
b["exogun_pearlexogun_shoot1"] = "rbxassetid://17266006385"
b["exogun_reload"] = "rbxassetid://17266003293"
b["exogun_repulsor_equip"] = "rbxassetid://125901748801913"
b["exogun_repulsor_idle"] = "rbxassetid://103876947002733"
b["exogun_repulsor_inspect"] = "rbxassetid://73631022862928"
b["exogun_repulsor_reload"] = "rbxassetid://109054764128221"
b["exogun_repulsor_shoot1"] = "rbxassetid://70722132986776"
b["exogun_repulsor_sprint"] = "rbxassetid://123523562533055"
b["exogun_shoot1"] = "rbxassetid://17266006385"
b["exogun_singularity_equip"] = "rbxassetid://17265973154"
b["exogun_singularity_reload"] = "rbxassetid://17266003293"
b["exogun_singularity_shoot1"] = "rbxassetid://17266006385"
b["exogun_sprint"] = "rbxassetid://17265991784"
b["fists_attack1"] = "rbxassetid://12557515008"
b["fists_attack2"] = "rbxassetid://12557516966"
b["fists_boxinggloves_inspect"] = "rbxassetid://106138480662148"
b["fists_crabclaws_attack1"] = "rbxassetid://114196108388891"
b["fists_crabclaws_attack2"] = "rbxassetid://116913791502033"
b["fists_crabclaws_equip"] = "rbxassetid://118613334706565"
b["fists_crabclaws_idle"] = "rbxassetid://114031465691795"
b["fists_crabclaws_inspect"] = "rbxassetid://78706543895380"
b["fists_crabclaws_sprint"] = "rbxassetid://75844357551534"
b["fists_equip"] = "rbxassetid://12557487419"
b["fists_fist_attack1"] = "rbxassetid://133571489100801"
b["fists_fist_equip"] = "rbxassetid://116758414332519"
b["fists_fist_idle"] = "rbxassetid://89319597917938"
b["fists_fist_inspect"] = "rbxassetid://81721063127470"
b["fists_fist_sprint"] = "rbxassetid://109084141096556"
b["fists_fistsofhurt_attack1"] = "rbxassetid://12557515008"
b["fists_fistsofhurt_attack2"] = "rbxassetid://12557516966"
b["fists_fistsofhurt_inspect"] = "rbxassetid://106138480662148"
b["fists_idle"] = "rbxassetid://12557500357"
b["fists_inspect"] = "rbxassetid://12557511090"
b["fists_piratehook_attack1"] = "rbxassetid://90008254470483"
b["fists_piratehook_attack2"] = "rbxassetid://131060107670783"
b["fists_piratehook_equip"] = "rbxassetid://110227454762088"
b["fists_piratehook_idle"] = "rbxassetid://96502947599759"
b["fists_piratehook_inspect"] = "rbxassetid://132703669840152"
b["fists_piratehook_sprint"] = "rbxassetid://138539085715081"
b["fists_sprint"] = "rbxassetid://12644426893"
b["fists_toaster_inspect"] = "rbxassetid://113139492874480"
b["flamethrower_equip"] = "rbxassetid://17256361728"
b["flamethrower_extinguisher_equip"] = "rbxassetid://103358284689768"
b["flamethrower_extinguisher_idle"] = "rbxassetid://129017920705486"
b["flamethrower_extinguisher_inspect"] = "rbxassetid://104438950132421"
b["flamethrower_extinguisher_sprint"] = "rbxassetid://87337078285666"
b["flamethrower_extinguisher_using"] = "rbxassetid://89371056604507"
b["flamethrower_idle"] = "rbxassetid://17256378778"
b["flamethrower_inspect"] = "rbxassetid://17256382954"
b["flamethrower_keythrower_equip"] = "rbxassetid://94165284906315"
b["flamethrower_keythrower_idle"] = "rbxassetid://100011231670833"
b["flamethrower_keythrower_inspect"] = "rbxassetid://115243339802018"
b["flamethrower_keythrower_sprint"] = "rbxassetid://118448177052619"
b["flamethrower_pixelflamethrower_equip"] = "rbxassetid://17772124218"
b["flamethrower_pixelflamethrower_idle"] = "rbxassetid://17772126042"
b["flamethrower_pixelflamethrower_inspect"] = "rbxassetid://17772128766"
b["flamethrower_snowblower_equip"] = "rbxassetid://116031826092231"
b["flamethrower_snowblower_idle"] = "rbxassetid://90300148354924"
b["flamethrower_snowblower_inspect"] = "rbxassetid://109110552816250"
b["flaregun_bananaflare_equip"] = "rbxassetid://108891996013575"
b["flaregun_bananaflare_equip_empty"] = "rbxassetid://108891996013575"
b["flaregun_bananaflare_idle"] = "rbxassetid://87971702279131"
b["flaregun_bananaflare_idle_empty"] = "rbxassetid://87971702279131"
b["flaregun_bananaflare_inspect"] = "rbxassetid://79689191626211"
b["flaregun_bananaflare_inspect_empty"] = "rbxassetid://79689191626211"
b["flaregun_bananaflare_inspect_rare"] = "rbxassetid://131446950441679"
b["flaregun_bananaflare_reload"] = "rbxassetid://84174328965062"
b["flaregun_bananaflare_shoot1"] = "rbxassetid://113241001718358"
b["flaregun_bananaflare_sprint"] = "rbxassetid://97813085997186"
b["flaregun_bananaflare_sprint_empty"] = "rbxassetid://97813085997186"
b["flaregun_dynamitegun_shoot1"] = "rbxassetid://82554316427258"
b["flaregun_equip"] = "rbxassetid://107723798183621"
b["flaregun_equip_empty"] = "rbxassetid://93199263238399"
b["flaregun_idle"] = "rbxassetid://100034818685270"
b["flaregun_idle_empty"] = "rbxassetid://126420105129218"
b["flaregun_inspect"] = "rbxassetid://94266255406175"
b["flaregun_inspect_empty"] = "rbxassetid://95808593824300"
b["flaregun_pocketvolcano_equip"] = "rbxassetid://124517686780777"
b["flaregun_pocketvolcano_equip_empty"] = "rbxassetid://124517686780777"
b["flaregun_pocketvolcano_idle"] = "rbxassetid://74214106949510"
b["flaregun_pocketvolcano_idle_empty"] = "rbxassetid://74214106949510"
b["flaregun_pocketvolcano_inspect"] = "rbxassetid://114158573038562"
b["flaregun_pocketvolcano_inspect_empty"] = "rbxassetid://114158573038562"
b["flaregun_pocketvolcano_reload"] = "rbxassetid://127830129047194"
b["flaregun_pocketvolcano_shoot1"] = "rbxassetid://134714984834093"
b["flaregun_pocketvolcano_sprint"] = "rbxassetid://84434783828738"
b["flaregun_pocketvolcano_sprint_empty"] = "rbxassetid://84434783828738"
b["flaregun_reload"] = "rbxassetid://135013466651620"
b["flaregun_shoot1"] = "rbxassetid://82554316427258"
b["flaregun_sprint"] = "rbxassetid://78392368128073"
b["flaregun_sprint_empty"] = "rbxassetid://122060871662605"
b["flaregun_wrappedflaregun_equip"] = "rbxassetid://107723798183621"
b["flashbang_camera_lob_start"] = "rbxassetid://14580355189"
b["flashbang_camera_throw_start"] = "rbxassetid://14510034776"
b["flashbang_discoball_lob_start"] = "rbxassetid://14580355189"
b["flashbang_discoball_throw_start"] = "rbxassetid://14510034776"
b["flashbang_shiningstar_lob_start"] = "rbxassetid://14580355189"
b["flashbang_shiningstar_throw_start"] = "rbxassetid://14510034776"
b["flashbang_skullbang_lob_start"] = "rbxassetid://14580355189"
b["flashbang_skullbang_throw_start"] = "rbxassetid://14510034776"
b["flashbang_sol_lob_start"] = "rbxassetid://14580355189"
b["flashbang_sol_throw_start"] = "rbxassetid://14510034776"
b["freezeray_bubbleray_equip"] = "rbxassetid://18428271717"
b["freezeray_cooler_equip"] = "rbxassetid://109619318879228"
b["freezeray_cooler_idle"] = "rbxassetid://91735248394506"
b["freezeray_cooler_inspect"] = "rbxassetid://73295091117090"
b["freezeray_cooler_shoot1"] = "rbxassetid://91798725918511"
b["freezeray_cooler_sprint"] = "rbxassetid://85392961098927"
b["freezeray_equip"] = "rbxassetid://18428271717"
b["freezeray_idle"] = "rbxassetid://18428288807"
b["freezeray_inspect"] = "rbxassetid://18428284255"
b["freezeray_shoot1"] = "rbxassetid://18428279492"
b["freezeray_spiderray_equip"] = "rbxassetid://94964889601885"
b["freezeray_spiderray_idle"] = "rbxassetid://113666394979264"
b["freezeray_spiderray_inspect"] = "rbxassetid://82328148880773"
b["freezeray_spiderray_shoot1"] = "rbxassetid://88213743409629"
b["freezeray_spiderray_sprint"] = "rbxassetid://91011180745618"
b["freezeray_sprint"] = "rbxassetid://18428275654"
b["freezeray_temporalray_shoot1"] = "rbxassetid://18428279492"
b["freezeray_wrappedfreezeray_equip"] = "rbxassetid://18428271717"
b["glasscannon_equip"] = "rbxassetid://124756351705623"
b["glasscannon_idle"] = "rbxassetid://139032149509780"
b["glasscannon_inspect"] = "rbxassetid://75217632595082"
b["glasscannon_shoot1"] = "rbxassetid://72629327841208"
b["glasscannon_sprint"] = "rbxassetid://90557116676882"
b["grappler_arcadeclaw_equip"] = "rbxassetid://138653577150138"
b["grappler_arcadeclaw_idle"] = "rbxassetid://70757346563798"
b["grappler_arcadeclaw_inspect"] = "rbxassetid://101522560229335"
b["grappler_arcadeclaw_pull"] = "rbxassetid://129259181755047"
b["grappler_arcadeclaw_shoot"] = "rbxassetid://97117066629530"
b["grappler_arcadeclaw_shoot_missed"] = "rbxassetid://77299891192703"
b["grappler_arcadeclaw_shoot_waiting"] = "rbxassetid://133284110950514"
b["grappler_arcadeclaw_sprint"] = "rbxassetid://79787952691995"
b["grappler_equip"] = "rbxassetid://105365823222696"
b["grappler_fishingrod_equip"] = "rbxassetid://106446770645113"
b["grappler_fishingrod_idle"] = "rbxassetid://80855761364713"
b["grappler_fishingrod_inspect"] = "rbxassetid://78164883372386"
b["grappler_fishingrod_pull"] = "rbxassetid://124564331285944"
b["grappler_fishingrod_shoot"] = "rbxassetid://129568688079003"
b["grappler_fishingrod_shoot_missed"] = "rbxassetid://117821669222756"
b["grappler_fishingrod_shoot_waiting"] = "rbxassetid://86534546844188"
b["grappler_fishingrod_sprint"] = "rbxassetid://86271022299288"
b["grappler_genielamp_equip"] = "rbxassetid://87619094128043"
b["grappler_genielamp_idle"] = "rbxassetid://94405008379295"
b["grappler_genielamp_inspect"] = "rbxassetid://134807820494553"
b["grappler_genielamp_pull"] = "rbxassetid://138017086276431"
b["grappler_genielamp_shoot"] = "rbxassetid://82469370370667"
b["grappler_genielamp_shoot_waiting"] = "rbxassetid://93736190187700"
b["grappler_genielamp_sprint"] = "rbxassetid://88620375264316"
b["grappler_idle"] = "rbxassetid://85546560307375"
b["grappler_inspect"] = "rbxassetid://126973818422469"
b["grappler_inspect2"] = "rbxassetid://76146042261108"
b["grappler_lasso_equip"] = "rbxassetid://81536788598529"
b["grappler_lasso_idle"] = "rbxassetid://124914229345267"
b["grappler_lasso_inspect"] = "rbxassetid://125095554438004"
b["grappler_lasso_pull"] = "rbxassetid://92544121673463"
b["grappler_lasso_shoot"] = "rbxassetid://139568839701569"
b["grappler_lasso_shoot_missed"] = "rbxassetid://87079935751650"
b["grappler_lasso_shoot_waiting"] = "rbxassetid://95819138782941"
b["grappler_lasso_sprint"] = "rbxassetid://76349936404879"
b["grappler_lifeguardgrappler_inspect"] = "rbxassetid://76146042261108"
b["grappler_pull"] = "rbxassetid://128659017001453"
b["grappler_shoot"] = "rbxassetid://136022396461930"
b["grappler_sprint"] = "rbxassetid://115896041669318"
b["grappler_webshooters_equip"] = "rbxassetid://81660362813980"
b["grappler_webshooters_idle"] = "rbxassetid://72690336351952"
b["grappler_webshooters_inspect"] = "rbxassetid://140441254048262"
b["grappler_webshooters_pull"] = "rbxassetid://137691570248082"
b["grappler_webshooters_shoot"] = "rbxassetid://132330740340263"
b["grappler_webshooters_shoot_missed"] = "rbxassetid://121956697387136"
b["grappler_webshooters_shoot_waiting"] = "rbxassetid://97265964445241"
b["grappler_webshooters_sprint"] = "rbxassetid://93994042798871"
b["grenade_archmolotov_equip"] = "rbxassetid://105286328461293"
b["grenade_archmolotov_idle"] = "rbxassetid://130890606219657"
b["grenade_archmolotov_inspect"] = "rbxassetid://88107915246935"
b["grenade_archmolotov_lob_finish"] = "rbxassetid://83054004017423"
b["grenade_archmolotov_lob_idle"] = "rbxassetid://91338262765626"
b["grenade_archmolotov_lob_start"] = "rbxassetid://123805359969385"
b["grenade_archmolotov_sprint"] = "rbxassetid://82258769760018"
b["grenade_archmolotov_throw_finish"] = "rbxassetid://103368468206884"
b["grenade_archmolotov_throw_idle"] = "rbxassetid://107366986555676"
b["grenade_archmolotov_throw_start"] = "rbxassetid://130490014449490"
b["grenade_balance_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_balance_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_batnade_equip"] = "rbxassetid://14509948480"
b["grenade_beachball_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_beachball_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_camera_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_camera_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_campfirestick_equip"] = "rbxassetid://14509948480"
b["grenade_coffee_idle"] = "rbxassetid://14509967864"
b["grenade_coffee_inspect"] = "rbxassetid://17814343961"
b["grenade_cuddlebomb_equip"] = "rbxassetid://79844736691092"
b["grenade_cuddlebomb_idle"] = "rbxassetid://138764713369182"
b["grenade_cuddlebomb_inspect"] = "rbxassetid://108918206769010"
b["grenade_cuddlebomb_inspect_rare"] = "rbxassetid://101944532198318"
b["grenade_cuddlebomb_lob_finish"] = "rbxassetid://78841131284533"
b["grenade_cuddlebomb_lob_idle"] = "rbxassetid://114315018470621"
b["grenade_cuddlebomb_lob_start"] = "rbxassetid://111679328952975"
b["grenade_cuddlebomb_lob_start_pinpull"] = "rbxassetid://111679328952975"
b["grenade_cuddlebomb_sprint"] = "rbxassetid://97664003814457"
b["grenade_cuddlebomb_throw_finish"] = "rbxassetid://131292616458723"
b["grenade_cuddlebomb_throw_idle"] = "rbxassetid://92373975604493"
b["grenade_cuddlebomb_throw_start"] = "rbxassetid://80591312171092"
b["grenade_cuddlebomb_throw_start_pinpull"] = "rbxassetid://80591312171092"
b["grenade_discoball_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_discoball_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_dynamite_lob_start"] = "rbxassetid://14580355189"
b["grenade_dynamite_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_dynamite_throw_start"] = "rbxassetid://14510034776"
b["grenade_dynamite_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_emojicloud_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_emojicloud_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_equip"] = "rbxassetid://14509948480"
b["grenade_eyeball_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_eyeball_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_fizzbomb_equip"] = "rbxassetid://106136416209642"
b["grenade_fizzbomb_idle"] = "rbxassetid://134840101984538"
b["grenade_fizzbomb_inspect"] = "rbxassetid://134433050302557"
b["grenade_fizzbomb_lob_finish"] = "rbxassetid://100782723637199"
b["grenade_fizzbomb_lob_idle"] = "rbxassetid://72460464660169"
b["grenade_fizzbomb_lob_start_pinpull"] = "rbxassetid://104906929269868"
b["grenade_fizzbomb_sprint"] = "rbxassetid://116339164768827"
b["grenade_fizzbomb_throw_finish"] = "rbxassetid://115457934369279"
b["grenade_fizzbomb_throw_idle"] = "rbxassetid://72460464660169"
b["grenade_fizzbomb_throw_start"] = "rbxassetid://104906929269868"
b["grenade_fizzbomb_throw_start_pinpull"] = "rbxassetid://104906929269868"
b["grenade_hotcoals_equip"] = "rbxassetid://131765857557768"
b["grenade_hotcoals_idle"] = "rbxassetid://98354023638551"
b["grenade_hotcoals_lob_finish"] = "rbxassetid://87253330127448"
b["grenade_hotcoals_lob_idle"] = "rbxassetid://139307957641580"
b["grenade_hotcoals_lob_start"] = "rbxassetid://92022828926411"
b["grenade_hotcoals_throw_finish"] = "rbxassetid://97185294334435"
b["grenade_hotcoals_throw_idle"] = "rbxassetid://105809346534293"
b["grenade_hotcoals_throw_start"] = "rbxassetid://97142312196752"
b["grenade_hourglass_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_hourglass_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_idle"] = "rbxassetid://14509967864"
b["grenade_inspect"] = "rbxassetid://14509964565"
b["grenade_jinglegrenade_equip"] = "rbxassetid://14509948480"
b["grenade_jinglegrenade_inspect"] = "rbxassetid://14509964565"
b["grenade_jinglegrenade_lob_finish"] = "rbxassetid://14580368724"
b["grenade_jinglegrenade_lob_start"] = "rbxassetid://14580355189"
b["grenade_jinglegrenade_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_jinglegrenade_throw_finish"] = "rbxassetid://14510046795"
b["grenade_jinglegrenade_throw_start"] = "rbxassetid://14510034776"
b["grenade_jinglegrenade_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_keynade_equip"] = "rbxassetid://99784649946058"
b["grenade_keynade_idle"] = "rbxassetid://138613177890181"
b["grenade_keynade_inspect"] = "rbxassetid://118832975932987"
b["grenade_keynade_lob_finish"] = "rbxassetid://116760723605331"
b["grenade_keynade_lob_idle"] = "rbxassetid://95887720657783"
b["grenade_keynade_lob_start_pinpull"] = "rbxassetid://123368854506447"
b["grenade_keynade_sprint"] = "rbxassetid://119518299690405"
b["grenade_keynade_throw_finish"] = "rbxassetid://98498351754343"
b["grenade_keynade_throw_idle"] = "rbxassetid://95887720657783"
b["grenade_keynade_throw_start_pinpull"] = "rbxassetid://123368854506447"
b["grenade_lavalamp_idle"] = "rbxassetid://14509967864"
b["grenade_lob"] = "rbxassetid://14510505277"
b["grenade_lob_finish"] = "rbxassetid://14580368724"
b["grenade_lob_idle"] = "rbxassetid://14580363373"
b["grenade_lob_pinpull"] = "rbxassetid://14510494068"
b["grenade_lob_start"] = "rbxassetid://14580355189"
b["grenade_lob_start_pinpull"] = "rbxassetid://14580344400"
b["grenade_pixelflashbang_equip"] = "rbxassetid://136753110631418"
b["grenade_pixelflashbang_idle"] = "rbxassetid://112806875793096"
b["grenade_pixelflashbang_inspect"] = "rbxassetid://85980282865176"
b["grenade_pixelflashbang_lob_finish"] = "rbxassetid://136262255050548"
b["grenade_pixelflashbang_lob_idle"] = "rbxassetid://129914905771608"
b["grenade_pixelflashbang_lob_start_pinpull"] = "rbxassetid://85676126167359"
b["grenade_pixelflashbang_sprint"] = "rbxassetid://136196181336126"
b["grenade_pixelflashbang_throw_finish"] = "rbxassetid://82618724140198"
b["grenade_pixelflashbang_throw_idle"] = "rbxassetid://76082622582461"
b["grenade_pixelflashbang_throw_start_pinpull"] = "rbxassetid://95723786367696"
b["grenade_pixelgrenade_equip"] = "rbxassetid://136753110631418"
b["grenade_pixelgrenade_idle"] = "rbxassetid://112806875793096"
b["grenade_pixelgrenade_inspect"] = "rbxassetid://85980282865176"
b["grenade_pixelgrenade_lob_finish"] = "rbxassetid://136262255050548"
b["grenade_pixelgrenade_lob_idle"] = "rbxassetid://129914905771608"
b["grenade_pixelgrenade_lob_start"] = "rbxassetid://88967588246666"
b["grenade_pixelgrenade_lob_start_pinpull"] = "rbxassetid://85676126167359"
b["grenade_pixelgrenade_sprint"] = "rbxassetid://136196181336126"
b["grenade_pixelgrenade_throw"] = "rbxassetid://74196837445450"
b["grenade_pixelgrenade_throw_finish"] = "rbxassetid://82618724140198"
b["grenade_pixelgrenade_throw_idle"] = "rbxassetid://76082622582461"
b["grenade_pixelgrenade_throw_pinpull"] = "rbxassetid://72376445277562"
b["grenade_pixelgrenade_throw_start"] = "rbxassetid://110382453361578"
b["grenade_pixelgrenade_throw_start_pinpull"] = "rbxassetid://95723786367696"
b["grenade_pizzabox_equip"] = "rbxassetid://128110109032193"
b["grenade_pizzabox_idle"] = "rbxassetid://78331784747046"
b["grenade_pizzabox_inspect"] = "rbxassetid://119237953316599"
b["grenade_pizzabox_lob_finish"] = "rbxassetid://106126753266199"
b["grenade_pizzabox_lob_idle"] = "rbxassetid://96451984151099"
b["grenade_pizzabox_lob_start"] = "rbxassetid://116814363519730"
b["grenade_pizzabox_sprint"] = "rbxassetid://109715465677272"
b["grenade_pizzabox_throw_finish"] = "rbxassetid://106126753266199"
b["grenade_pizzabox_throw_idle"] = "rbxassetid://96451984151099"
b["grenade_pizzabox_throw_start"] = "rbxassetid://116814363519730"
b["grenade_shiningstar_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_shiningstar_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_shipinabottle_equip"] = "rbxassetid://108738829723811"
b["grenade_shipinabottle_idle"] = "rbxassetid://76045713161247"
b["grenade_shipinabottle_inspect"] = "rbxassetid://120053214213856"
b["grenade_shipinabottle_lob_finish"] = "rbxassetid://79715412860752"
b["grenade_shipinabottle_lob_idle"] = "rbxassetid://120511815171005"
b["grenade_shipinabottle_lob_start"] = "rbxassetid://71209071682410"
b["grenade_shipinabottle_sprint"] = "rbxassetid://136488450161338"
b["grenade_shipinabottle_throw_finish"] = "rbxassetid://139436541246116"
b["grenade_shipinabottle_throw_idle"] = "rbxassetid://120511815171005"
b["grenade_shipinabottle_throw_start"] = "rbxassetid://71209071682410"
b["grenade_skullbang_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_skullbang_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_snowglobe_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_snowglobe_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_sol_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_sol_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_sprint"] = "rbxassetid://14580328848"
b["grenade_suspiciousgift_equip"] = "rbxassetid://14509948480"
b["grenade_teleportdisc_equip"] = "rbxassetid://83325587921561"
b["grenade_teleportdisc_idle"] = "rbxassetid://83126250721355"
b["grenade_teleportdisc_inspect"] = "rbxassetid://81463244149507"
b["grenade_teleportdisc_lob_finish"] = "rbxassetid://122981652688266"
b["grenade_teleportdisc_lob_idle"] = "rbxassetid://82002899960688"
b["grenade_teleportdisc_lob_start"] = "rbxassetid://101835359363518"
b["grenade_teleportdisc_sprint"] = "rbxassetid://109386074761601"
b["grenade_teleportdisc_throw_finish"] = "rbxassetid://82372984543974"
b["grenade_teleportdisc_throw_idle"] = "rbxassetid://82002899960688"
b["grenade_teleportdisc_throw_start"] = "rbxassetid://101835359363518"
b["grenade_throw"] = "rbxassetid://14514005799"
b["grenade_throw_finish"] = "rbxassetid://14510046795"
b["grenade_throw_idle"] = "rbxassetid://14510038568"
b["grenade_throw_pinpull"] = "rbxassetid://14513998818"
b["grenade_throw_start"] = "rbxassetid://14510034776"
b["grenade_throw_start_pinpull"] = "rbxassetid://14510062019"
b["grenade_warpeye_equip"] = "rbxassetid://136448352154525"
b["grenade_warpeye_idle"] = "rbxassetid://127023134645174"
b["grenade_warpeye_inspect"] = "rbxassetid://72124077534136"
b["grenade_warpeye_lob_finish"] = "rbxassetid://94841328368422"
b["grenade_warpeye_lob_idle"] = "rbxassetid://95833970250310"
b["grenade_warpeye_lob_start"] = "rbxassetid://115710622911452"
b["grenade_warpeye_sprint"] = "rbxassetid://117226424385841"
b["grenade_warpeye_throw_finish"] = "rbxassetid://110454659256897"
b["grenade_warpeye_throw_idle"] = "rbxassetid://78898486523965"
b["grenade_warpeye_throw_start"] = "rbxassetid://113379908468089"
b["grenade_warpstar_equip"] = "rbxassetid://125008724396129"
b["grenade_warpstar_idle"] = "rbxassetid://72494043407021"
b["grenade_warpstar_inspect"] = "rbxassetid://133261026901410"
b["grenade_warpstar_lob_finish"] = "rbxassetid://120087768543628"
b["grenade_warpstar_lob_idle"] = "rbxassetid://125411282290620"
b["grenade_warpstar_lob_start"] = "rbxassetid://136311704296058"
b["grenade_warpstar_sprint"] = "rbxassetid://73396439794084"
b["grenade_warpstar_throw_finish"] = "rbxassetid://85806895988629"
b["grenade_warpstar_throw_idle"] = "rbxassetid://125411282290620"
b["grenade_warpstar_throw_start"] = "rbxassetid://136311704296058"
b["grenade_waterballoon_lob_start"] = "rbxassetid://14580355189"
b["grenade_waterballoon_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_waterballoon_throw_start"] = "rbxassetid://14510034776"
b["grenade_waterballoon_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenade_whoopeecushion_lob_start"] = "rbxassetid://14580355189"
b["grenade_whoopeecushion_lob_start_pinpull"] = "rbxassetid://14580355189"
b["grenade_whoopeecushion_throw_start"] = "rbxassetid://14510034776"
b["grenade_whoopeecushion_throw_start_pinpull"] = "rbxassetid://14510034776"
b["grenadelauncher_balloonlauncher_equip"] = "rbxassetid://17274280065"
b["grenadelauncher_balloonlauncher_inspect"] = "rbxassetid://17274309896"
b["grenadelauncher_balloonlauncher_reload"] = "rbxassetid://17274297872"
b["grenadelauncher_balloonlauncher_shoot1"] = "rbxassetid://17274291035"
b["grenadelauncher_equip"] = "rbxassetid://17274280065"
b["grenadelauncher_gearnadelauncher_equip"] = "rbxassetid://17274280065"
b["grenadelauncher_gearnadelauncher_inspect"] = "rbxassetid://17274309896"
b["grenadelauncher_gearnadelauncher_reload"] = "rbxassetid://17274297872"
b["grenadelauncher_gearnadelauncher_shoot1"] = "rbxassetid://17274291035"
b["grenadelauncher_idle"] = "rbxassetid://17274286860"
b["grenadelauncher_inspect"] = "rbxassetid://17274309896"
b["grenadelauncher_reload"] = "rbxassetid://17274297872"
b["grenadelauncher_shoot1"] = "rbxassetid://17274291035"
b["grenadelauncher_skulllauncher_shoot1"] = "rbxassetid://17274291035"
b["grenadelauncher_snowballlauncher_equip"] = "rbxassetid://17274280065"
b["grenadelauncher_sprint"] = "rbxassetid://17274313918"
b["gunblade_attack1_blade"] = "rbxassetid://78583815320764"
b["gunblade_attack2_blade"] = "rbxassetid://137119092277962"
b["gunblade_attack_blade_onhit"] = "rbxassetid://76566021425065"
b["gunblade_attack_blade_onhit2"] = "rbxassetid://132415607616596"
b["gunblade_batblade_attack1_blade"] = "rbxassetid://78583815320764"
b["gunblade_batblade_attack2_blade"] = "rbxassetid://137119092277962"
b["gunblade_batblade_attack_blade_onhit"] = "rbxassetid://76566021425065"
b["gunblade_batblade_attack_blade_onhit2"] = "rbxassetid://132415607616596"
b["gunblade_batblade_equip"] = "rbxassetid://109443635796450"
b["gunblade_batblade_shoot1"] = "rbxassetid://123114191854550"
b["gunblade_crudegunblade_attack1_blade"] = "rbxassetid://78583815320764"
b["gunblade_crudegunblade_attack2_blade"] = "rbxassetid://137119092277962"
b["gunblade_crudegunblade_attack_blade_onhit"] = "rbxassetid://76566021425065"
b["gunblade_crudegunblade_attack_blade_onhit2"] = "rbxassetid://132415607616596"
b["gunblade_crudegunblade_shoot1"] = "rbxassetid://123114191854550"
b["gunblade_equip"] = "rbxassetid://109443635796450"
b["gunblade_equip_blade"] = "rbxassetid://77281294634819"
b["gunblade_gunsaw_attack1_blade"] = "rbxassetid://133170263218164"
b["gunblade_gunsaw_attack2_blade"] = "rbxassetid://94739681534171"
b["gunblade_gunsaw_attack_blade_onhit"] = "rbxassetid://82424661220835"
b["gunblade_gunsaw_attack_blade_onhit2"] = "rbxassetid://132415607616596"
b["gunblade_gunsaw_equip"] = "rbxassetid://83479043029527"
b["gunblade_gunsaw_equip_blade"] = "rbxassetid://101310388309220"
b["gunblade_gunsaw_idle"] = "rbxassetid://78336147103235"
b["gunblade_gunsaw_idle_blade"] = "rbxassetid://109981344755854"
b["gunblade_gunsaw_inspect"] = "rbxassetid://126335573816531"
b["gunblade_gunsaw_inspect_blade"] = "rbxassetid://101811536364977"
b["gunblade_gunsaw_shoot1"] = "rbxassetid://115667806905676"
b["gunblade_gunsaw_sprint"] = "rbxassetid://87472190833394"
b["gunblade_gunsaw_sprint_blade"] = "rbxassetid://133776379269719"
b["gunblade_gunsaw_to_blade"] = "rbxassetid://134528487515364"
b["gunblade_gunsaw_to_gun"] = "rbxassetid://129837116388793"
b["gunblade_gunsaw_to_gun2"] = "rbxassetid://103062631757945"
b["gunblade_hypergunblade_attack1_blade"] = "rbxassetid://78583815320764"
b["gunblade_hypergunblade_attack2_blade"] = "rbxassetid://137119092277962"
b["gunblade_hypergunblade_attack_blade_onhit"] = "rbxassetid://76566021425065"
b["gunblade_hypergunblade_attack_blade_onhit2"] = "rbxassetid://132415607616596"
b["gunblade_hypergunblade_shoot1"] = "rbxassetid://123114191854550"
b["gunblade_idle"] = "rbxassetid://70930538484537"
b["gunblade_idle_blade"] = "rbxassetid://97599809082208"
b["gunblade_inspect"] = "rbxassetid://112290168704979"
b["gunblade_inspect_blade"] = "rbxassetid://90693818575970"
b["gunblade_keyblade_attack1_blade"] = "rbxassetid://137379777979497"
b["gunblade_keyblade_attack2_blade"] = "rbxassetid://120065158110698"
b["gunblade_keyblade_attack_blade_onhit"] = "rbxassetid://106102665790978"
b["gunblade_keyblade_attack_blade_onhit2"] = "rbxassetid://85388894736724"
b["gunblade_keyblade_dash"] = "rbxassetid://124616006659727"
b["gunblade_keyblade_equip"] = "rbxassetid://71122146693569"
b["gunblade_keyblade_equip_blade"] = "rbxassetid://99446502932098"
b["gunblade_keyblade_idle"] = "rbxassetid://82454119293826"
b["gunblade_keyblade_idle_blade"] = "rbxassetid://131843319157794"
b["gunblade_keyblade_inspect"] = "rbxassetid://97616096763634"
b["gunblade_keyblade_inspect_blade"] = "rbxassetid://89200272265860"
b["gunblade_keyblade_shoot1"] = "rbxassetid://133342994953763"
b["gunblade_keyblade_sprint"] = "rbxassetid://128633256472896"
b["gunblade_keyblade_sprint_blade"] = "rbxassetid://134500174597585"
b["gunblade_keyblade_to_blade"] = "rbxassetid://113802691865914"
b["gunblade_keyblade_to_gun"] = "rbxassetid://118420738484910"
b["gunblade_keyblade_to_gun2"] = "rbxassetid://100458033497778"
b["gunblade_shoot1"] = "rbxassetid://123114191854550"
b["gunblade_sprint"] = "rbxassetid://118099826778289"
b["gunblade_sprint_blade"] = "rbxassetid://87352955147529"
b["gunblade_to_blade"] = "rbxassetid://73564659275626"
b["gunblade_to_gun"] = "rbxassetid://118759981666373"
b["gunblade_to_gun2"] = "rbxassetid://121447887775072"
b["handgun_blaster_shoot1"] = "rbxassetid://13154881027"
b["handgun_blaster_shoot_final"] = "rbxassetid://13154885740"
b["handgun_equip"] = "rbxassetid://13154853798"
b["handgun_gingerbreadhandgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_gingerbreadhandgun_shoot_final"] = "rbxassetid://13154885740"
b["handgun_gumballhandgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_gumballhandgun_shoot_final"] = "rbxassetid://13154885740"
b["handgun_handgun_equip"] = "rbxassetid://93414477291099"
b["handgun_handgun_idle"] = "rbxassetid://78172322720346"
b["handgun_handgun_inspect"] = "rbxassetid://111100721217263"
b["handgun_handgun_inspect_rare"] = "rbxassetid://99063024708659"
b["handgun_handgun_reload"] = "rbxassetid://117434936040478"
b["handgun_handgun_reload_empty"] = "rbxassetid://91615994075180"
b["handgun_handgun_shoot1"] = "rbxassetid://105106265753829"
b["handgun_handgun_shoot_final"] = "rbxassetid://115013107801522"
b["handgun_handgun_sprint"] = "rbxassetid://130805617852815"
b["handgun_idle"] = "rbxassetid://13154895356"
b["handgun_inspect"] = "rbxassetid://13154906500"
b["handgun_pixelhandgun_equip"] = "rbxassetid://118752513068339"
b["handgun_pixelhandgun_idle"] = "rbxassetid://86191621754187"
b["handgun_pixelhandgun_inspect"] = "rbxassetid://97926404725251"
b["handgun_pixelhandgun_reload"] = "rbxassetid://127709391114217"
b["handgun_pixelhandgun_reload_empty"] = "rbxassetid://128342393738851"
b["handgun_pixelhandgun_shoot1"] = "rbxassetid://120234343979123"
b["handgun_pixelhandgun_shoot_final"] = "rbxassetid://106732170905381"
b["handgun_pixelhandgun_sprint"] = "rbxassetid://135418483915264"
b["handgun_pumpkinhandgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_pumpkinhandgun_shoot_final"] = "rbxassetid://13154885740"
b["handgun_reload"] = "rbxassetid://13154930776"
b["handgun_reload_empty"] = "rbxassetid://13154926508"
b["handgun_sandgun_equip"] = "rbxassetid://13154853798"
b["handgun_sandgun_inspect"] = "rbxassetid://13154906500"
b["handgun_sandgun_reload"] = "rbxassetid://13154930776"
b["handgun_sandgun_reload_empty"] = "rbxassetid://13154926508"
b["handgun_sandgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_sandgun_shoot_final"] = "rbxassetid://13154885740"
b["handgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_shoot_final"] = "rbxassetid://13154885740"
b["handgun_sprint"] = "rbxassetid://13154919676"
b["handgun_stealthhandgun_shoot1"] = "rbxassetid://13154881027"
b["handgun_stealthhandgun_shoot_final"] = "rbxassetid://13154885740"
b["jumppad_equip"] = "rbxassetid://81670481604070"
b["jumppad_idle"] = "rbxassetid://138434956891886"
b["jumppad_inspect"] = "rbxassetid://79606174504414"
b["jumppad_sprint"] = "rbxassetid://86615138568865"
b["jumppad_use"] = "rbxassetid://100465502825461"
b["katana_archkatana_attack1"] = "rbxassetid://74282353959486"
b["katana_archkatana_attack2"] = "rbxassetid://74531272029155"
b["katana_archkatana_deflect1"] = "rbxassetid://132022220827223"
b["katana_archkatana_deflect2"] = "rbxassetid://116315405171252"
b["katana_archkatana_deflect3"] = "rbxassetid://110358509711635"
b["katana_archkatana_deflect4"] = "rbxassetid://98242486936084"
b["katana_archkatana_deflect5"] = "rbxassetid://81132288854196"
b["katana_archkatana_deflect_idle"] = "rbxassetid://131072510521727"
b["katana_archkatana_equip"] = "rbxassetid://132067233727648"
b["katana_archkatana_idle"] = "rbxassetid://121111797899373"
b["katana_archkatana_inspect"] = "rbxassetid://119980219668284"
b["katana_archkatana_inspect_rare"] = "rbxassetid://86021718302540"
b["katana_archkatana_sprint"] = "rbxassetid://129559350922104"
b["katana_archkatana_sprint2"] = "rbxassetid://129559350922104"
b["katana_attack1"] = "rbxassetid://13992724397"
b["katana_attack2"] = "rbxassetid://13992729204"
b["katana_crystalkatana_attack1"] = "rbxassetid://140639286289428"
b["katana_crystalkatana_attack2"] = "rbxassetid://93640391159216"
b["katana_crystalkatana_deflect1"] = "rbxassetid://136354716301184"
b["katana_crystalkatana_deflect2"] = "rbxassetid://120567011479119"
b["katana_crystalkatana_deflect3"] = "rbxassetid://92502373956550"
b["katana_crystalkatana_deflect4"] = "rbxassetid://83541611040586"
b["katana_crystalkatana_deflect5"] = "rbxassetid://92773106977434"
b["katana_crystalkatana_deflect_idle"] = "rbxassetid://123293403148826"
b["katana_crystalkatana_equip"] = "rbxassetid://86296007010026"
b["katana_crystalkatana_idle"] = "rbxassetid://97649815339773"
b["katana_crystalkatana_inspect"] = "rbxassetid://80311683206206"
b["katana_crystalkatana_inspect_rare"] = "rbxassetid://83174820488706"
b["katana_crystalkatana_sprint"] = "rbxassetid://113499660048703"
b["katana_crystalkatana_sprint2"] = "rbxassetid://113499660048703"
b["katana_cutlass_attack1"] = "rbxassetid://82116995870789"
b["katana_cutlass_attack2"] = "rbxassetid://96619900161243"
b["katana_cutlass_deflect1"] = "rbxassetid://88249558809763"
b["katana_cutlass_deflect2"] = "rbxassetid://74059324495957"
b["katana_cutlass_deflect3"] = "rbxassetid://114445579574252"
b["katana_cutlass_deflect4"] = "rbxassetid://72143637955900"
b["katana_cutlass_deflect5"] = "rbxassetid://118144291125935"
b["katana_cutlass_deflect_idle"] = "rbxassetid://75844592081515"
b["katana_cutlass_equip"] = "rbxassetid://137417188956818"
b["katana_cutlass_idle"] = "rbxassetid://112008586720967"
b["katana_cutlass_inspect"] = "rbxassetid://84937958726689"
b["katana_cutlass_inspect_rare"] = "rbxassetid://131665506949622"
b["katana_cutlass_sprint"] = "rbxassetid://72025097949040"
b["katana_cutlass_sprint2"] = "rbxassetid://72025097949040"
b["katana_deflect1"] = "rbxassetid://14761234917"
b["katana_deflect2"] = "rbxassetid://14761221711"
b["katana_deflect3"] = "rbxassetid://14761223422"
b["katana_deflect4"] = "rbxassetid://14761225204"
b["katana_deflect5"] = "rbxassetid://14761232380"
b["katana_deflect_idle"] = "rbxassetid://14761220206"
b["katana_deflect_loop"] = "rbxassetid://14761240825"
b["katana_equip"] = "rbxassetid://13992707294"
b["katana_eviltrident_attack1"] = "rbxassetid://13992724397"
b["katana_eviltrident_attack2"] = "rbxassetid://13992729204"
b["katana_idle"] = "rbxassetid://13992711211"
b["katana_inspect"] = "rbxassetid://13992715669"
b["katana_inspect_rare"] = "rbxassetid://14411504784"
b["katana_keytana_attack1"] = "rbxassetid://128078260433100"
b["katana_keytana_attack2"] = "rbxassetid://139279839095541"
b["katana_keytana_deflect1"] = "rbxassetid://90797895557136"
b["katana_keytana_deflect2"] = "rbxassetid://77995180947430"
b["katana_keytana_deflect3"] = "rbxassetid://111943779640553"
b["katana_keytana_deflect4"] = "rbxassetid://90797895557136"
b["katana_keytana_deflect5"] = "rbxassetid://77995180947430"
b["katana_keytana_deflect_idle"] = "rbxassetid://90436105114997"
b["katana_keytana_equip"] = "rbxassetid://89039553556992"
b["katana_keytana_idle"] = "rbxassetid://113213899857455"
b["katana_keytana_inspect"] = "rbxassetid://90320152875293"
b["katana_keytana_inspect_rare"] = "rbxassetid://99791769251359"
b["katana_keytana_sprint"] = "rbxassetid://83206239093454"
b["katana_keytana_sprint2"] = "rbxassetid://83206239093454"
b["katana_lightningbolt_attack1"] = "rbxassetid://13992724397"
b["katana_lightningbolt_attack2"] = "rbxassetid://13992729204"
b["katana_lightningbolt_deflect_idle"] = "rbxassetid://14761220206"
b["katana_lightningbolt_equip"] = "rbxassetid://13992707294"
b["katana_lightningbolt_inspect_rare"] = "rbxassetid://14411504784"
b["katana_linkedsword_attack1"] = "rbxassetid://13992724397"
b["katana_linkedsword_attack2"] = "rbxassetid://13992729204"
b["katana_linkedsword_deflect_idle"] = "rbxassetid://14761220206"
b["katana_linkedsword_equip"] = "rbxassetid://13992707294"
b["katana_linkedsword_inspect"] = "rbxassetid://13992715669"
b["katana_linkedsword_inspect_rare"] = "rbxassetid://14411504784"
b["katana_pixelkatana_attack1"] = "rbxassetid://126968210478839"
b["katana_pixelkatana_attack2"] = "rbxassetid://88862181003815"
b["katana_pixelkatana_deflect_idle"] = "rbxassetid://14761220206"
b["katana_pixelkatana_equip"] = "rbxassetid://122263627054963"
b["katana_pixelkatana_idle"] = "rbxassetid://125738633343752"
b["katana_pixelkatana_inspect"] = "rbxassetid://117465562832405"
b["katana_pixelkatana_inspect_rare"] = "rbxassetid://112998398756937"
b["katana_pixelkatana_sprint"] = "rbxassetid://128668773246703"
b["katana_pixelkatana_sprint2"] = "rbxassetid://128668773246703"
b["katana_riptidekatana_attack1"] = "rbxassetid://135568679262740"
b["katana_riptidekatana_attack2"] = "rbxassetid://108599900012367"
b["katana_riptidekatana_attack3"] = "rbxassetid://77310067365981"
b["katana_riptidekatana_deflect1"] = "rbxassetid://137002111895907"
b["katana_riptidekatana_deflect2"] = "rbxassetid://122933360020674"
b["katana_riptidekatana_deflect3"] = "rbxassetid://84363873883173"
b["katana_riptidekatana_deflect4"] = "rbxassetid://132079943418107"
b["katana_riptidekatana_deflect5"] = "rbxassetid://127119144354477"
b["katana_riptidekatana_deflect_idle"] = "rbxassetid://75381142568185"
b["katana_riptidekatana_equip"] = "rbxassetid://77096550681050"
b["katana_riptidekatana_idle"] = "rbxassetid://111194880127618"
b["katana_riptidekatana_inspect"] = "rbxassetid://140473852199966"
b["katana_riptidekatana_inspect_rare"] = "rbxassetid://130798346363525"
b["katana_riptidekatana_sprint"] = "rbxassetid://91275072435820"
b["katana_riptidekatana_sprint2"] = "rbxassetid://91275072435820"
b["katana_saber_attack1"] = "rbxassetid://13992724397"
b["katana_saber_attack2"] = "rbxassetid://13992729204"
b["katana_saber_deflect_idle"] = "rbxassetid://14761220206"
b["katana_saber_equip"] = "rbxassetid://13992707294"
b["katana_saber_inspect"] = "rbxassetid://13992715669"
b["katana_saber_inspect_rare"] = "rbxassetid://14411504784"
b["katana_sprint"] = "rbxassetid://13992717984"
b["katana_sprint2"] = "rbxassetid://14069980959"
b["knife_armature001_attack1"] = "rbxassetid://100199777831515"
b["knife_armature001_attack2"] = "rbxassetid://76981758062644"
b["knife_armature001_equip"] = "rbxassetid://130021374819064"
b["knife_armature001_heavyattack1"] = "rbxassetid://125644419135995"
b["knife_armature001_heavyattack_hit"] = "rbxassetid://123415605337684"
b["knife_armature001_idle"] = "rbxassetid://90095202332049"
b["knife_armature001_inspect"] = "rbxassetid://86667035849478"
b["knife_armature001_inspect_rare"] = "rbxassetid://86667035849478"
b["knife_armature001_sprint"] = "rbxassetid://79696764086908"
b["knife_attack1"] = "rbxassetid://12613340305"
b["knife_attack2"] = "rbxassetid://12613350645"
b["knife_balisong_attack1"] = "rbxassetid://100199777831515"
b["knife_balisong_attack2"] = "rbxassetid://76981758062644"
b["knife_balisong_equip"] = "rbxassetid://130021374819064"
b["knife_balisong_heavyattack1"] = "rbxassetid://125644419135995"
b["knife_balisong_heavyattack_hit"] = "rbxassetid://123415605337684"
b["knife_balisong_idle"] = "rbxassetid://90095202332049"
b["knife_balisong_inspect"] = "rbxassetid://86667035849478"
b["knife_balisong_inspect_rare"] = "rbxassetid://86667035849478"
b["knife_balisong_sprint"] = "rbxassetid://79696764086908"
b["knife_birthdaycandle_attack1"] = "rbxassetid://12613340305"
b["knife_birthdaycandle_attack2"] = "rbxassetid://12613350645"
b["knife_birthdaycandle_heavyattack1"] = "rbxassetid://12613354440"
b["knife_birthdaycandle_idle"] = "rbxassetid://12613190591"
b["knife_caladbolg_attack1"] = "rbxassetid://105676733914755"
b["knife_caladbolg_attack2"] = "rbxassetid://90736928715433"
b["knife_caladbolg_equip"] = "rbxassetid://105669116331483"
b["knife_caladbolg_heavyattack1"] = "rbxassetid://90939586386355"
b["knife_caladbolg_heavyattack_hit"] = "rbxassetid://139698735737001"
b["knife_caladbolg_idle"] = "rbxassetid://101401694870760"
b["knife_caladbolg_inspect"] = "rbxassetid://112840033437979"
b["knife_caladbolg_inspect_rare"] = "rbxassetid://112840033437979"
b["knife_caladbolg_sprint"] = "rbxassetid://81025298558665"
b["knife_candycane_attack1"] = "rbxassetid://18742860878"
b["knife_candycane_attack2"] = "rbxassetid://18742864831"
b["knife_candycane_equip"] = "rbxassetid://18742841521"
b["knife_candycane_heavyattack1"] = "rbxassetid://18742868264"
b["knife_candycane_idle"] = "rbxassetid://18742849437"
b["knife_candycane_inspect"] = "rbxassetid://18742879471"
b["knife_candycane_inspect_rare"] = "rbxassetid://18742879471"
b["knife_candycane_sprint"] = "rbxassetid://18742894186"
b["knife_equip"] = "rbxassetid://12613363718"
b["knife_heavyattack1"] = "rbxassetid://12613354440"
b["knife_idle"] = "rbxassetid://12613190591"
b["knife_inspect"] = "rbxassetid://12613329711"
b["knife_inspect_rare"] = "rbxassetid://12613320859"
b["knife_karambat_attack1"] = "rbxassetid://18742860878"
b["knife_karambat_attack2"] = "rbxassetid://18742864831"
b["knife_karambat_equip"] = "rbxassetid://18742841521"
b["knife_karambat_heavyattack1"] = "rbxassetid://18742868264"
b["knife_karambat_idle"] = "rbxassetid://18742849437"
b["knife_karambat_inspect"] = "rbxassetid://18742879471"
b["knife_karambat_sprint"] = "rbxassetid://18742894186"
b["knife_karambit_attack1"] = "rbxassetid://18742860878"
b["knife_karambit_attack2"] = "rbxassetid://18742864831"
b["knife_karambit_equip"] = "rbxassetid://18742841521"
b["knife_karambit_heavyattack1"] = "rbxassetid://18742868264"
b["knife_karambit_heavyattack_hit"] = "rbxassetid://18742872634"
b["knife_karambit_idle"] = "rbxassetid://18742849437"
b["knife_karambit_inspect"] = "rbxassetid://18742879471"
b["knife_karambit_inspect_rare"] = "rbxassetid://18742879471"
b["knife_karambit_sprint"] = "rbxassetid://18742894186"
b["knife_keylisong_attack1"] = "rbxassetid://100199777831515"
b["knife_keylisong_attack2"] = "rbxassetid://76981758062644"
b["knife_keylisong_equip"] = "rbxassetid://130021374819064"
b["knife_keylisong_heavyattack1"] = "rbxassetid://125644419135995"
b["knife_keylisong_heavyattack_hit"] = "rbxassetid://123415605337684"
b["knife_keylisong_idle"] = "rbxassetid://90095202332049"
b["knife_keylisong_inspect"] = "rbxassetid://86667035849478"
b["knife_keylisong_sprint"] = "rbxassetid://79696764086908"
b["knife_keyrambit_attack1"] = "rbxassetid://18742860878"
b["knife_keyrambit_attack2"] = "rbxassetid://18742864831"
b["knife_keyrambit_equip"] = "rbxassetid://18742841521"
b["knife_keyrambit_heavyattack1"] = "rbxassetid://18742868264"
b["knife_keyrambit_heavyattack_hit"] = "rbxassetid://18742872634"
b["knife_keyrambit_idle"] = "rbxassetid://18742849437"
b["knife_keyrambit_inspect"] = "rbxassetid://18742879471"
b["knife_keyrambit_sprint"] = "rbxassetid://18742894186"
b["knife_machete_attack1"] = "rbxassetid://87806906156501"
b["knife_machete_attack2"] = "rbxassetid://112416358668433"
b["knife_machete_equip"] = "rbxassetid://101669347448454"
b["knife_machete_heavyattack1"] = "rbxassetid://111333867347851"
b["knife_machete_heavyattack_hit"] = "rbxassetid://123603318735114"
b["knife_machete_idle"] = "rbxassetid://123997964992177"
b["knife_machete_inspect"] = "rbxassetid://139911548094049"
b["knife_machete_inspect_rare"] = "rbxassetid://139911548094049"
b["knife_machete_sprint"] = "rbxassetid://108340966932515"
b["knife_pencil_attack1"] = "rbxassetid://132855854009455"
b["knife_pencil_attack2"] = "rbxassetid://113749609796354"
b["knife_pencil_equip"] = "rbxassetid://80229159202635"
b["knife_pencil_heavyattack1"] = "rbxassetid://113801567235608"
b["knife_pencil_heavyattack_hit"] = "rbxassetid://82947020987630"
b["knife_pencil_idle"] = "rbxassetid://103922766408805"
b["knife_pencil_inspect"] = "rbxassetid://121051466122511"
b["knife_pencil_inspect_rare"] = "rbxassetid://121051466122511"
b["knife_pencil_sprint"] = "rbxassetid://102764817412825"
b["knife_sprint"] = "rbxassetid://12886796453"
b["maul_attack1"] = "rbxassetid://106604256709247"
b["maul_attack2"] = "rbxassetid://89749875065644"
b["maul_banhammer_attack1"] = "rbxassetid://106604256709247"
b["maul_banhammer_attack2"] = "rbxassetid://89749875065644"
b["maul_charge_intro"] = "rbxassetid://74483042385971"
b["maul_charge_loop"] = "rbxassetid://107266465204815"
b["maul_charge_outro"] = "rbxassetid://105628753095053"
b["maul_equip"] = "rbxassetid://86001036209496"
b["maul_idle"] = "rbxassetid://87042341232425"
b["maul_inspect"] = "rbxassetid://93658927351349"
b["maul_slam_intro"] = "rbxassetid://123193601075296"
b["maul_slam_loop"] = "rbxassetid://87254412149828"
b["maul_slam_outro"] = "rbxassetid://98778214016089"
b["maul_sleighmaul_attack1"] = "rbxassetid://106604256709247"
b["maul_sleighmaul_attack2"] = "rbxassetid://89749875065644"
b["maul_sleighmaul_charge_outro"] = "rbxassetid://105628753095053"
b["maul_sprint"] = "rbxassetid://130533842232186"
b["maul_starforgemaul_attack1"] = "rbxassetid://106604256709247"
b["maul_starforgemaul_attack2"] = "rbxassetid://89749875065644"
b["medkit_boxofchocolates_equip"] = "rbxassetid://102404234519543"
b["medkit_boxofchocolates_idle"] = "rbxassetid://101384793202664"
b["medkit_boxofchocolates_inspect"] = "rbxassetid://131686935405881"
b["medkit_boxofchocolates_sprint"] = "rbxassetid://80071610349234"
b["medkit_boxofchocolates_use"] = "rbxassetid://98207968795604"
b["medkit_boxofchocolates_use_quick"] = "rbxassetid://105191866364479"
b["medkit_bucketofcandy_equip"] = "rbxassetid://119978097963336"
b["medkit_bucketofcandy_idle"] = "rbxassetid://130335495105654"
b["medkit_bucketofcandy_inspect"] = "rbxassetid://71076970298091"
b["medkit_bucketofcandy_sprint"] = "rbxassetid://131142884928572"
b["medkit_bucketofcandy_use"] = "rbxassetid://129891449854042"
b["medkit_bucketofcandy_use_quick"] = "rbxassetid://70512622419347"
b["medkit_equip"] = "rbxassetid://13437797120"
b["medkit_icecream_equip"] = "rbxassetid://125117198599060"
b["medkit_icecream_idle"] = "rbxassetid://79096246794515"
b["medkit_icecream_inspect"] = "rbxassetid://117172464049925"
b["medkit_icecream_sprint"] = "rbxassetid://109221362981539"
b["medkit_icecream_use"] = "rbxassetid://129172470189135"
b["medkit_icecream_use_quick"] = "rbxassetid://79654162483185"
b["medkit_idle"] = "rbxassetid://13437801643"
b["medkit_inspect"] = "rbxassetid://13437816050"
b["medkit_laptop_equip"] = "rbxassetid://74779247512135"
b["medkit_laptop_idle"] = "rbxassetid://140705688469607"
b["medkit_laptop_inspect"] = "rbxassetid://101520056323490"
b["medkit_laptop_inspect_rare"] = "rbxassetid://93950020034372"
b["medkit_laptop_sprint"] = "rbxassetid://130542765303201"
b["medkit_laptop_use"] = "rbxassetid://75591243949775"
b["medkit_laptop_use_quick"] = "rbxassetid://127669453468764"
b["medkit_medkitty_equip"] = "rbxassetid://125702854498615"
b["medkit_medkitty_idle"] = "rbxassetid://107279115994172"
b["medkit_medkitty_inspect"] = "rbxassetid://100889196535171"
b["medkit_medkitty_sprint"] = "rbxassetid://71543221157500"
b["medkit_medkitty_use"] = "rbxassetid://110347503562914"
b["medkit_medkitty_use_quick"] = "rbxassetid://111869708774983"
b["medkit_milkcookies_equip"] = "rbxassetid://136037824054254"
b["medkit_milkcookies_idle"] = "rbxassetid://88755378283243"
b["medkit_milkcookies_inspect"] = "rbxassetid://82996474970905"
b["medkit_milkcookies_sprint"] = "rbxassetid://74472673596602"
b["medkit_milkcookies_use"] = "rbxassetid://125083681862025"
b["medkit_milkcookies_use_quick"] = "rbxassetid://130281150831400"
b["medkit_sandwich_equip"] = "rbxassetid://18128493215"
b["medkit_sandwich_idle"] = "rbxassetid://18128523246"
b["medkit_sandwich_inspect"] = "rbxassetid://18128519617"
b["medkit_sandwich_sprint"] = "rbxassetid://18128515435"
b["medkit_sandwich_use"] = "rbxassetid://18128529819"
b["medkit_sandwich_use_quick"] = "rbxassetid://18128547498"
b["medkit_sprint"] = "rbxassetid://13437818586"
b["medkit_use"] = "rbxassetid://13437821805"
b["medkit_use_quick"] = "rbxassetid://17123088750"
b["minigun_charge_finish"] = "rbxassetid://17246078139"
b["minigun_charge_loop"] = "rbxassetid://17246072427"
b["minigun_charge_start"] = "rbxassetid://17246064123"
b["minigun_equip"] = "rbxassetid://17245211573"
b["minigun_fighterjet_charge_finish"] = "rbxassetid://134137051449040"
b["minigun_fighterjet_charge_loop"] = "rbxassetid://72003025592807"
b["minigun_fighterjet_charge_start"] = "rbxassetid://77199969923734"
b["minigun_fighterjet_equip"] = "rbxassetid://127180554423985"
b["minigun_fighterjet_idle"] = "rbxassetid://119991591578295"
b["minigun_fighterjet_inspect"] = "rbxassetid://99090979665873"
b["minigun_fighterjet_sprint"] = "rbxassetid://117002953469530"
b["minigun_idle"] = "rbxassetid://17245230599"
b["minigun_inspect"] = "rbxassetid://17245250490"
b["minigun_pixelminigun_charge_finish"] = "rbxassetid://18768408669"
b["minigun_pixelminigun_charge_loop"] = "rbxassetid://18768414513"
b["minigun_pixelminigun_charge_start"] = "rbxassetid://18768403866"
b["minigun_pixelminigun_equip"] = "rbxassetid://18768324323"
b["minigun_pixelminigun_idle"] = "rbxassetid://18768398606"
b["minigun_pixelminigun_inspect"] = "rbxassetid://18768368592"
b["minigun_pixelminigun_sprint"] = "rbxassetid://18768394461"
b["minigun_sharkminigun_charge_finish"] = "rbxassetid://103254917833659"
b["minigun_sharkminigun_charge_loop"] = "rbxassetid://121730655035520"
b["minigun_sharkminigun_charge_start"] = "rbxassetid://134982381221959"
b["minigun_sharkminigun_equip"] = "rbxassetid://81664709030327"
b["minigun_sharkminigun_idle"] = "rbxassetid://89689066431690"
b["minigun_sharkminigun_inspect"] = "rbxassetid://123014402763056"
b["minigun_sharkminigun_sprint"] = "rbxassetid://139865959124000"
b["minigun_sprint"] = "rbxassetid://17245240621"
b["minigun_wrappedminigun_equip"] = "rbxassetid://17245211573"
b["molotov_archmolotov_equip"] = "rbxassetid://105286328461293"
b["molotov_archmolotov_idle"] = "rbxassetid://130890606219657"
b["molotov_archmolotov_inspect"] = "rbxassetid://88107915246935"
b["molotov_archmolotov_lob_finish"] = "rbxassetid://83054004017423"
b["molotov_archmolotov_lob_idle"] = "rbxassetid://91338262765626"
b["molotov_archmolotov_lob_start"] = "rbxassetid://123805359969385"
b["molotov_archmolotov_sprint"] = "rbxassetid://82258769760018"
b["molotov_archmolotov_throw_finish"] = "rbxassetid://103368468206884"
b["molotov_archmolotov_throw_idle"] = "rbxassetid://107366986555676"
b["molotov_archmolotov_throw_start"] = "rbxassetid://130490014449490"
b["molotov_campfirestick_equip"] = "rbxassetid://14509948480"
b["molotov_coffee_idle"] = "rbxassetid://14509967864"
b["molotov_coffee_inspect"] = "rbxassetid://17814343961"
b["molotov_cuddlebomb_idle"] = "rbxassetid://138764713369182"
b["molotov_fizzbomb_idle"] = "rbxassetid://134840101984538"
b["molotov_hotcoals_equip"] = "rbxassetid://131765857557768"
b["molotov_hotcoals_idle"] = "rbxassetid://98354023638551"
b["molotov_hotcoals_lob_finish"] = "rbxassetid://87253330127448"
b["molotov_hotcoals_lob_idle"] = "rbxassetid://139307957641580"
b["molotov_hotcoals_lob_start"] = "rbxassetid://92022828926411"
b["molotov_hotcoals_throw_finish"] = "rbxassetid://97185294334435"
b["molotov_hotcoals_throw_idle"] = "rbxassetid://105809346534293"
b["molotov_hotcoals_throw_start"] = "rbxassetid://97142312196752"
b["molotov_idle"] = "rbxassetid://14509967864"
b["molotov_keynade_idle"] = "rbxassetid://138613177890181"
b["molotov_lavalamp_idle"] = "rbxassetid://14509967864"
b["molotov_pixelflashbang_idle"] = "rbxassetid://112806875793096"
b["molotov_pizzabox_idle"] = "rbxassetid://78331784747046"
b["molotov_shipinabottle_equip"] = "rbxassetid://108738829723811"
b["molotov_shipinabottle_idle"] = "rbxassetid://76045713161247"
b["molotov_shipinabottle_inspect"] = "rbxassetid://120053214213856"
b["molotov_shipinabottle_lob_finish"] = "rbxassetid://79715412860752"
b["molotov_shipinabottle_lob_idle"] = "rbxassetid://120511815171005"
b["molotov_shipinabottle_lob_start"] = "rbxassetid://71209071682410"
b["molotov_shipinabottle_sprint"] = "rbxassetid://136488450161338"
b["molotov_shipinabottle_throw_finish"] = "rbxassetid://139436541246116"
b["molotov_shipinabottle_throw_idle"] = "rbxassetid://120511815171005"
b["molotov_shipinabottle_throw_start"] = "rbxassetid://71209071682410"
b["molotov_teleportdisc_idle"] = "rbxassetid://83126250721355"
b["molotov_warpeye_idle"] = "rbxassetid://127023134645174"
b["molotov_warpstar_idle"] = "rbxassetid://72494043407021"
b["paintballgun_bobagun_inspect_rare"] = "rbxassetid://100079914950531"
b["paintballgun_bobagun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_braingun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_equip"] = "rbxassetid://17091614951"
b["paintballgun_idle"] = "rbxassetid://17091725958"
b["paintballgun_inspect"] = "rbxassetid://17091628355"
b["paintballgun_ketchupgun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_lemonadegun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_paintballoongun_reload"] = "rbxassetid://17091638436"
b["paintballgun_paintballoongun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_reload"] = "rbxassetid://17091638436"
b["paintballgun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_slimegun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_snowballgun_shoot1"] = "rbxassetid://17091647837"
b["paintballgun_sprint"] = "rbxassetid://17091656898"
b["paintballgun_throw"] = "rbxassetid://92434504697148"
b["permafrost_equip"] = "rbxassetid://135788901539002"
b["permafrost_idle"] = "rbxassetid://101235694402253"
b["permafrost_inspect"] = "rbxassetid://140544068349290"
b["permafrost_permasand_inspect"] = "rbxassetid://140544068349290"
b["permafrost_permasand_reload"] = "rbxassetid://72943194687792"
b["permafrost_permasand_shoot1"] = "rbxassetid://109487359043648"
b["permafrost_permasand_throw"] = "rbxassetid://132291298412377"
b["permafrost_reload"] = "rbxassetid://72943194687792"
b["permafrost_shoot1"] = "rbxassetid://109487359043648"
b["permafrost_sprint"] = "rbxassetid://85664711913276"
b["permafrost_starforgepermafrost_shoot1"] = "rbxassetid://109487359043648"
b["permafrost_temporalpermafrost_equip"] = "rbxassetid://135788901539002"
b["permafrost_temporalpermafrost_shoot1"] = "rbxassetid://109487359043648"
b["permafrost_throw"] = "rbxassetid://132291298412377"
b["revolver_boneclawrevolver_quickshot"] = "rbxassetid://17279511949"
b["revolver_boneclawrevolver_shoot1"] = "rbxassetid://14240539145"
b["revolver_cruiserevolver_equip"] = "rbxassetid://133749172910819"
b["revolver_cruiserevolver_equip_empty"] = "rbxassetid://99768491660713"
b["revolver_cruiserevolver_idle"] = "rbxassetid://88607637610860"
b["revolver_cruiserevolver_idle_empty"] = "rbxassetid://114194793618154"
b["revolver_cruiserevolver_inspect"] = "rbxassetid://109162204711494"
b["revolver_cruiserevolver_inspect_empty"] = "rbxassetid://120549520937216"
b["revolver_cruiserevolver_quickshot"] = "rbxassetid://97936759019675"
b["revolver_cruiserevolver_reload"] = "rbxassetid://118984736400386"
b["revolver_cruiserevolver_reload_empty"] = "rbxassetid://106102031760062"
b["revolver_cruiserevolver_shoot1"] = "rbxassetid://89763488524735"
b["revolver_cruiserevolver_shoot_final"] = "rbxassetid://77728466345443"
b["revolver_cruiserevolver_sprint"] = "rbxassetid://111809006862520"
b["revolver_cruiserevolver_sprint_empty"] = "rbxassetid://139107845426290"
b["revolver_deserteagle_equip"] = "rbxassetid://13154853798"
b["revolver_deserteagle_idle"] = "rbxassetid://13154895356"
b["revolver_deserteagle_inspect"] = "rbxassetid://13154906500"
b["revolver_deserteagle_quickshot"] = "rbxassetid://13154881027"
b["revolver_deserteagle_reload"] = "rbxassetid://13154930776"
b["revolver_deserteagle_reload_empty"] = "rbxassetid://13154926508"
b["revolver_deserteagle_shoot1"] = "rbxassetid://13154881027"
b["revolver_deserteagle_shoot_final"] = "rbxassetid://13154885740"
b["revolver_deserteagle_sprint"] = "rbxassetid://13154919676"
b["revolver_equip"] = "rbxassetid://14240512707"
b["revolver_idle"] = "rbxassetid://14240522872"
b["revolver_inspect"] = "rbxassetid://14240489357"
b["revolver_keyvolver_equip"] = "rbxassetid://84138589142138"
b["revolver_keyvolver_equip_empty"] = "rbxassetid://116651140159923"
b["revolver_keyvolver_idle"] = "rbxassetid://91577443060643"
b["revolver_keyvolver_idle_empty"] = "rbxassetid://140310580827476"
b["revolver_keyvolver_inspect"] = "rbxassetid://135350552290102"
b["revolver_keyvolver_inspect_empty"] = "rbxassetid://114774175871004"
b["revolver_keyvolver_quickshot"] = "rbxassetid://77315821032705"
b["revolver_keyvolver_reload"] = "rbxassetid://76088917064213"
b["revolver_keyvolver_reload_empty"] = "rbxassetid://125324249312147"
b["revolver_keyvolver_shoot1"] = "rbxassetid://122075161812586"
b["revolver_keyvolver_shoot_final"] = "rbxassetid://124991831074522"
b["revolver_keyvolver_sprint"] = "rbxassetid://119881332919607"
b["revolver_keyvolver_sprint_empty"] = "rbxassetid://87231693432912"
b["revolver_peppergun_equip"] = "rbxassetid://97880134425387"
b["revolver_peppergun_equip_empty"] = "rbxassetid://79411410494868"
b["revolver_peppergun_idle"] = "rbxassetid://120830817971670"
b["revolver_peppergun_idle_empty"] = "rbxassetid://87131754536429"
b["revolver_peppergun_inspect"] = "rbxassetid://85960422993700"
b["revolver_peppergun_inspect_empty"] = "rbxassetid://83593711590927"
b["revolver_peppergun_quickshot"] = "rbxassetid://114281111962535"
b["revolver_peppergun_reload"] = "rbxassetid://113487790313668"
b["revolver_peppergun_reload_empty"] = "rbxassetid://135886692737051"
b["revolver_peppergun_shoot1"] = "rbxassetid://129218999592808"
b["revolver_peppergun_shoot_final"] = "rbxassetid://127096212738416"
b["revolver_peppergun_sprint"] = "rbxassetid://111866319749291"
b["revolver_peppergun_sprint_empty"] = "rbxassetid://112433961130501"
b["revolver_peppermintsheriff_equip"] = "rbxassetid://108300193907109"
b["revolver_peppermintsheriff_idle"] = "rbxassetid://99955048196277"
b["revolver_peppermintsheriff_inspect"] = "rbxassetid://131859054385320"
b["revolver_peppermintsheriff_quickshot"] = "rbxassetid://139945997186504"
b["revolver_peppermintsheriff_reload"] = "rbxassetid://108180442239756"
b["revolver_peppermintsheriff_reload_empty"] = "rbxassetid://104629734165265"
b["revolver_peppermintsheriff_shoot1"] = "rbxassetid://139945997186504"
b["revolver_peppermintsheriff_sprint"] = "rbxassetid://100411565098991"
b["revolver_quickshot"] = "rbxassetid://17279511949"
b["revolver_reload"] = "rbxassetid://14240528877"
b["revolver_reload_empty"] = "rbxassetid://16044334617"
b["revolver_sheriff_equip"] = "rbxassetid://108300193907109"
b["revolver_sheriff_idle"] = "rbxassetid://99955048196277"
b["revolver_sheriff_inspect"] = "rbxassetid://131859054385320"
b["revolver_sheriff_quickshot"] = "rbxassetid://139945997186504"
b["revolver_sheriff_reload"] = "rbxassetid://108180442239756"
b["revolver_sheriff_reload_empty"] = "rbxassetid://104629734165265"
b["revolver_sheriff_shoot1"] = "rbxassetid://139945997186504"
b["revolver_sheriff_sprint"] = "rbxassetid://100411565098991"
b["revolver_shoot1"] = "rbxassetid://14240539145"
b["revolver_sprint"] = "rbxassetid://14240535039"
b["riotshield_attack1"] = "rbxassetid://123168926126302"
b["riotshield_attack2"] = "rbxassetid://107451146275032"
b["riotshield_energyshield_attack1"] = "rbxassetid://123168926126302"
b["riotshield_energyshield_attack2"] = "rbxassetid://107451146275032"
b["riotshield_energyshield_equip"] = "rbxassetid://88688485300271"
b["riotshield_equip"] = "rbxassetid://88688485300271"
b["riotshield_idle"] = "rbxassetid://113424922520630"
b["riotshield_inspect"] = "rbxassetid://123199510530979"
b["riotshield_sprint"] = "rbxassetid://94316606969756"
b["rngdice_equip"] = "rbxassetid://91881102017810"
b["rngdice_idle"] = "rbxassetid://98915052561603"
b["rngdice_inspect"] = "rbxassetid://135632661338689"
b["rngdice_sprint"] = "rbxassetid://119511529904142"
b["rngdice_use"] = "rbxassetid://119412082511275"
b["rpg_equip"] = "rbxassetid://13335178466"
b["rpg_idle"] = "rbxassetid://13335180955"
b["rpg_inspect"] = "rbxassetid://13335184987"
b["rpg_inspect_rare"] = "rbxassetid://13396781660"
b["rpg_reload"] = "rbxassetid://13335191169"
b["rpg_rocketlauncher_equip"] = "rbxassetid://112967181529004"
b["rpg_rocketlauncher_idle"] = "rbxassetid://82972943629410"
b["rpg_rocketlauncher_inspect"] = "rbxassetid://119225703794121"
b["rpg_rocketlauncher_inspect_rare"] = "rbxassetid://119225703794121"
b["rpg_rocketlauncher_reload"] = "rbxassetid://102363612297181"
b["rpg_rocketlauncher_shoot1"] = "rbxassetid://74886439860700"
b["rpg_rocketlauncher_sprint"] = "rbxassetid://120327568662520"
b["rpg_rpkey_equip"] = "rbxassetid://13335178466"
b["rpg_shoot1"] = "rbxassetid://13335195024"
b["rpg_sprint"] = "rbxassetid://13335193000"
b["satchel_advancedsatchel_detonate"] = "rbxassetid://102330687628603"
b["satchel_archmolotov_equip"] = "rbxassetid://105286328461293"
b["satchel_campfirestick_equip"] = "rbxassetid://14509948480"
b["satchel_cuddlebomb_equip"] = "rbxassetid://79844736691092"
b["satchel_detonate"] = "rbxassetid://102330687628603"
b["satchel_equip"] = "rbxassetid://14509948480"
b["satchel_fizzbomb_equip"] = "rbxassetid://106136416209642"
b["satchel_hotcoals_equip"] = "rbxassetid://131765857557768"
b["satchel_jinglegrenade_equip"] = "rbxassetid://14509948480"
b["satchel_keynade_equip"] = "rbxassetid://99784649946058"
b["satchel_lifeguardsatchel_detonate"] = "rbxassetid://102330687628603"
b["satchel_pixelflashbang_equip"] = "rbxassetid://136753110631418"
b["satchel_pizzabox_detonate"] = "rbxassetid://134257516162939"
b["satchel_pizzabox_equip"] = "rbxassetid://128110109032193"
b["satchel_pizzabox_idle"] = "rbxassetid://78331784747046"
b["satchel_pizzabox_inspect"] = "rbxassetid://119237953316599"
b["satchel_pizzabox_lob_finish"] = "rbxassetid://106126753266199"
b["satchel_pizzabox_lob_idle"] = "rbxassetid://96451984151099"
b["satchel_pizzabox_lob_start"] = "rbxassetid://116814363519730"
b["satchel_pizzabox_sprint"] = "rbxassetid://109715465677272"
b["satchel_pizzabox_throw_finish"] = "rbxassetid://106126753266199"
b["satchel_pizzabox_throw_idle"] = "rbxassetid://96451984151099"
b["satchel_pizzabox_throw_start"] = "rbxassetid://116814363519730"
b["satchel_potionsatchel_detonate"] = "rbxassetid://102330687628603"
b["satchel_shipinabottle_equip"] = "rbxassetid://108738829723811"
b["satchel_suspiciousgift_equip"] = "rbxassetid://14509948480"
b["satchel_teleportdisc_equip"] = "rbxassetid://83325587921561"
b["satchel_warpeye_equip"] = "rbxassetid://136448352154525"
b["satchel_warpstar_equip"] = "rbxassetid://125008724396129"
b["scepter_equip"] = "rbxassetid://92503956908042"
b["scepter_idle"] = "rbxassetid://139364535120411"
b["scepter_inspect"] = "rbxassetid://104670697482252"
b["scepter_shoot1"] = "rbxassetid://131158883774652"
b["scepter_sprint"] = "rbxassetid://126699971906228"
b["scythe_anchor_attack1"] = "rbxassetid://14098261698"
b["scythe_anchor_attack2"] = "rbxassetid://14098268759"
b["scythe_attack1"] = "rbxassetid://14098261698"
b["scythe_attack2"] = "rbxassetid://14098268759"
b["scythe_batscythe_attack1"] = "rbxassetid://14098261698"
b["scythe_batscythe_attack2"] = "rbxassetid://14098268759"
b["scythe_bugnet_attack1"] = "rbxassetid://106103094958053"
b["scythe_bugnet_attack2"] = "rbxassetid://114793103297427"
b["scythe_bugnet_equip"] = "rbxassetid://72581859641113"
b["scythe_bugnet_idle"] = "rbxassetid://104640627790913"
b["scythe_bugnet_inspect"] = "rbxassetid://77903446956736"
b["scythe_bugnet_sprint"] = "rbxassetid://106477393728511"
b["scythe_cryoscythe_attack1"] = "rbxassetid://14098261698"
b["scythe_cryoscythe_attack2"] = "rbxassetid://14098268759"
b["scythe_cryoscythe_equip"] = "rbxassetid://14138291124"
b["scythe_crystalscythe_attack1"] = "rbxassetid://82483342316178"
b["scythe_crystalscythe_attack2"] = "rbxassetid://104468717779359"
b["scythe_crystalscythe_dash"] = "rbxassetid://121218508773058"
b["scythe_crystalscythe_equip"] = "rbxassetid://121781045768080"
b["scythe_crystalscythe_idle"] = "rbxassetid://120563323644494"
b["scythe_crystalscythe_inspect"] = "rbxassetid://94820576007871"
b["scythe_crystalscythe_sprint"] = "rbxassetid://93138391476596"
b["scythe_equip"] = "rbxassetid://14138291124"
b["scythe_idle"] = "rbxassetid://14098250940"
b["scythe_inspect"] = "rbxassetid://14098254579"
b["scythe_keythe_attack1"] = "rbxassetid://14098261698"
b["scythe_keythe_attack2"] = "rbxassetid://14098268759"
b["scythe_keythe_equip"] = "rbxassetid://14138291124"
b["scythe_palmscythe_attack1"] = "rbxassetid://76232089337054"
b["scythe_palmscythe_attack2"] = "rbxassetid://139513856268469"
b["scythe_palmscythe_dash"] = "rbxassetid://77356179142420"
b["scythe_palmscythe_equip"] = "rbxassetid://78181030042933"
b["scythe_palmscythe_idle"] = "rbxassetid://113290083282274"
b["scythe_palmscythe_inspect"] = "rbxassetid://107426936699023"
b["scythe_palmscythe_sprint"] = "rbxassetid://79980567306124"
b["scythe_sakurascythe_attack1"] = "rbxassetid://14098261698"
b["scythe_sakurascythe_attack2"] = "rbxassetid://14098268759"
b["scythe_sprint"] = "rbxassetid://14098257700"
b["shorty_balloonshorty_inspect_rare"] = "rbxassetid://13471205979"
b["shorty_balloonshorty_reload"] = "rbxassetid://13471211137"
b["shorty_balloonshorty_reload_empty"] = "rbxassetid://13471209686"
b["shorty_balloonshorty_shoot1"] = "rbxassetid://13471217688"
b["shorty_bubbleshorty_equip"] = "rbxassetid://103304496703448"
b["shorty_bubbleshorty_idle"] = "rbxassetid://83462381497679"
b["shorty_bubbleshorty_inspect"] = "rbxassetid://77469827771388"
b["shorty_bubbleshorty_inspect_rare"] = "rbxassetid://77469827771388"
b["shorty_bubbleshorty_reload"] = "rbxassetid://100396106586063"
b["shorty_bubbleshorty_reload_empty"] = "rbxassetid://74509986522967"
b["shorty_bubbleshorty_shoot1"] = "rbxassetid://128910102377563"
b["shorty_bubbleshorty_sprint"] = "rbxassetid://85445217925678"
b["shorty_cannonshorty_reload"] = "rbxassetid://119038521823829"
b["shorty_cannonshorty_reload_empty"] = "rbxassetid://82358126435680"
b["shorty_cannonshorty_shoot1"] = "rbxassetid://13471217688"
b["shorty_demonshorty_shoot1"] = "rbxassetid://13471217688"
b["shorty_equip"] = "rbxassetid://13471194741"
b["shorty_idle"] = "rbxassetid://13471198159"
b["shorty_inspect"] = "rbxassetid://13471203403"
b["shorty_inspect_rare"] = "rbxassetid://13471205979"
b["shorty_reload"] = "rbxassetid://13471211137"
b["shorty_reload2"] = "rbxassetid://119038521823829"
b["shorty_reload2_empty"] = "rbxassetid://82358126435680"
b["shorty_reload_empty"] = "rbxassetid://13471209686"
b["shorty_shoot1"] = "rbxassetid://13471217688"
b["shorty_sprint"] = "rbxassetid://13471215872"
b["shorty_wrappedshorty_equip"] = "rbxassetid://13471194741"
b["shotgun_balloonshotgun_equip"] = "rbxassetid://13512539232"
b["shotgun_balloonshotgun_inspect"] = "rbxassetid://13539030829"
b["shotgun_balloonshotgun_inspect_rare"] = "rbxassetid://93315729146822"
b["shotgun_balloonshotgun_reload_empty_finish2"] = "rbxassetid://13539199531"
b["shotgun_balloonshotgun_reload_empty_start"] = "rbxassetid://13512566172"
b["shotgun_balloonshotgun_reload_finish"] = "rbxassetid://13530568302"
b["shotgun_balloonshotgun_reload_segment"] = "rbxassetid://13512569119"
b["shotgun_balloonshotgun_shoot1"] = "rbxassetid://13512545291"
b["shotgun_broomstick_equip"] = "rbxassetid://13512539232"
b["shotgun_broomstick_shoot1"] = "rbxassetid://13512545291"
b["shotgun_cactusshotgun_shoot1"] = "rbxassetid://13512545291"
b["shotgun_equip"] = "rbxassetid://13512539232"
b["shotgun_hypershotgun_shoot1"] = "rbxassetid://13512545291"
b["shotgun_idle"] = "rbxassetid://13539007834"
b["shotgun_inspect"] = "rbxassetid://13539030829"
b["shotgun_inspect_rare"] = "rbxassetid://93315729146822"
b["shotgun_reload_empty_finish"] = "rbxassetid://13512572126"
b["shotgun_reload_empty_finish2"] = "rbxassetid://13539199531"
b["shotgun_reload_empty_start"] = "rbxassetid://13512566172"
b["shotgun_reload_finish"] = "rbxassetid://13530568302"
b["shotgun_reload_finish2"] = "rbxassetid://13539195649"
b["shotgun_reload_segment"] = "rbxassetid://13512569119"
b["shotgun_reload_start"] = "rbxassetid://13530523395"
b["shotgun_sharkshotgun_equip"] = "rbxassetid://90362197266411"
b["shotgun_sharkshotgun_idle"] = "rbxassetid://83532843952528"
b["shotgun_sharkshotgun_inspect"] = "rbxassetid://138321377796251"
b["shotgun_sharkshotgun_inspect_rare"] = "rbxassetid://138321377796251"
b["shotgun_sharkshotgun_reload_empty_finish2"] = "rbxassetid://125176862542444"
b["shotgun_sharkshotgun_reload_empty_start"] = "rbxassetid://126506498843699"
b["shotgun_sharkshotgun_reload_finish"] = "rbxassetid://82122260805728"
b["shotgun_sharkshotgun_reload_segment"] = "rbxassetid://135826654719839"
b["shotgun_sharkshotgun_reload_segment_final"] = "rbxassetid://82480781494153"
b["shotgun_sharkshotgun_reload_start"] = "rbxassetid://107086465094007"
b["shotgun_sharkshotgun_shoot1"] = "rbxassetid://103569629840651"
b["shotgun_sharkshotgun_sprint"] = "rbxassetid://120541915592589"
b["shotgun_shoot1"] = "rbxassetid://13512545291"
b["shotgun_shotkey_equip"] = "rbxassetid://116242819561717"
b["shotgun_shotkey_idle"] = "rbxassetid://96752276425565"
b["shotgun_shotkey_inspect"] = "rbxassetid://87442080531945"
b["shotgun_shotkey_inspect_empty"] = "rbxassetid://130034066004112"
b["shotgun_shotkey_inspect_rare"] = "rbxassetid://87442080531945"
b["shotgun_shotkey_reload_empty_finish2"] = "rbxassetid://133311700920375"
b["shotgun_shotkey_reload_empty_start"] = "rbxassetid://71864463423892"
b["shotgun_shotkey_reload_finish"] = "rbxassetid://134551698849845"
b["shotgun_shotkey_reload_segment"] = "rbxassetid://138670695095776"
b["shotgun_shotkey_reload_start"] = "rbxassetid://132872168301462"
b["shotgun_shotkey_shoot1"] = "rbxassetid://78706462366313"
b["shotgun_shotkey_shoot_aiming"] = "rbxassetid://134933454018055"
b["shotgun_shotkey_sprint"] = "rbxassetid://125528968404172"
b["shotgun_sprint"] = "rbxassetid://13539027128"
b["shotgun_wrappedshotgun_equip"] = "rbxassetid://13512539232"
b["slingshot_equip"] = "rbxassetid://17092021682"
b["slingshot_harp_equip"] = "rbxassetid://80703656934772"
b["slingshot_harp_idle"] = "rbxassetid://100188043011775"
b["slingshot_harp_inspect"] = "rbxassetid://117975672707737"
b["slingshot_harp_shoot1"] = "rbxassetid://109678106217466"
b["slingshot_harp_sprint"] = "rbxassetid://117710837823593"
b["slingshot_idle"] = "rbxassetid://17092028447"
b["slingshot_inspect"] = "rbxassetid://17092039611"
b["slingshot_keyshot_equip"] = "rbxassetid://124454012077670"
b["slingshot_keyshot_idle"] = "rbxassetid://82607603386898"
b["slingshot_keyshot_inspect"] = "rbxassetid://96617533039551"
b["slingshot_keyshot_shoot1"] = "rbxassetid://118520202102635"
b["slingshot_keyshot_sprint"] = "rbxassetid://74677497091356"
b["slingshot_palmshot_shoot1"] = "rbxassetid://17092050680"
b["slingshot_shoot1"] = "rbxassetid://17092050680"
b["slingshot_slingshotula_equip"] = "rbxassetid://17092021682"
b["slingshot_slingshotula_shoot1"] = "rbxassetid://17092050680"
b["slingshot_sprint"] = "rbxassetid://17092046323"
b["sniper_campfiresniper_equip"] = "rbxassetid://13269929260"
b["sniper_campfiresniper_inspect"] = "rbxassetid://13269934368"
b["sniper_campfiresniper_reload"] = "rbxassetid://13642104835"
b["sniper_campfiresniper_reload_empty"] = "rbxassetid://13269951125"
b["sniper_equip"] = "rbxassetid://13269929260"
b["sniper_eventhorizon_equip"] = "rbxassetid://81764105421530"
b["sniper_eventhorizon_idle"] = "rbxassetid://133028871112073"
b["sniper_eventhorizon_inspect"] = "rbxassetid://89426100452654"
b["sniper_eventhorizon_reload"] = "rbxassetid://121991964753861"
b["sniper_eventhorizon_reload_empty"] = "rbxassetid://130611507137983"
b["sniper_eventhorizon_shoot1"] = "rbxassetid://131324265853213"
b["sniper_eventhorizon_sprint"] = "rbxassetid://124791899818888"
b["sniper_eyethingsniper_shoot1"] = "rbxassetid://13269963346"
b["sniper_gingerbreadsniper_shoot1"] = "rbxassetid://13269963346"
b["sniper_hypersniper_shoot1"] = "rbxassetid://13269963346"
b["sniper_idle"] = "rbxassetid://13269931582"
b["sniper_inspect"] = "rbxassetid://13269934368"
b["sniper_keyper_equip"] = "rbxassetid://13269929260"
b["sniper_keyper_shoot1"] = "rbxassetid://13269963346"
b["sniper_krakensniper_equip"] = "rbxassetid://97269161662826"
b["sniper_krakensniper_idle"] = "rbxassetid://122333250697838"
b["sniper_krakensniper_inspect"] = "rbxassetid://79965994888534"
b["sniper_krakensniper_reload"] = "rbxassetid://88102326803932"
b["sniper_krakensniper_reload_empty"] = "rbxassetid://128301174476805"
b["sniper_krakensniper_shoot1"] = "rbxassetid://87253312972326"
b["sniper_krakensniper_sprint"] = "rbxassetid://80670660427868"
b["sniper_lightfifty_equip"] = "rbxassetid://114818940392026"
b["sniper_lightfifty_idle"] = "rbxassetid://81789774598930"
b["sniper_lightfifty_inspect"] = "rbxassetid://122525374319285"
b["sniper_lightfifty_reload"] = "rbxassetid://117218683517851"
b["sniper_lightfifty_reload_empty"] = "rbxassetid://79017350249627"
b["sniper_lightfifty_shoot1"] = "rbxassetid://89184616248758"
b["sniper_lightfifty_sprint"] = "rbxassetid://72817240680360"
b["sniper_pixelsniper_equip"] = "rbxassetid://17664629760"
b["sniper_pixelsniper_idle"] = "rbxassetid://17664646174"
b["sniper_pixelsniper_inspect"] = "rbxassetid://17664656355"
b["sniper_pixelsniper_reload"] = "rbxassetid://17664661034"
b["sniper_pixelsniper_reload_empty"] = "rbxassetid://17664666318"
b["sniper_pixelsniper_shoot1"] = "rbxassetid://17664683617"
b["sniper_pixelsniper_sprint"] = "rbxassetid://17664710801"
b["sniper_reload"] = "rbxassetid://13642104835"
b["sniper_reload_empty"] = "rbxassetid://13269951125"
b["sniper_shoot1"] = "rbxassetid://13269963346"
b["sniper_sprint"] = "rbxassetid://13321899382"
b["spear_attack1"] = "rbxassetid://93007697469897"
b["spear_attack2"] = "rbxassetid://140542457622393"
b["spear_equip"] = "rbxassetid://93289983857589"
b["spear_idle"] = "rbxassetid://78684857282298"
b["spear_inspect"] = "rbxassetid://126430509584608"
b["spear_sprint"] = "rbxassetid://89142960157509"
b["spear_throw"] = "rbxassetid://80570593089595"
b["spear_throw_final"] = "rbxassetid://121749365506317"
b["spear_thunderpike_attack1"] = "rbxassetid://93007697469897"
b["spear_thunderpike_attack2"] = "rbxassetid://140542457622393"
b["spray_boneclawspray_shoot1"] = "rbxassetid://83184613322262"
b["spray_boneclawspray_shoot_final"] = "rbxassetid://134694404748023"
b["spray_campfirespray_equip"] = "rbxassetid://89386540879282"
b["spray_campfirespray_idle"] = "rbxassetid://121796418973123"
b["spray_campfirespray_inspect"] = "rbxassetid://103348655385134"
b["spray_campfirespray_reload"] = "rbxassetid://89034766972384"
b["spray_campfirespray_reload_empty"] = "rbxassetid://118721010334901"
b["spray_campfirespray_shoot1"] = "rbxassetid://118251354044250"
b["spray_campfirespray_shoot_final"] = "rbxassetid://118251354044250"
b["spray_campfirespray_sprint"] = "rbxassetid://128126478925568"
b["spray_equip"] = "rbxassetid://76039637184194"
b["spray_idle"] = "rbxassetid://72139594132723"
b["spray_inspect"] = "rbxassetid://101291746039853"
b["spray_keyspray_equip"] = "rbxassetid://97582090350123"
b["spray_keyspray_idle"] = "rbxassetid://106021363331171"
b["spray_keyspray_inspect"] = "rbxassetid://134721015932538"
b["spray_keyspray_reload"] = "rbxassetid://97394747063759"
b["spray_keyspray_reload_empty"] = "rbxassetid://140179054239284"
b["spray_keyspray_shoot1"] = "rbxassetid://112716040145019"
b["spray_keyspray_shoot_final"] = "rbxassetid://121471178586540"
b["spray_keyspray_sprint"] = "rbxassetid://133874845611032"
b["spray_nailgun_reload_empty"] = "rbxassetid://114968443367098"
b["spray_nailgun_shoot1"] = "rbxassetid://83184613322262"
b["spray_nailgun_shoot_final"] = "rbxassetid://134694404748023"
b["spray_pinespray_shoot1"] = "rbxassetid://83184613322262"
b["spray_pinespray_shoot_final"] = "rbxassetid://134694404748023"
b["spray_reload"] = "rbxassetid://78199986436723"
b["spray_reload_empty"] = "rbxassetid://105154405257700"
b["spray_shoot1"] = "rbxassetid://83184613322262"
b["spray_shoot_final"] = "rbxassetid://134694404748023"
b["spray_spraybottle_equip"] = "rbxassetid://76039637184194"
b["spray_spraybottle_reload"] = "rbxassetid://122266428544149"
b["spray_spraybottle_reload_empty"] = "rbxassetid://130226847052923"
b["spray_spraybottle_shoot1"] = "rbxassetid://83184613322262"
b["spray_spraybottle_shoot_final"] = "rbxassetid://134694404748023"
b["spray_sprint"] = "rbxassetid://79677695706501"
b["subspacetripmine_equip"] = "rbxassetid://94365547657211"
b["subspacetripmine_idle"] = "rbxassetid://92088543519542"
b["subspacetripmine_inspect"] = "rbxassetid://137491701790888"
b["subspacetripmine_sprint"] = "rbxassetid://106561434138148"
b["subspacetripmine_use"] = "rbxassetid://129840517161835"
b["trowel_attack1"] = "rbxassetid://17131431965"
b["trowel_attack2"] = "rbxassetid://17131442249"
b["trowel_build"] = "rbxassetid://17132520954"
b["trowel_equip"] = "rbxassetid://17131400507"
b["trowel_idle"] = "rbxassetid://17131421814"
b["trowel_inspect"] = "rbxassetid://17131449446"
b["trowel_sprint"] = "rbxassetid://17131427586"
b["uzi_demonuzi_shoot1"] = "rbxassetid://14138281432"
b["uzi_duckyuzi_shoot1"] = "rbxassetid://14138281432"
b["uzi_electrouzi_reload"] = "rbxassetid://14138276657"
b["uzi_electrouzi_shoot1"] = "rbxassetid://14138281432"
b["uzi_equip"] = "rbxassetid://14138257464"
b["uzi_idle"] = "rbxassetid://14138268430"
b["uzi_inspect"] = "rbxassetid://14138270478"
b["uzi_keyzi_equip"] = "rbxassetid://128245025878841"
b["uzi_keyzi_idle"] = "rbxassetid://114529536180921"
b["uzi_keyzi_inspect"] = "rbxassetid://128515067091034"
b["uzi_keyzi_reload"] = "rbxassetid://119997151817807"
b["uzi_keyzi_shoot1"] = "rbxassetid://105713449228227"
b["uzi_keyzi_sprint"] = "rbxassetid://112066485549373"
b["uzi_moneygun_equip"] = "rbxassetid://139001927579440"
b["uzi_moneygun_idle"] = "rbxassetid://107487391279233"
b["uzi_moneygun_inspect"] = "rbxassetid://76403055241854"
b["uzi_moneygun_reload"] = "rbxassetid://96031828912967"
b["uzi_moneygun_shoot1"] = "rbxassetid://118788477258631"
b["uzi_moneygun_sprint"] = "rbxassetid://105164125596756"
b["uzi_pineuzi_shoot1"] = "rbxassetid://14138281432"
b["uzi_reload"] = "rbxassetid://14138276657"
b["uzi_shoot1"] = "rbxassetid://14138281432"
b["uzi_sprint"] = "rbxassetid://14138278538"
b["uzi_wateruzi_shoot1"] = "rbxassetid://14138281432"
b["warhorn_airhorn_use"] = "rbxassetid://120111163675397"
b["warhorn_boneclawhorn_equip"] = "rbxassetid://81951883744250"
b["warhorn_boneclawhorn_use"] = "rbxassetid://120111163675397"
b["warhorn_equip"] = "rbxassetid://81951883744250"
b["warhorn_idle"] = "rbxassetid://78544849697314"
b["warhorn_inspect"] = "rbxassetid://118241731290742"
b["warhorn_lifeguardwhistle_equip"] = "rbxassetid://120286779241974"
b["warhorn_lifeguardwhistle_idle"] = "rbxassetid://105842775487288"
b["warhorn_lifeguardwhistle_inspect"] = "rbxassetid://80670314109458"
b["warhorn_lifeguardwhistle_sprint"] = "rbxassetid://96864195463267"
b["warhorn_lifeguardwhistle_use"] = "rbxassetid://106759378699826"
b["warhorn_mammothhorn_use"] = "rbxassetid://120111163675397"
b["warhorn_megaphone_use"] = "rbxassetid://120111163675397"
b["warhorn_sprint"] = "rbxassetid://108185321380462"
b["warhorn_trumpet_use"] = "rbxassetid://120111163675397"
b["warhorn_use"] = "rbxassetid://120111163675397"
b["warper_arcanewarper_equip"] = "rbxassetid://120554083589647"
b["warper_arcanewarper_idle"] = "rbxassetid://135582873090025"
b["warper_arcanewarper_inspect"] = "rbxassetid://105635099415734"
b["warper_arcanewarper_shoot1"] = "rbxassetid://124192662575806"
b["warper_arcanewarper_sprint"] = "rbxassetid://100786363826458"
b["warper_bubbler_shoot1"] = "rbxassetid://87109276416874"
b["warper_electropunkwarper_shoot1"] = "rbxassetid://87109276416874"
b["warper_equip"] = "rbxassetid://135982161639168"
b["warper_hotelbell_equip"] = "rbxassetid://99406644405398"
b["warper_hotelbell_idle"] = "rbxassetid://125570761040083"
b["warper_hotelbell_inspect"] = "rbxassetid://85181104152247"
b["warper_hotelbell_shoot1"] = "rbxassetid://137751282854181"
b["warper_hotelbell_sprint"] = "rbxassetid://79507190660872"
b["warper_idle"] = "rbxassetid://72619181459840"
b["warper_inspect"] = "rbxassetid://140295106796455"
b["warper_shoot1"] = "rbxassetid://87109276416874"
b["warper_sprint"] = "rbxassetid://77779476917790"
b["warpstone_teleportdisc_equip"] = "rbxassetid://83325587921561"
b["warpstone_teleportdisc_idle"] = "rbxassetid://83126250721355"
b["warpstone_teleportdisc_inspect"] = "rbxassetid://81463244149507"
b["warpstone_teleportdisc_lob_finish"] = "rbxassetid://122981652688266"
b["warpstone_teleportdisc_lob_idle"] = "rbxassetid://82002899960688"
b["warpstone_teleportdisc_lob_start"] = "rbxassetid://101835359363518"
b["warpstone_teleportdisc_sprint"] = "rbxassetid://109386074761601"
b["warpstone_teleportdisc_throw_finish"] = "rbxassetid://82372984543974"
b["warpstone_teleportdisc_throw_idle"] = "rbxassetid://82002899960688"
b["warpstone_teleportdisc_throw_start"] = "rbxassetid://101835359363518"
b["warpstone_warpeye_equip"] = "rbxassetid://136448352154525"
b["warpstone_warpeye_idle"] = "rbxassetid://127023134645174"
b["warpstone_warpeye_inspect"] = "rbxassetid://72124077534136"
b["warpstone_warpeye_lob_finish"] = "rbxassetid://94841328368422"
b["warpstone_warpeye_lob_idle"] = "rbxassetid://95833970250310"
b["warpstone_warpeye_lob_start"] = "rbxassetid://115710622911452"
b["warpstone_warpeye_sprint"] = "rbxassetid://117226424385841"
b["warpstone_warpeye_throw_finish"] = "rbxassetid://110454659256897"
b["warpstone_warpeye_throw_idle"] = "rbxassetid://78898486523965"
b["warpstone_warpeye_throw_start"] = "rbxassetid://113379908468089"
b["warpstone_warpstar_equip"] = "rbxassetid://125008724396129"
b["warpstone_warpstar_idle"] = "rbxassetid://72494043407021"
b["warpstone_warpstar_inspect"] = "rbxassetid://133261026901410"
b["warpstone_warpstar_lob_finish"] = "rbxassetid://120087768543628"
b["warpstone_warpstar_lob_idle"] = "rbxassetid://125411282290620"
b["warpstone_warpstar_lob_start"] = "rbxassetid://136311704296058"
b["warpstone_warpstar_sprint"] = "rbxassetid://73396439794084"
b["warpstone_warpstar_throw_finish"] = "rbxassetid://85806895988629"
b["warpstone_warpstar_throw_idle"] = "rbxassetid://125411282290620"
b["warpstone_warpstar_throw_start"] = "rbxassetid://136311704296058"
b["wildcat_plasmawildcat_state1_shoot1"] = "rbxassetid://138430606971727"
b["wildcat_plasmawildcat_state2_shoot1"] = "rbxassetid://93857809941655"
b["wildcat_shadowwildcat_state1_equip"] = "rbxassetid://114427878844333"
b["wildcat_shadowwildcat_state1_idle"] = "rbxassetid://100383580428926"
b["wildcat_shadowwildcat_state1_inspect"] = "rbxassetid://97777548963731"
b["wildcat_shadowwildcat_state1_reload"] = "rbxassetid://134148459432865"
b["wildcat_shadowwildcat_state1_shoot1"] = "rbxassetid://89447403278328"
b["wildcat_shadowwildcat_state1_sprint"] = "rbxassetid://137928676958072"
b["wildcat_shadowwildcat_state2_equip"] = "rbxassetid://115425734373310"
b["wildcat_shadowwildcat_state2_idle"] = "rbxassetid://75254621108033"
b["wildcat_shadowwildcat_state2_inspect"] = "rbxassetid://120687893321689"
b["wildcat_shadowwildcat_state2_reload"] = "rbxassetid://84411472827236"
b["wildcat_shadowwildcat_state2_shoot1"] = "rbxassetid://112967864312357"
b["wildcat_shadowwildcat_state2_sprint"] = "rbxassetid://125210458790917"
b["wildcat_state1_equip"] = "rbxassetid://88813579505134"
b["wildcat_state1_idle"] = "rbxassetid://128913741989563"
b["wildcat_state1_inspect"] = "rbxassetid://120946011201823"
b["wildcat_state1_reload"] = "rbxassetid://81673037494131"
b["wildcat_state1_shoot1"] = "rbxassetid://138430606971727"
b["wildcat_state1_sprint"] = "rbxassetid://121209812823354"
b["wildcat_state2_equip"] = "rbxassetid://92222928077393"
b["wildcat_state2_idle"] = "rbxassetid://134773461791727"
b["wildcat_state2_inspect"] = "rbxassetid://119944008833717"
b["wildcat_state2_reload"] = "rbxassetid://74928980346058"
b["wildcat_state2_shoot1"] = "rbxassetid://93857809941655"
b["wildcat_state2_sprint"] = "rbxassetid://135764895692827"
end
local a = {}
do
local baseKeys = {
["assaultrifle_equip"]=true,
["assaultrifle_idle"]=true,
["assaultrifle_inspect"]=true,
["assaultrifle_reload"]=true,
["assaultrifle_shoot1"]=true,
["assaultrifle_sprint"]=true,
["battleaxe_attack1"]=true,
["battleaxe_attack2"]=true,
["battleaxe_equip"]=true,
["battleaxe_idle"]=true,
["battleaxe_inspect"]=true,
["battleaxe_spinattack"]=true,
["battleaxe_sprint"]=true,
["bow_charge"]=true,
["bow_charge_loop"]=true,
["bow_charge_release"]=true,
["bow_equip"]=true,
["bow_idle"]=true,
["bow_inspect"]=true,
["bow_reload"]=true,
["bow_shoot1"]=true,
["bow_sprint"]=true,
["burstrifle_equip"]=true,
["burstrifle_idle"]=true,
["burstrifle_inspect"]=true,
["burstrifle_reload"]=true,
["burstrifle_shoot1"]=true,
["burstrifle_sprint"]=true,
["chainsaw_attack1"]=true,
["chainsaw_attack2"]=true,
["chainsaw_equip"]=true,
["chainsaw_hold_finish"]=true,
["chainsaw_hold_loop"]=true,
["chainsaw_hold_start"]=true,
["chainsaw_idle"]=true,
["chainsaw_inspect"]=true,
["chainsaw_sprint"]=true,
["crossbow_equip"]=true,
["crossbow_idle"]=true,
["crossbow_inspect"]=true,
["crossbow_reload"]=true,
["crossbow_shoot1"]=true,
["crossbow_sprint"]=true,
["daggers_equip"]=true,
["daggers_idle"]=true,
["daggers_inspect"]=true,
["daggers_reload"]=true,
["daggers_shoot1"]=true,
["daggers_shoot2"]=true,
["daggers_sprint"]=true,
["distortion_equip"]=true,
["distortion_idle"]=true,
["distortion_inspect"]=true,
["distortion_shoot1"]=true,
["distortion_sprint"]=true,
["elixir_equip"]=true,
["energypistols_equip"]=true,
["energypistols_idle"]=true,
["energypistols_inspect"]=true,
["energypistols_shoot1"]=true,
["energypistols_sprint"]=true,
["energyrifle_equip"]=true,
["energyrifle_idle"]=true,
["energyrifle_inspect"]=true,
["energyrifle_shoot1"]=true,
["energyrifle_sprint"]=true,
["exogun_equip"]=true,
["exogun_idle"]=true,
["exogun_inspect"]=true,
["exogun_reload"]=true,
["exogun_shoot1"]=true,
["exogun_sprint"]=true,
["fists_attack1"]=true,
["fists_attack2"]=true,
["fists_equip"]=true,
["fists_idle"]=true,
["fists_inspect"]=true,
["fists_sprint"]=true,
["flamethrower_equip"]=true,
["flamethrower_idle"]=true,
["flamethrower_inspect"]=true,
["flaregun_equip"]=true,
["flaregun_equip_empty"]=true,
["flaregun_idle"]=true,
["flaregun_idle_empty"]=true,
["flaregun_inspect"]=true,
["flaregun_inspect_empty"]=true,
["flaregun_reload"]=true,
["flaregun_shoot1"]=true,
["flaregun_sprint"]=true,
["flaregun_sprint_empty"]=true,
["freezeray_equip"]=true,
["freezeray_idle"]=true,
["freezeray_inspect"]=true,
["freezeray_shoot1"]=true,
["freezeray_sprint"]=true,
["glasscannon_equip"]=true,
["glasscannon_idle"]=true,
["glasscannon_inspect"]=true,
["glasscannon_shoot1"]=true,
["glasscannon_sprint"]=true,
["grappler_equip"]=true,
["grappler_idle"]=true,
["grappler_inspect"]=true,
["grappler_pull"]=true,
["grappler_shoot"]=true,
["grappler_sprint"]=true,
["grenade_equip"]=true,
["grenade_idle"]=true,
["grenade_inspect"]=true,
["grenade_lob_finish"]=true,
["grenade_lob_idle"]=true,
["grenade_lob_start"]=true,
["grenade_lob_start_pinpull"]=true,
["grenade_sprint"]=true,
["grenade_throw_finish"]=true,
["grenade_throw_idle"]=true,
["grenade_throw_start"]=true,
["grenade_throw_start_pinpull"]=true,
["grenadelauncher_equip"]=true,
["grenadelauncher_idle"]=true,
["grenadelauncher_inspect"]=true,
["grenadelauncher_reload"]=true,
["grenadelauncher_shoot1"]=true,
["grenadelauncher_sprint"]=true,
["gunblade_attack1_blade"]=true,
["gunblade_attack2_blade"]=true,
["gunblade_attack_blade_onhit"]=true,
["gunblade_attack_blade_onhit2"]=true,
["gunblade_equip"]=true,
["gunblade_equip_blade"]=true,
["gunblade_idle"]=true,
["gunblade_idle_blade"]=true,
["gunblade_inspect"]=true,
["gunblade_inspect_blade"]=true,
["gunblade_shoot1"]=true,
["gunblade_sprint"]=true,
["gunblade_sprint_blade"]=true,
["gunblade_to_blade"]=true,
["gunblade_to_gun"]=true,
["gunblade_to_gun2"]=true,
["handgun_equip"]=true,
["handgun_idle"]=true,
["handgun_inspect"]=true,
["handgun_reload"]=true,
["handgun_reload_empty"]=true,
["handgun_shoot1"]=true,
["handgun_shoot_final"]=true,
["handgun_sprint"]=true,
["jumppad_equip"]=true,
["jumppad_idle"]=true,
["jumppad_inspect"]=true,
["jumppad_sprint"]=true,
["jumppad_use"]=true,
["katana_attack1"]=true,
["katana_attack2"]=true,
["katana_deflect1"]=true,
["katana_deflect2"]=true,
["katana_deflect3"]=true,
["katana_deflect4"]=true,
["katana_deflect5"]=true,
["katana_deflect_idle"]=true,
["katana_equip"]=true,
["katana_idle"]=true,
["katana_inspect"]=true,
["katana_inspect_rare"]=true,
["katana_sprint2"]=true,
["knife_attack1"]=true,
["knife_attack2"]=true,
["knife_equip"]=true,
["knife_heavyattack1"]=true,
["knife_idle"]=true,
["knife_inspect"]=true,
["knife_inspect_rare"]=true,
["knife_karambit_attack1"]=true,
["knife_karambit_attack2"]=true,
["knife_karambit_equip"]=true,
["knife_karambit_heavyattack1"]=true,
["knife_karambit_heavyattack_hit"]=true,
["knife_karambit_idle"]=true,
["knife_karambit_inspect"]=true,
["knife_karambit_sprint"]=true,
["knife_sprint"]=true,
["maul_attack1"]=true,
["maul_attack2"]=true,
["maul_equip"]=true,
["maul_idle"]=true,
["maul_inspect"]=true,
["maul_slam_intro"]=true,
["maul_slam_loop"]=true,
["maul_slam_outro"]=true,
["maul_sprint"]=true,
["medkit_equip"]=true,
["medkit_idle"]=true,
["medkit_inspect"]=true,
["medkit_sprint"]=true,
["medkit_use"]=true,
["medkit_use_quick"]=true,
["minigun_charge_finish"]=true,
["minigun_charge_loop"]=true,
["minigun_charge_start"]=true,
["minigun_equip"]=true,
["minigun_idle"]=true,
["minigun_inspect"]=true,
["minigun_sprint"]=true,
["molotov_idle"]=true,
["paintballgun_equip"]=true,
["paintballgun_idle"]=true,
["paintballgun_inspect"]=true,
["paintballgun_reload"]=true,
["paintballgun_shoot1"]=true,
["paintballgun_sprint"]=true,
["paintballgun_throw"]=true,
["permafrost_equip"]=true,
["permafrost_idle"]=true,
["permafrost_inspect"]=true,
["permafrost_reload"]=true,
["permafrost_shoot1"]=true,
["permafrost_sprint"]=true,
["permafrost_throw"]=true,
["revolver_equip"]=true,
["revolver_idle"]=true,
["revolver_inspect"]=true,
["revolver_quickshot"]=true,
["revolver_reload"]=true,
["revolver_reload_empty"]=true,
["revolver_shoot1"]=true,
["revolver_sprint"]=true,
["riotshield_attack1"]=true,
["riotshield_attack2"]=true,
["riotshield_equip"]=true,
["riotshield_idle"]=true,
["riotshield_inspect"]=true,
["riotshield_sprint"]=true,
["rngdice_equip"]=true,
["rngdice_idle"]=true,
["rngdice_inspect"]=true,
["rngdice_sprint"]=true,
["rngdice_use"]=true,
["rpg_equip"]=true,
["rpg_idle"]=true,
["rpg_inspect"]=true,
["rpg_inspect_rare"]=true,
["rpg_reload"]=true,
["rpg_shoot1"]=true,
["rpg_sprint"]=true,
["satchel_detonate"]=true,
["satchel_equip"]=true,
["scepter_equip"]=true,
["scepter_idle"]=true,
["scepter_inspect"]=true,
["scepter_shoot1"]=true,
["scepter_sprint"]=true,
["scythe_attack1"]=true,
["scythe_attack2"]=true,
["scythe_equip"]=true,
["scythe_idle"]=true,
["scythe_inspect"]=true,
["scythe_sprint"]=true,
["shorty_equip"]=true,
["shorty_idle"]=true,
["shorty_inspect"]=true,
["shorty_inspect_rare"]=true,
["shorty_reload"]=true,
["shorty_reload_empty"]=true,
["shorty_shoot1"]=true,
["shorty_sprint"]=true,
["shotgun_equip"]=true,
["shotgun_idle"]=true,
["shotgun_inspect"]=true,
["shotgun_inspect_rare"]=true,
["shotgun_reload_empty_finish2"]=true,
["shotgun_reload_empty_start"]=true,
["shotgun_reload_finish"]=true,
["shotgun_reload_segment"]=true,
["shotgun_reload_start"]=true,
["shotgun_shoot1"]=true,
["shotgun_sprint"]=true,
["slingshot_equip"]=true,
["slingshot_idle"]=true,
["slingshot_inspect"]=true,
["slingshot_shoot1"]=true,
["slingshot_sprint"]=true,
["sniper_equip"]=true,
["sniper_idle"]=true,
["sniper_inspect"]=true,
["sniper_reload"]=true,
["sniper_reload_empty"]=true,
["sniper_shoot1"]=true,
["sniper_sprint"]=true,
["spear_attack1"]=true,
["spear_attack2"]=true,
["spear_equip"]=true,
["spear_idle"]=true,
["spear_inspect"]=true,
["spear_sprint"]=true,
["spear_throw"]=true,
["spear_throw_final"]=true,
["spray_equip"]=true,
["spray_idle"]=true,
["spray_inspect"]=true,
["spray_reload"]=true,
["spray_reload_empty"]=true,
["spray_shoot1"]=true,
["spray_shoot_final"]=true,
["spray_sprint"]=true,
["subspacetripmine_equip"]=true,
["subspacetripmine_idle"]=true,
["subspacetripmine_inspect"]=true,
["subspacetripmine_sprint"]=true,
["subspacetripmine_use"]=true,
["trowel_attack1"]=true,
["trowel_attack2"]=true,
["trowel_build"]=true,
["trowel_equip"]=true,
["trowel_idle"]=true,
["trowel_inspect"]=true,
["trowel_sprint"]=true,
["uzi_equip"]=true,
["uzi_idle"]=true,
["uzi_inspect"]=true,
["uzi_reload"]=true,
["uzi_shoot1"]=true,
["uzi_sprint"]=true,
["warhorn_equip"]=true,
["warhorn_idle"]=true,
["warhorn_inspect"]=true,
["warhorn_sprint"]=true,
["warhorn_use"]=true,
["warper_equip"]=true,
["warper_idle"]=true,
["warper_inspect"]=true,
["warper_shoot1"]=true,
["warper_sprint"]=true,
["wildcat_state1_equip"]=true,
["wildcat_state1_idle"]=true,
["wildcat_state1_inspect"]=true,
["wildcat_state1_reload"]=true,
["wildcat_state1_shoot1"]=true,
["wildcat_state1_sprint"]=true,
["wildcat_state2_equip"]=true,
["wildcat_state2_idle"]=true,
["wildcat_state2_inspect"]=true,
["wildcat_state2_reload"]=true,
["wildcat_state2_shoot1"]=true,
["wildcat_state2_sprint"]=true,
}
for ey, id in pairs(b) do
if baseKeys[ey] then
local prefix = ey:match("^([^_]+)_")
if prefix then
a[prefix] = a[prefix] or {}
if not a[prefix][id] or #ey < #a[prefix][id] then a[prefix][id] = ey end
a["general"] = a["general"] or {}
if not a["general"][id] or #ey < #a["general"][id] then a["general"][id] = ey end
end
end
end
end
local ap = {
["Assault Rifle"] = "assaultrifle",
["Battle Axe"] = "battleaxe",
["Bow"] = "bow",
["Burst Rifle"] = "burstrifle",
["Chainsaw"] = "chainsaw",
["Crossbow"] = "crossbow",
["Daggers"] = "daggers",
["Distortion"] = "distortion",
["Elixir"] = "elixir",
["Energy Pistols"] = "energypistols",
["Energy Rifle"] = "energyrifle",
["Exogun"] = "exogun",
["Fists"] = "fists",
["Flamethrower"] = "flamethrower",
["Flare Gun"] = "flaregun",
["Flashbang"] = "grenade",
["Freeze Ray"] = "freezeray",
["Glass Cannon"] = "glasscannon",
["Glast Shard"] = "knife",
["Grappler"] = "grappler",
["Grenade"] = "grenade",
["Grenade Launcher"] = "grenadelauncher",
["Gunblade"] = "gunblade",
["Handgun"] = "handgun",
["Jump Pad"] = "jumppad",
["Katana"] = "katana",
["Knife"] = "knife",
["Maul"] = "maul",
["Medkit"] = "medkit",
["Minigun"] = "minigun",
["Molotov"] = "grenade",
["Paintball Gun"] = "paintballgun",
["Permafrost"] = "permafrost",
["RNG Dice"] = "rngdice",
["RPG"] = "rpg",
["Revolver"] = "revolver",
["Riot Shield"] = "riotshield",
["Satchel"] = "satchel",
["Scepter"] = "scepter",
["Scythe"] = "scythe",
["Shorty"] = "shorty",
["Shotgun"] = "shotgun",
["Slingshot"] = "slingshot",
["Smoke Grenade"] = "grenade",
["Sniper"] = "sniper",
["Spear"] = "spear",
["Spray"] = "spray",
["Subspace Tripmine"] = "subspacetripmine",
["Trowel"] = "trowel",
["Uzi"] = "uzi",
["War Horn"] = "warhorn",
["Warper"] = "warper",
["Warpstone"] = "grenade",
["Wildcat"] = "wildcat",
}
local function fb(gx)
return gx:lower():gsub("[^%a%d]", "")
end
local SC_animSpeed = {
["assaultrifle_akey47_reload"]=1.25,
["assaultrifle_aug_equip"]=1.288,
["assaultrifle_aug_reload"]=1.25,
["assaultrifle_augmentedrifle_equip"]=1.288,
["assaultrifle_augmentedrifle_reload"]=1.25,
["assaultrifle_gingerbreadaug_equip"]=1.288,
["assaultrifle_gingerbreadaug_reload"]=1.25,
["assaultrifle_gingerbreadaugmentedrifle_equip"]=1.288,
["assaultrifle_gingerbreadaugmentedrifle_reload"]=1.25,
["assaultrifle_reload"]=1.25,
["battleaxe_attack1"]=1.25,
["battleaxe_attack2"]=1.25,
["battleaxe_balloonaxe_attack1"]=1.25,
["battleaxe_balloonaxe_attack2"]=1.25,
["battleaxe_balloonaxe_spinattack"]=1.5,
["battleaxe_banaxe_attack1"]=1.25,
["battleaxe_banaxe_attack2"]=1.25,
["battleaxe_banaxe_spinattack"]=1.5,
["battleaxe_ceruleanaxe_attack1"]=1.25,
["battleaxe_ceruleanaxe_attack2"]=1.25,
["battleaxe_ceruleanaxe_spinattack"]=1.5,
["battleaxe_mimicaxe_attack1"]=1.25,
["battleaxe_mimicaxe_attack2"]=1.25,
["battleaxe_mimicaxe_spinattack"]=1.5,
["battleaxe_nordicaxe_attack1"]=1.25,
["battleaxe_nordicaxe_attack2"]=1.25,
["battleaxe_nordicaxe_spinattack"]=1.5,
["battleaxe_spinattack"]=1.5,
["battleaxe_theshred_attack1"]=1.25,
["battleaxe_theshred_attack2"]=1.25,
["battleaxe_theshred_spinattack"]=1.5,
["battleaxe_tikiaxe_attack1"]=1.25,
["battleaxe_tikiaxe_attack2"]=1.25,
["battleaxe_tikiaxe_spinattack"]=1.5,
["bow_balloonbow_reload"]=1.8,
["bow_charge"]=1.2777,
["bow_keybow_charge"]=1.2777,
["bow_reload"]=1.8,
["burstrifle_bullpupburst_idle"]=0.875,
["burstrifle_bullpupburst_reload"]=0.75,
["burstrifle_electrorifle_reload"]=0.75,
["burstrifle_famas_idle"]=0.875,
["burstrifle_famas_reload"]=0.75,
["burstrifle_idle"]=0.875,
["burstrifle_keystrifle_reload"]=0.75,
["burstrifle_pixelburst_idle"]=0.875,
["burstrifle_pixelburst_reload"]=0.75,
["burstrifle_reload"]=0.75,
["burstrifle_sandbullpupburst_idle"]=0.875,
["burstrifle_sandbullpupburst_reload"]=0.75,
["burstrifle_sandfamas_idle"]=0.875,
["burstrifle_sandfamas_reload"]=0.75,
["chainsaw_attack1"]=1.5,
["chainsaw_attack2"]=1.5,
["chainsaw_buzzsaw_attack1"]=1.5,
["chainsaw_buzzsaw_attack2"]=1.5,
["chainsaw_buzzsaw_hold_finish"]=2.38,
["chainsaw_buzzsaw_hold_loop"]=2,
["chainsaw_buzzsaw_hold_start"]=2,
["chainsaw_festivebuzzsaw_attack1"]=1.5,
["chainsaw_festivebuzzsaw_attack2"]=1.5,
["chainsaw_festivebuzzsaw_hold_finish"]=2.38,
["chainsaw_festivebuzzsaw_hold_loop"]=2,
["chainsaw_festivebuzzsaw_hold_start"]=2,
["chainsaw_handsaws_attack1"]=1.5,
["chainsaw_handsaws_attack2"]=1.5,
["chainsaw_handsaws_hold_finish"]=2.05,
["chainsaw_handsaws_hold_loop"]=2,
["chainsaw_handsaws_hold_start"]=1.667,
["chainsaw_hold_loop"]=2,
["chainsaw_hold_start"]=2,
["chainsaw_megadrill_hold_loop"]=2,
["chainsaw_megadrill_hold_start"]=1.333,
["crossbow_frostbitecrossbow_reload"]=2,
["crossbow_harpooncrossbow_idle"]=0.875,
["crossbow_harpooncrossbow_inspect"]=0.75,
["crossbow_harpooncrossbow_sprint"]=0.75,
["crossbow_idle"]=0.875,
["crossbow_inspect"]=0.75,
["crossbow_pixelcrossbow_idle"]=0.875,
["crossbow_pixelcrossbow_inspect"]=0.75,
["crossbow_pixelcrossbow_reload"]=2,
["crossbow_pixelcrossbow_sprint"]=0.75,
["crossbow_reload"]=2,
["crossbow_spidercrossbow_idle"]=0.875,
["crossbow_spidercrossbow_inspect"]=0.75,
["crossbow_spidercrossbow_sprint"]=0.75,
["crossbow_sprint"]=0.75,
["crossbow_violincrossbow_reload"]=2,
["daggers_aces_shoot1"]=1.25,
["daggers_aces_shoot2"]=1.25,
["daggers_batdaggers_shoot1"]=1.25,
["daggers_batdaggers_shoot2"]=1.25,
["daggers_brokenhearts_shoot1"]=1.25,
["daggers_brokenhearts_shoot2"]=1.25,
["daggers_crystaldaggers_shoot1"]=1.25,
["daggers_crystaldaggers_shoot2"]=1.25,
["daggers_curseddaggers_shoot1"]=1.25,
["daggers_curseddaggers_shoot2"]=1.25,
["daggers_shoot1"]=1.25,
["daggers_shoot2"]=1.25,
["daggers_shurikens_shoot1"]=1.25,
["daggers_shurikens_shoot2"]=1.25,
["daggers_sprint"]=0.75,
["daggers_toaster_shoot1"]=1.25,
["daggers_toaster_shoot2"]=1.25,
["daggers_toaster_sprint"]=0.75,
["energypistols_enerkeypistols_idle"]=0.75,
["energypistols_idle"]=0.75,
["energyrifle_enerkeyrifle_idle"]=0.75,
["energyrifle_idle"]=0.75,
["exogun_repulsor_reload"]=0.6,
["fists_fist_inspect"]=1.25,
["grappler_inspect"]=1.5,
["grappler_inspect2"]=1.5,
["grappler_lifeguardgrappler_inspect"]=1.5,
["grenade_hotcoals_lob_start"]=0.5,
["grenade_hotcoals_throw_start"]=0.5,
["grenade_jinglegrenade_lob_finish"]=1.25,
["grenade_keynade_lob_finish"]=1.25,
["grenade_lob_finish"]=1.25,
["grenade_pixelflashbang_lob_finish"]=1.25,
["grenade_pixelgrenade_lob_finish"]=1.25,
["grenade_shipinabottle_lob_finish"]=1.25,
["grenadelauncher_balloonlauncher_reload"]=1.28,
["grenadelauncher_gearnadelauncher_reload"]=1.28,
["grenadelauncher_reload"]=1.28,
["gunblade_attack_blade_onhit"]=1.5,
["gunblade_attack_blade_onhit2"]=1.5,
["gunblade_batblade_attack_blade_onhit"]=1.5,
["gunblade_batblade_attack_blade_onhit2"]=1.5,
["gunblade_crudegunblade_attack_blade_onhit"]=1.5,
["gunblade_crudegunblade_attack_blade_onhit2"]=1.5,
["gunblade_gunsaw_attack_blade_onhit"]=1.5,
["gunblade_gunsaw_attack_blade_onhit2"]=1.5,
["gunblade_gunsaw_to_blade"]=1.5,
["gunblade_gunsaw_to_gun2"]=1.36,
["gunblade_hypergunblade_attack_blade_onhit"]=1.5,
["gunblade_hypergunblade_attack_blade_onhit2"]=1.5,
["gunblade_to_blade"]=1.5,
["gunblade_to_gun2"]=1.36,
["handgun_blaster_shoot1"]=0.75,
["handgun_gingerbreadhandgun_shoot1"]=0.75,
["handgun_gumballhandgun_shoot1"]=0.75,
["handgun_handgun_reload"]=0.895,
["handgun_handgun_reload_empty"]=0.767,
["handgun_handgun_shoot1"]=0.75,
["handgun_pixelhandgun_shoot1"]=0.75,
["handgun_pumpkinhandgun_shoot1"]=0.75,
["handgun_sandgun_shoot1"]=0.75,
["handgun_shoot1"]=0.75,
["handgun_stealthhandgun_shoot1"]=0.75,
["katana_deflect_idle"]=0.5,
["katana_deflect_loop"]=0.5,
["katana_lightningbolt_deflect_idle"]=0.5,
["katana_linkedsword_deflect_idle"]=0.5,
["katana_pixelkatana_deflect_idle"]=0.5,
["katana_riptidekatana_attack2"]=1.25,
["katana_riptidekatana_attack3"]=1.5,
["katana_saber_deflect_idle"]=0.5,
["knife_armature001_sprint"]=0.75,
["knife_balisong_sprint"]=0.75,
["knife_keylisong_sprint"]=0.75,
["maul_attack1"]=1.5,
["maul_attack2"]=1.5,
["maul_banhammer_attack1"]=1.5,
["maul_banhammer_attack2"]=1.5,
["maul_slam_intro"]=2,
["maul_slam_loop"]=4,
["maul_sleighmaul_attack1"]=1.5,
["maul_sleighmaul_attack2"]=1.5,
["maul_starforgemaul_attack1"]=1.5,
["maul_starforgemaul_attack2"]=1.5,
["medkit_boxofchocolates_use"]=0.875,
["medkit_bucketofcandy_use"]=0.729,
["medkit_icecream_use"]=0.783,
["medkit_laptop_use"]=0.729,
["medkit_medkitty_use"]=0.583,
["medkit_milkcookies_use"]=0.729,
["medkit_sandwich_equip"]=0.623,
["medkit_sandwich_sprint"]=1.5,
["medkit_sandwich_use"]=0.583,
["medkit_use"]=0.583,
["minigun_charge_finish"]=0.75,
["minigun_charge_loop"]=0.75,
["minigun_fighterjet_charge_finish"]=0.75,
["minigun_fighterjet_charge_loop"]=0.75,
["minigun_fighterjet_sprint"]=2,
["minigun_pixelminigun_charge_finish"]=0.75,
["minigun_pixelminigun_charge_loop"]=0.75,
["minigun_pixelminigun_sprint"]=2,
["minigun_sharkminigun_charge_finish"]=0.75,
["minigun_sharkminigun_charge_loop"]=0.75,
["minigun_sharkminigun_sprint"]=2,
["minigun_sprint"]=2,
["molotov_hotcoals_lob_start"]=0.5,
["molotov_hotcoals_throw_start"]=0.5,
["molotov_shipinabottle_lob_finish"]=1.25,
["revolver_boneclawrevolver_shoot1"]=0.5,
["revolver_cruiserevolver_idle"]=0.5,
["revolver_cruiserevolver_idle_empty"]=0.5,
["revolver_deserteagle_quickshot"]=0.5,
["revolver_deserteagle_reload"]=0.603,
["revolver_deserteagle_reload_empty"]=0.71,
["revolver_deserteagle_shoot1"]=0.5,
["revolver_deserteagle_shoot_final"]=0.67,
["revolver_idle"]=0.75,
["revolver_keyvolver_idle"]=0.75,
["revolver_keyvolver_idle_empty"]=0.75,
["revolver_peppermintsheriff_idle"]=0.75,
["revolver_peppermintsheriff_reload"]=1.062,
["revolver_peppermintsheriff_reload_empty"]=1.272,
["revolver_reload_empty"]=1.25,
["revolver_sheriff_idle"]=0.75,
["revolver_sheriff_reload"]=1.062,
["revolver_sheriff_reload_empty"]=1.272,
["revolver_shoot1"]=0.5,
["rpg_reload"]=1.25,
["satchel_advancedsatchel_detonate"]=1.5,
["satchel_detonate"]=1.5,
["satchel_lifeguardsatchel_detonate"]=1.5,
["satchel_potionsatchel_detonate"]=1.5,
["scythe_bugnet_inspect"]=1.25,
["scythe_bugnet_sprint"]=1.5,
["scythe_inspect"]=1.25,
["scythe_sprint"]=1.5,
["shorty_equip"]=1.25,
["shorty_wrappedshorty_equip"]=1.25,
["shotgun_balloonshotgun_inspect"]=0.75,
["shotgun_balloonshotgun_reload_empty_finish2"]=1.25,
["shotgun_balloonshotgun_reload_segment"]=1.25,
["shotgun_inspect"]=0.75,
["shotgun_reload_empty_finish"]=1.25,
["shotgun_reload_empty_finish2"]=1.25,
["shotgun_reload_segment"]=1.25,
["sniper_campfiresniper_inspect"]=0.75,
["sniper_campfiresniper_reload"]=0.794,
["sniper_eventhorizon_idle"]=0.875,
["sniper_eventhorizon_reload"]=0.794,
["sniper_eyethingsniper_shoot1"]=0.875,
["sniper_gingerbreadsniper_shoot1"]=0.875,
["sniper_hypersniper_shoot1"]=0.875,
["sniper_idle"]=0.875,
["sniper_inspect"]=0.75,
["sniper_keyper_shoot1"]=0.875,
["sniper_pixelsniper_idle"]=0.875,
["sniper_pixelsniper_inspect"]=0.75,
["sniper_pixelsniper_reload"]=0.794,
["sniper_pixelsniper_shoot1"]=0.875,
["sniper_reload"]=0.794,
["sniper_shoot1"]=0.875,
["spray_boneclawspray_shoot1"]=0.75,
["spray_campfirespray_shoot1"]=0.75,
["spray_campfirespray_shoot_final"]=0.75,
["spray_nailgun_shoot1"]=0.75,
["spray_pinespray_shoot1"]=0.75,
["spray_shoot1"]=0.75,
["spray_spraybottle_shoot1"]=0.75,
["trowel_build"]=0.75,
["uzi_equip"]=1.5,
["uzi_moneygun_equip"]=1.5,
["warhorn_airhorn_use"]=0.5,
["warhorn_boneclawhorn_use"]=0.5,
["warhorn_mammothhorn_use"]=0.5,
["warhorn_megaphone_use"]=0.5,
["warhorn_trumpet_use"]=0.5,
["wildcat_state1_reload"]=1.25,
}

-- The game's ViewModelAnimator plays every track at AnimationLibrary.Info[name].Speed * multiplier,
-- where Speed is add_animation()'s 4th arg (baked per-animation, e.g. revolver_shoot1 = 0.5 slow-mo).
-- Our replacement layer copies the BASE track's current Speed (hr.Speed) which already includes the
-- base animation's baked speed. But the SKIN animation has its own baked speed; to be 1:1 with the game
-- we must retime by (skinSpeed / baseSpeed). SC_animSpeed lists every non-default baked speed; anything
-- absent is 1.0. Keys are AnimationLibrary short-names (base role name + skin variant names).
local function SC_bakedSpeed(name)
if not name then return 1 end
return SC_animSpeed[name] or 1
end
-- ------- 1:1 animation-driven sound sequences for skins whose own SoundCallback timeline differs from the
-- base role's (different event COUNT and/or spacing, which a per-id remap in `ag`/`ags` cannot reconcile).
-- The game fires the SoundCallback bound to the animation NAME it plays; because we apply these as skins of a
-- base viewmodel, the game plays the BASE name and runs the BASE callback on the BASE timeline. We mute the
-- base sound events for these roles (via `ags` -> "") and instead replay the skin's OWN captured callback here,
-- scheduled against the actual replacement track so it lines up exactly like the native item.
-- Each entry: skinAnimShortName = { {t=<cumulative seconds at speed 1>, id=, vol=, pitch=, pitchRand=} , ... }
-- pitch is the base pitch; pitchRand (optional) adds math.random()*pitchRand, matching the decompiled callback.
local SC_soundSeq = {
["assaultrifle_ak47_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.875,pitch=1,pitchRand=0.2}},
["assaultrifle_akey47_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5}},
["assaultrifle_akey47_inspect"]={{t=0,id="rbxassetid://96253147006478",vol=0.6,pitch=1},{t=0.7167,id="rbxassetid://13236549929",vol=1,pitch=0.875},{t=0.7167,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=2.8,id="rbxassetid://13236549962",vol=1,pitch=1},{t=2.8,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=3.45,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=3.45,id="rbxassetid://110122962237431",vol=1,pitch=0.75,pitchRand=0.05},{t=4.9,id="rbxassetid://13455395017",vol=1,pitch=1},{t=4.9,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1}},
["assaultrifle_akey47_reload"]={{t=0,id="rbxassetid://13158735106",vol=0.25,pitch=0.5},{t=0,id="rbxassetid://96253147006478",vol=0.6,pitch=1},{t=0.94,id="rbxassetid://13236549929",vol=1,pitch=0.875},{t=0.94,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=1.8,id="rbxassetid://13236549962",vol=1,pitch=1},{t=1.8,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=2.67,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=2.67,id="rbxassetid://110122962237431",vol=1,pitch=0.75,pitchRand=0.05},{t=2.97,id="rbxassetid://13455395017",vol=1,pitch=1},{t=2.97,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1}},
["assaultrifle_akey47_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://90757583550672",vol=0.4,pitch=2,pitchRand=0.2},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1}},
["assaultrifle_aug_inspect"]={{t=1.1,id="rbxassetid://13236549929",vol=1,pitch=0.875},{t=3.15,id="rbxassetid://13236549929",vol=1,pitch=1},{t=3.85,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=4.55,id="rbxassetid://13455395017",vol=1,pitch=1.1}},
["assaultrifle_aug_reload"]={{t=0.2,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=0.8,id="rbxassetid://13236549929",vol=1,pitch=0.875},{t=2.05,id="rbxassetid://13236549962",vol=1,pitch=1},{t=2.7,id="rbxassetid://13455395017",vol=1,pitch=1.1}},
["assaultrifle_aug_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://18764343961",vol=1.125,pitch=0.8,pitchRand=0.2}},
["assaultrifle_boneclawrifle_shoot1"]={{t=0,id="rbxassetid://111386960247596",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://104731232227748",vol=0.5,pitch=1.75,pitchRand=0.25}},
["assaultrifle_gingerbreadaug_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://18764343961",vol=1.125,pitch=0.8,pitchRand=0.2},{t=0,id="rbxassetid://103022841301405",vol=1,pitch=1,pitchRand=0.2}},
["assaultrifle_pearlrifle_shoot1"]={{t=0,id="rbxassetid://13087362838",vol=1,pitch=2.4,pitchRand=0.2},{t=0,id="rbxassetid://13087362838",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://126250530419268",vol=0.875,pitch=0.9,pitchRand=0.1}},
["assaultrifle_tommygun_inspect"]={{t=1.45,id="rbxassetid://13158735106",vol=0.375,pitch=1.5},{t=3.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.25}},
["assaultrifle_tommygun_reload"]={{t=0,id="rbxassetid://13158735106",vol=0.25,pitch=0.5},{t=0.4,id="rbxassetid://13236549929",vol=1,pitch=0.75},{t=1.2,id="rbxassetid://13236549962",vol=1,pitch=0.875}},
["assaultrifle_tommygun_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://76702341159323",vol=1,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://123959434665593",vol=1,pitch=1,pitchRand=0.2}},
["battleaxe_balloonaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.2}},
["battleaxe_balloonaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://17803360572",vol=1,pitch=1.1,pitchRand=0.2}},
["battleaxe_balloonaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.2,keep=true},{t=0.1,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3,keep=true},{t=0.2,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3,keep=true},{t=0.3,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3,keep=true},{t=0.4,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3,keep=true},{t=0.5,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3,keep=true}},
["battleaxe_banaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://21343225",vol=0.25,volRand=0.125,pitch=0.9,pitchRand=0.2}},
["battleaxe_banaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://21343225",vol=0.25,volRand=0.125,pitch=0.9,pitchRand=0.2}},
["battleaxe_banaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0.1,id="rbxassetid://10730819",vol=2,volRand=0.25,pitch=0.9,pitchRand=0.2,keep=true},{t=0.2,id="rbxassetid://10730819",vol=2,volRand=0.25,pitch=0.9,pitchRand=0.2,keep=true},{t=0.3,id="rbxassetid://10730819",vol=2,volRand=0.25,pitch=0.9,pitchRand=0.2,keep=true},{t=0.4,id="rbxassetid://10730819",vol=2,volRand=0.25,pitch=0.9,pitchRand=0.2,keep=true},{t=0.5,id="rbxassetid://10730819",vol=2,volRand=0.25,pitch=0.9,pitchRand=0.2,keep=true}},
["battleaxe_ceruleanaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://107162559513589",vol=0.375,pitch=0.5,pitchRand=0.125}},
["battleaxe_ceruleanaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://107162559513589",vol=0.375,pitch=0.5,pitchRand=0.125}},
["battleaxe_ceruleanaxe_equip"]={{t=0.55,id="rbxassetid://117746175185603",vol=0.5,pitch=0.5,pitchRand=0.125},{t=0.85,id="rbxassetid://75313977551180",vol=0.875,pitch=1,pitchRand=0.2},{t=0.85,id="rbxassetid://107162559513589",vol=0.875,pitch=1,pitchRand=0.2},{t=0.85,id="rbxassetid://115716079009988",vol=0.875,pitch=1,pitchRand=0.2}},
["battleaxe_ceruleanaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://107162559513589",vol=0.75,pitch=0.75,pitchRand=0.125,keep=true}},
["battleaxe_keyttleaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://135836738518083",vol=0.5,pitch=1.25},{t=0,id="rbxassetid://107111416940276",vol=0.75,pitch=1}},
["battleaxe_keyttleaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.75,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://135836738518083",vol=0.5,pitch=1.5},{t=0,id="rbxassetid://77437496658218",vol=0.75,pitch=1}},
["battleaxe_keyttleaxe_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.85,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=0.85,id="rbxassetid://71387264231358",vol=0.75,pitch=1},{t=1.55,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8},{t=2.05,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=2.05,id="rbxassetid://71387264231358",vol=0.75,pitch=1}},
["battleaxe_keyttleaxe_inspect"]={{t=1.45,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.1},{t=1.45,id="rbxassetid://71387264231358",vol=0.75,pitch=1},{t=1.85,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8},{t=2.55,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=2.55,id="rbxassetid://71387264231358",vol=0.75,pitch=1},{t=3.3,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.3,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8},{t=3.55,id="rbxassetid://96253147006478",vol=0.375,pitch=1}},
["battleaxe_keyttleaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1.25,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1.25,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1.25,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://135836738518083",vol=1,pitch=1.5,keep=true},{t=0,id="rbxassetid://77437496658218",vol=1,pitch=1,keep=true}},
["battleaxe_mimicaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://126378664369064",vol=0.5,pitch=0.7,pitchRand=0.05}},
["battleaxe_mimicaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://126378664369064",vol=0.5,pitch=0.8,pitchRand=0.05}},
["battleaxe_mimicaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://121713537402623",vol=1,pitch=1,pitchRand=0.1,keep=true}},
["battleaxe_nordicaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://127353554164693",vol=1,pitch=0.9,pitchRand=0.2}},
["battleaxe_nordicaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://127353554164693",vol=1,pitch=1,pitchRand=0.2}},
["battleaxe_nordicaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://113522767123200",vol=1.1,pitch=0.9,pitchRand=0.1,keep=true}},
["battleaxe_theshred_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=0.8,cam=0.4},{t=0,id="rbxassetid://132970131270232",vol=0.875,pitch=0.9,cam=0.2}},
["battleaxe_theshred_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=0.9,cam=0.4},{t=0,id="rbxassetid://132970131270232",vol=0.875,pitch=0.95,cam=0.2}},
["battleaxe_theshred_inspect"]={{t=0.75,id="rbxassetid://135262581066376",vol=1,pitch=1}},
["battleaxe_theshred_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://74009158593517",vol=2,pitch=1,pitchRand=0.1,keep=true}},
["battleaxe_tikiaxe_attack1"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://94530414488063",vol=0.875,pitch=1,pitchRand=0.2}},
["battleaxe_tikiaxe_attack2"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://88413616863270",vol=0.875,pitch=1.1,pitchRand=0.2}},
["battleaxe_tikiaxe_equip"]={{t=0,id="rbxassetid://89457128570259",vol=0.875,pitch=1,pitchRand=0.1}},
["battleaxe_tikiaxe_spinattack"]={{t=0,id="rbxassetid://124941279780653",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://125852790214228",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://124261472912756",vol=1,pitch=1,pitchRand=0.1,keep=true},{t=0,id="rbxassetid://128985000670838",vol=1,pitch=1,pitchRand=0.1,keep=true}},
["bow_balloonbow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://17803360572",vol=1,pitch=3,pitchRand=0.3},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0.5,id="rbxassetid://17803360572",vol=1,pitch=2,pitchRand=0.2}},
["bow_balloonbow_equip"]={{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0.15,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.1}},
["bow_balloonbow_reload"]={{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0.15,id="rbxassetid://17803360572",vol=1,pitch=2,pitchRand=0.2}},
["bow_balloonbow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://17803360572",vol=1,pitch=3,pitchRand=0.3}},
["bow_batbow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=2,pitchRand=0.5},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_batbow_equip"]={{t=0,id="rbxassetid://122106573913822",vol=1,pitch=1,pitchRand=0.25},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_batbow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=2,pitchRand=0.5}},
["bow_belovedbow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://98081733365737",vol=0.5,pitch=2,pitchRand=0.25},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_belovedbow_equip"]={{t=0,id="rbxassetid://98081733365737",vol=0.5,pitch=1.5,pitchRand=0.25},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_belovedbow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://98081733365737",vol=0.5,pitch=2,pitchRand=0.25}},
["bow_dreambow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://82249006680828",vol=0.375,pitch=0.95,pitchRand=0.25},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_dreambow_equip"]={{t=0,id="rbxassetid://84897543898396",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_dreambow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://82249006680828",vol=0.375,pitch=0.95,pitchRand=0.25}},
["bow_frostbitebow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://123635502936633",vol=1,pitch=1},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_frostbitebow_equip"]={{t=0,id="rbxassetid://18429138544",vol=0.5,pitch=1},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_frostbitebow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://123635502936633",vol=1,pitch=1}},
["bow_keybow_charge"]={{t=0.1,id="rbxassetid://96253147006478",vol=0.25,pitch=1},{t=1,id="rbxassetid://96253147006478",vol=0.25,pitch=1.25},{t=2,id="rbxassetid://96253147006478",vol=0.25,pitch=1.5}},
["bow_keybow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://110122962237431",vol=0.75,pitch=1.5,pitchRand=0.25},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=2,pitchRand=0.5},{t=0.5,id="rbxassetid://110122962237431",vol=0.5,pitch=1.5,pitchRand=0.25},{t=0.5,id="rbxassetid://71387264231358",vol=0.375,pitch=1}},
["bow_keybow_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.75,id="rbxassetid://71387264231358",vol=1.25,pitch=1.5},{t=0.75,id="rbxassetid://13483008798",vol=0.5,pitch=2.25},{t=1.25,id="rbxassetid://110122962237431",vol=0.75,pitch=1.5,pitchRand=0.25}},
["bow_keybow_inspect"]={{t=0.4,id="rbxassetid://110122962237431",vol=0.75,pitch=1.25,pitchRand=0.25},{t=1,id="rbxassetid://71387264231358",vol=1.25,pitch=1.5},{t=1,id="rbxassetid://13483008798",vol=0.5,pitch=2},{t=2.1,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=2.1,id="rbxassetid://13483008798",vol=0.5,pitch=1.75},{t=3.55,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.55,id="rbxassetid://71387264231358",vol=1,pitch=1},{t=5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=5,id="rbxassetid://71387264231358",vol=1,pitch=0.875},{t=5.3,id="rbxassetid://71387264231358",vol=0.75,pitch=1},{t=5.5,id="rbxassetid://71387264231358",vol=0.5,pitch=1.125},{t=5.9,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.25},{t=6.35,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=8.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=8.25,id="rbxassetid://71387264231358",vol=1,pitch=0.75},{t=8.6,id="rbxassetid://71387264231358",vol=0.75,pitch=0.875},{t=9.4,id="rbxassetid://110122962237431",vol=0.75,pitch=1,pitchRand=0.1}},
["bow_keybow_inspect_empty"]={{t=1.05,id="rbxassetid://71387264231358",vol=1.25,pitch=1.5},{t=1.05,id="rbxassetid://13483008798",vol=0.5,pitch=2},{t=2.05,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=2.05,id="rbxassetid://13483008798",vol=0.5,pitch=1.75}},
["bow_keybow_reload"]={{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=2,pitchRand=0.5},{t=0.15,id="rbxassetid://110122962237431",vol=0.5,pitch=1.5,pitchRand=0.25},{t=0.15,id="rbxassetid://71387264231358",vol=0.375,pitch=1}},
["bow_keybow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://110122962237431",vol=0.75,pitch=1.5,pitchRand=0.25}},
["bow_palmbow_charge_release"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://113094896439924",vol=1.5,pitch=1},{t=0.5,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_palmbow_equip"]={{t=0,id="rbxassetid://97240602665126",vol=1,pitch=0.95,pitchRand=0.1},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["bow_palmbow_shoot1"]={{t=0,ids={"rbxassetid://13677205703","rbxassetid://13677205578","rbxassetid://13677205647"},vol=3,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://113094896439924",vol=1.5,pitch=1}},
["bow_ravenbow_equip"]={{t=0,id="rbxassetid://78829772295705",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://87535639720972",vol=0.5,pitch=0.95,pitchRand=0.1},{t=0.15,id="rbxassetid://13682183816",vol=0.5,pitch=0.95,pitchRand=0.1}},
["burstrifle_aquaburst_shoot1"]={{t=0,id="rbxassetid://13087362838",vol=0.5,pitch=1.2,pitchRand=0.4},{t=0,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.25}},
["burstrifle_electrorifle_reload"]={{t=0.1,id="rbxassetid://17803231630",vol=1,pitch=1},{t=1.15,id="rbxassetid://17803231954",vol=1,pitch=1},{t=1.54,id="rbxassetid://13160326139",vol=0.75,pitch=1}},
["burstrifle_electrorifle_shoot1"]={{t=0,id="rbxassetid://17803231833",vol=0.875,pitch=1,pitchRand=0.4}},
["burstrifle_famas_inspect"]={{t=1.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.35,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=2.85,id="rbxassetid://13455395017",vol=1,pitch=1},{t=3.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.25}},
["burstrifle_famas_reload"]={{t=0.4,id="rbxassetid://13236549962",vol=1,pitch=1.25},{t=1.2,id="rbxassetid://13236549962",vol=1,pitch=1},{t=1.5,id="rbxassetid://13160326139",vol=0.125,pitch=1}},
["burstrifle_famas_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.75,pitch=1.2,pitchRand=0.4},{t=0,id="rbxassetid://18764343961",vol=1.125,pitch=1.4,pitchRand=0.4}},
["burstrifle_keystrifle_inspect"]={{t=2.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.85,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=2.85,id="rbxassetid://71387264231358",vol=0.75,pitch=1,pitchRand=0.1},{t=3.4,id="rbxassetid://71387264231358",vol=0.75,pitch=0.75},{t=5.2,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=5.2,id="rbxassetid://71387264231358",vol=0.75,pitch=1,pitchRand=0.1},{t=5.65,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["burstrifle_keystrifle_reload"]={{t=0.2,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=0.2,id="rbxassetid://71387264231358",vol=0.75,pitch=1,pitchRand=0.1},{t=0.6,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=0.6,id="rbxassetid://71387264231358",vol=1.25,pitch=0.5},{t=0.6,id="rbxassetid://71387264231358",vol=1,pitch=0.75},{t=1.25,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=1.25,id="rbxassetid://71387264231358",vol=0.75,pitch=1,pitchRand=0.1},{t=1.65,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["burstrifle_keystrifle_shoot1"]={{t=0,id="rbxassetid://13087362838",vol=0.875,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://90757583550672",vol=0.4,pitch=2,pitchRand=0.2},{t=0,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1}},
["burstrifle_pineburst_shoot1"]={{t=0,id="rbxassetid://13087362838",vol=0.75,pitch=1.2,pitchRand=0.4},{t=0,id="rbxassetid://127946504679537",vol=1.125,pitch=1,pitchRand=0.2}},
["burstrifle_pixelburst_reload"]={{t=0.1,id="rbxassetid://17650945056",vol=1.25,pitch=1.5},{t=0.1,id="rbxassetid://17650837503",vol=1.25,pitch=1},{t=1.05,id="rbxassetid://17650945056",vol=1,pitch=1},{t=1.05,id="rbxassetid://17650837718",vol=1,pitch=2},{t=1.44,id="rbxassetid://17650838003",vol=2,pitch=1.25}},
["burstrifle_pixelburst_shoot1"]={{t=0,id="rbxassetid://17650837718",vol=1,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://17650837861",vol=1,pitch=1.25,pitchRand=0.25}},
["burstrifle_sandfamas_inspect"]={{t=1.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.25,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=2.35,id="rbxassetid://13455395017",vol=1,pitch=0.75},{t=2.35,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=2.85,id="rbxassetid://13455395017",vol=1,pitch=1},{t=2.85,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=3.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.25},{t=3.25,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["burstrifle_sandfamas_reload"]={{t=0.4,id="rbxassetid://13236549962",vol=1,pitch=1.25},{t=0.4,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.2,id="rbxassetid://13236549962",vol=1,pitch=1},{t=1.2,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.5,id="rbxassetid://13160326139",vol=0.125,pitch=1},{t=1.5,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["burstrifle_sandfamas_shoot1"]={{t=0,id="rbxassetid://17662574783",vol=0.75,pitch=1.2,pitchRand=0.4},{t=0,id="rbxassetid://18764343961",vol=1.125,pitch=1.4,pitchRand=0.4},{t=0,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["burstrifle_spectralburst_shoot1"]={{t=0,id="rbxassetid://13087362838",vol=0.875,pitch=1.2,pitchRand=0.4},{t=0,id="rbxassetid://124080696816628",vol=0.375,pitch=3.25,pitchRand=0.5}},
["chainsaw_handsaws_attack1"]={{t=0,id="rbxassetid://13682898881",vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13682223944",vol=0.75,pitch=1,pitchRand=0.5},{t=0.25,id="rbxassetid://13682898881",vol=1,pitch=0.95,pitchRand=0.1},{t=0.25,id="rbxassetid://13682223944",vol=0.75,pitch=1,pitchRand=0.5}},
["chainsaw_handsaws_equip"]={{t=0,id="rbxassetid://13645858977",vol=1,pitch=1.25},{t=0.1,id="rbxassetid://13645858977",vol=1,pitch=1.375}},
["chainsaw_megadrill_attack1"]={{t=0,id="rbxassetid://13682898881",vol=1.25,pitch=0.6,pitchRand=0.1},{t=0,id="rbxassetid://13682898881",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13682223944",vol=0.75,pitch=1,pitchRand=0.5},{t=0,id="rbxassetid://18763594759",vol=0.5,pitch=1}},
["chainsaw_megadrill_equip"]={{t=0,id="rbxassetid://13645858587",vol=0.375,pitch=1,looped=true},{t=0,id="rbxassetid://13646484249",vol=0.375,pitch=1,looped=true},{t=0,id="rbxassetid://13646484113",vol=0.25,pitch=1,looped=true},{t=0.25,id="rbxassetid://17247639614",vol=0.75,pitch=1,pitchRand=0.1}},
["chainsaw_megadrill_inspect"]={{t=0.6,id="rbxassetid://17247639614",vol=0.875,pitch=1,pitchRand=0.1},{t=3.5,id="rbxassetid://17247639614",vol=0.75,pitch=0.8,pitchRand=0.1}},
["crossbow_archcrossbow_equip"]={{t=0.65,id="rbxassetid://118906938239363",vol=1,pitch=0.9,pitchRand=0.2}},
["crossbow_archcrossbow_inspect"]={{t=0,id="rbxassetid://130860307965581",vol=1,pitch=1,pitchRand=0.1},{t=7.15,id="rbxassetid://114610550422028",vol=1,pitch=1,pitchRand=0.25}},
["crossbow_archcrossbow_inspect_empty"]={{t=0,id="rbxassetid://130860307965581",vol=1,pitch=1,pitchRand=0.1}},
["crossbow_archcrossbow_reload"]={{t=1.15,id="rbxassetid://114610550422028",vol=1,pitch=1,pitchRand=0.25}},
["crossbow_archcrossbow_shoot1"]={{t=0,id="rbxassetid://81230732872783",vol=0.5,pitch=1.5,pitchRand=0.5}},
["crossbow_campfirecrossbow_equip"]={{t=0,id="rbxassetid://115710467318495",vol=1,pitch=1,pitchRand=0.1}},
["crossbow_frostbitecrossbow_equip"]={{t=0,id="rbxassetid://18429138544",vol=0.5,pitch=1}},
["crossbow_frostbitecrossbow_reload"]={{t=0.85,id="rbxassetid://13682532502",vol=0.25,pitch=1.5},{t=2.25,id="rbxassetid://127610347219152",vol=0.75,pitch=1.75}},
["crossbow_frostbitecrossbow_shoot1"]={{t=0,id="rbxassetid://101059713611983",vol=0.875,pitch=0.95,pitchRand=0.1}},
["crossbow_harpooncrossbow_reload"]={{t=0.78,id="rbxassetid://13456746131",vol=0.75,pitch=2},{t=1.03,id="rbxassetid://13456746075",vol=1,pitch=1.75}},
["crossbow_harpooncrossbow_shoot1"]={{t=0,id="rbxassetid://89290993529500",vol=1.25,pitch=1},{t=0,id="rbxassetid://115133005935773",vol=0.75,pitch=1.25}},
["crossbow_pixelcrossbow_reload"]={{t=0.85,id="rbxassetid://17650837861",vol=0.75,pitch=0.5},{t=2.25,id="rbxassetid://84676580117737",vol=0.5,pitch=0.625}},
["crossbow_pixelcrossbow_shoot1"]={{t=0,id="rbxassetid://84676580117737",vol=1.25,pitch=1}},
["crossbow_spidercrossbow_shoot1"]={{t=0,id="rbxassetid://82715240396507",vol=1.25,pitch=1},{t=0,id="rbxassetid://89290993529500",vol=1.25,pitch=1}},
["crossbow_violincrossbow_reload"]={{t=0.85,id="rbxassetid://13682532502",vol=0.25,pitch=1.5},{t=2.25,id="rbxassetid://77840212230515",vol=0.5,pitch=1.75}},
["crossbow_violincrossbow_shoot1"]={{t=0,id="rbxassetid://82715240396507",vol=1,pitch=1},{t=0,id="rbxassetid://100943371677728",vol=1,pitch=1,cam=0.5}},
["daggers_aces_reload"]={{t=0,id="rbxassetid://73179276891844",vol=1,pitch=1.75}},
["daggers_aces_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://114331009697074",vol=1,pitch=1}},
["daggers_aces_shoot2"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://127456921117902",vol=1,pitch=1}},
["daggers_batdaggers_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=3,pitchRand=0.5}},
["daggers_batdaggers_shoot2"]={{t=0,id="rbxassetid://76357741438822",vol=1,pitch=1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=3,pitchRand=0.5}},
["daggers_brokenhearts_equip"]={{t=0,id="rbxassetid://98081733365737",vol=0.5,pitch=1,pitchRand=0.25}},
["daggers_brokenhearts_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://130725438600072",vol=0.5,pitch=2.5}},
["daggers_brokenhearts_shoot2"]={{t=0,id="rbxassetid://76357741438822",vol=1,pitch=1},{t=0,id="rbxassetid://130725438600072",vol=0.5,pitch=3}},
["daggers_cookies_reload"]={{t=0.1,id="rbxassetid://105255527603121",vol=0.875,pitch=1.25},{t=0.2,id="rbxassetid://105255527603121",vol=0.875,pitch=1.25}},
["daggers_crystaldaggers_equip"]={{t=0,id="rbxassetid://72570123237418",vol=0.75,pitch=2}},
["daggers_crystaldaggers_inspect"]={{t=0,id="rbxassetid://137184707011611",vol=0.875,pitch=1}},
["daggers_crystaldaggers_reload"]={{t=0.1,id="rbxassetid://72570123237418",vol=0.875,pitch=4},{t=0.2,id="rbxassetid://72570123237418",vol=0.5,pitch=6}},
["daggers_crystaldaggers_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://80622617308150",vol=0.75,pitch=2.75}},
["daggers_crystaldaggers_shoot2"]={{t=0,id="rbxassetid://76357741438822",vol=1,pitch=1},{t=0,id="rbxassetid://80622617308150",vol=0.75,pitch=3}},
["daggers_curseddaggers_equip"]={{t=0,id="rbxassetid://116036720670471",vol=0.75,pitch=1.25,pitchRand=0.1}},
["daggers_curseddaggers_reload"]={{t=0,id="rbxassetid://83017428892049",vol=0.75,pitch=0.95,pitchRand=0.1},{t=0.1,id="rbxassetid://99837158417289",vol=0.875,pitch=1.25},{t=0.1,id="rbxassetid://83017428892049",vol=0.75,pitch=1.1,pitchRand=0.1},{t=0.2,id="rbxassetid://99837158417289",vol=0.5,pitch=1.5}},
["daggers_curseddaggers_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=1,pitch=1},{t=0,id="rbxassetid://121822438000546",vol=0.75,pitch=0.95,pitchRand=0.1}},
["daggers_curseddaggers_shoot2"]={{t=0,id="rbxassetid://76357741438822",vol=1,pitch=1},{t=0,id="rbxassetid://121822438000546",vol=0.75,pitch=1.1,pitchRand=0.1}},
["daggers_keynais_inspect"]={{t=0,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=0.6,id="rbxassetid://13160326139",vol=0.375,pitch=1.5},{t=0.95,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.15,id="rbxassetid://96253147006478",vol=0.6,pitch=1.25},{t=4.4,id="rbxassetid://96253147006478",vol=0.6,pitch=1.5},{t=4.9,id="rbxassetid://96253147006478",vol=0.6,pitch=1.25},{t=5.25,id="rbxassetid://96253147006478",vol=0.6,pitch=1},{t=5.7,id="rbxassetid://93178963908825",vol=1,pitch=1,pitchRand=0.25},{t=5.7,id="rbxassetid://96253147006478",vol=0.625,pitch=1.75,pitchRand=0.5},{t=7.6,id="rbxassetid://71387264231358",vol=1.25,pitch=1}},
["daggers_keynais_reload"]={{t=0,id="rbxassetid://96253147006478",vol=0.3,pitch=2.5,pitchRand=0.5},{t=0.1,id="rbxassetid://96253147006478",vol=0.3,pitch=2.5,pitchRand=0.5}},
["daggers_keynais_shoot1"]={{t=0,id="rbxassetid://93178963908825",vol=1,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://96253147006478",vol=0.625,pitch=1.75,pitchRand=0.5}},
["daggers_keynais_shoot2"]={{t=0,id="rbxassetid://93178963908825",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://96253147006478",vol=0.625,pitch=2,pitchRand=0.5}},
["daggers_paperplanes_reload"]={{t=0,id="rbxassetid://95109725539980",vol=1,pitch=1}},
["daggers_shurikens_shoot1"]={{t=0,id="rbxassetid://101759165907297",vol=0.5,pitch=1},{t=0,id="rbxassetid://92418233748009",vol=0.75,pitch=1}},
["daggers_shurikens_shoot2"]={{t=0,id="rbxassetid://76357741438822",vol=0.5,pitch=1},{t=0,id="rbxassetid://92418233748009",vol=0.6,pitch=1.25}},
["daggers_toaster_equip"]={{t=0.6,id="rbxassetid://122724754588572",vol=1.25,pitch=1,pitchRand=0.2}},
["daggers_toaster_inspect"]={{t=0.85,id="rbxassetid://88834968924220",vol=1,pitch=1,pitchRand=0.2},{t=1.2,id="rbxassetid://13160326139",vol=0.25,pitch=1},{t=2.2,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=3.25,id="rbxassetid://122724754588572",vol=1.25,pitch=1,pitchRand=0.2}},
["daggers_toaster_inspect_empty"]={{t=1.3,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["daggers_toaster_shoot1"]={{t=0,id="rbxassetid://88834968924220",vol=1,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://99788947795556",vol=1.25,pitch=1,pitchRand=0.1}},
["daggers_toaster_shoot2"]={{t=0,id="rbxassetid://88834968924220",vol=1,pitch=1,pitchRand=0.2}},
["distortion_bubbledistortion_shoot1"]={{t=0,id="rbxassetid://126144885809059",vol=0.875,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://138109667994070",vol=0.875,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://113753648748200",vol=1.125,pitch=1,pitchRand=0.1}},
["distortion_electropunkdistortion_shoot1"]={{t=0,id="rbxassetid://126144885809059",vol=0.5,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://138109667994070",vol=0.5,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://78079958008757",vol=1.25,pitch=1,pitchRand=0.25}},
["distortion_inspect2"]={{t=1.9,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.05,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["energypistols_enerkeypistols_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.85,id="rbxassetid://13483008798",vol=1,pitch=2},{t=0.85,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.25}},
["energypistols_enerkeypistols_inspect"]={{t=0,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.35,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=2.1,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.1,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.7,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=3,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=3,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.25},{t=3.6,id="rbxassetid://96253147006478",vol=1,pitch=1.25},{t=4.26,id="rbxassetid://13483008798",vol=1,pitch=2},{t=4.26,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.25}},
["energypistols_enerkeypistols_shoot1"]={{t=0,id="rbxassetid://120386834342865",vol=0.5,pitch=2,pitchRand=0.2},{t=0,id="rbxassetid://105707527740934",vol=0.625,pitch=1.2,pitchRand=0.2}},
["energypistols_hydropistols_shoot1"]={{t=0,id="rbxassetid://120386834342865",vol=0.625,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.25}},
["energypistols_hyperlaserguns_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=0,id="rbxassetid://130113370",vol=1,pitch=1},{t=0.5,id="rbxassetid://13483008798",vol=1,pitch=2}},
["energypistols_hyperlaserguns_shoot1"]={{t=0,id="rbxassetid://130113322",vol=0.625,pitch=1,pitchRand=0.2}},
["energypistols_solpistols_shoot1"]={{t=0,id="rbxassetid://120386834342865",vol=0.625,pitch=1.4,pitchRand=0.2},{t=0,id="rbxassetid://119904392413280",vol=1,pitch=3.5,pitchRand=0.25}},
["energypistols_soulpistols_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=0,id="rbxassetid://134917124344503",vol=0.5,pitch=1.25},{t=0.5,id="rbxassetid://13483008798",vol=1,pitch=2}},
["energypistols_soulpistols_shoot1"]={{t=0,id="rbxassetid://120386834342865",vol=0.625,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://132138482130551",vol=0.625,pitch=1,pitchRand=0.2}},
["energypistols_voidpistols_equip"]={{t=0,id="rbxassetid://112097244349559",vol=1,pitch=1}},
["energypistols_voidpistols_inspect"]={{t=0.15,id="rbxassetid://112097244349559",vol=1,pitch=1},{t=1.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.7,id="rbxassetid://13158735106",vol=0.2,pitch=1.375},{t=4,id="rbxassetid://13158735106",vol=0.15,pitch=1.25}},
["energypistols_voidpistols_shoot1"]={{t=0,id="rbxassetid://94684661380385",vol=0.625,pitch=1,pitchRand=0.2}},
["energyrifle_enerkeyrifle_inspect"]={{t=0,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.35,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1},{t=3.1,id="rbxassetid://96253147006478",vol=1,pitch=1.1},{t=3.4,id="rbxassetid://96253147006478",vol=0.7,pitch=0.9},{t=4.15,id="rbxassetid://13483008798",vol=1,pitch=2},{t=4.15,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.25}},
["energyrifle_enerkeyrifle_shoot1"]={{t=0,id="rbxassetid://73644074370077",vol=0.875,pitch=2,pitchRand=0.2},{t=0,id="rbxassetid://78127132024186",vol=1,pitch=1,pitchRand=0.2}},
["energyrifle_hydrorifle_shoot1"]={{t=0,id="rbxassetid://73644074370077",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://108166862465565",vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.25},{t=0.1,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.25},{t=0.2,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.25}},
["energyrifle_solrifle_shoot1"]={{t=0,id="rbxassetid://73644074370077",vol=0.5,pitch=1.2,pitchRand=0.2},{t=0,id="rbxassetid://119904392413280",vol=1.5,pitch=1,pitchRand=0.2}},
["energyrifle_soulrifle_equip"]={{t=0,id="rbxassetid://105876698718377",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://134917124344503",vol=0.5,pitch=1}},
["energyrifle_soulrifle_shoot1"]={{t=0,id="rbxassetid://73644074370077",vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://72989650712897",vol=1,pitch=1,pitchRand=0.2}},
["energyrifle_voidrifle_shoot1"]={{t=0,id="rbxassetid://138243794425918",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://135674776586849",vol=0.875,pitch=1,pitchRand=0.2}},
["exogun_pearlexogun_reload"]={{t=0.4,id="rbxassetid://17266070911",vol=0.75,pitch=1},{t=0.4,id="rbxassetid://121938614359106",vol=0.75,pitch=0.75}},
["exogun_pearlexogun_shoot1"]={{t=0,id="rbxassetid://17266070755",vol=0.875,pitch=0.5},{t=0,id="rbxassetid://126250530419268",vol=0.875,pitch=0.9,pitchRand=0.1}},
["exogun_repulsor_equip"]={{t=0,id="rbxassetid://77653562642556",vol=1,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://80245415527547",vol=0.5,pitch=1,pitchRand=0.1}},
["exogun_repulsor_inspect"]={{t=4.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=5.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.25}},
["exogun_repulsor_reload"]={{t=0,id="rbxassetid://80245415527547",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://94519339983000",vol=0.75,pitch=1,pitchRand=0.1},{t=0.4,id="rbxassetid://86450952337176",vol=0.75,pitch=1,pitchRand=0.1}},
["exogun_repulsor_shoot1"]={{t=0,id="rbxassetid://85840257279125",vol=1,pitch=0.9,pitchRand=0.35},{t=0,id="rbxassetid://93945588254405",vol=0.75,pitch=1,pitchRand=0.25}},
["exogun_singularity_equip"]={{t=0,id="rbxassetid://17672502716",vol=0.75,pitch=1,pitchRand=0.1}},
["exogun_singularity_reload"]={{t=0.4,id="rbxassetid://17672502879",vol=0.875,pitch=0.875}},
["exogun_singularity_shoot1"]={{t=0,id="rbxassetid://17672502566",vol=0.875,pitch=1,pitchRand=0.1}},
["fists_boxinggloves_inspect"]={{t=0.45,id="rbxassetid://73893914300609",vol=1,pitch=1},{t=0.75,id="rbxassetid://73893914300609",vol=0.9,pitch=1.1}},
["fists_crabclaws_attack1"]={{t=0,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25}},
["fists_crabclaws_equip"]={{t=0.55,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=0.58,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=0.7,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=0.783,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=0.883,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25}},
["fists_crabclaws_inspect"]={{t=0.55,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=0.75,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25},{t=1.6,id="rbxassetid://126069605787926",vol=1,pitch=1.25,pitchRand=0.25}},
["fists_fist_inspect"]={{t=1.2,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=1.45,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=1.7,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=1.95,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=2.2,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=2.7,id="rbxassetid://18128949754",vol=0.6,pitch=1,pitchRand=0.1}},
["fists_fistsofhurt_attack1"]={{t=0,id="rbxassetid://13160401062",vol=1,pitch=0.375,pitchRand=0.1},{t=0,id="rbxassetid://18763594759",vol=0.375,pitch=1.25}},
["fists_fistsofhurt_inspect"]={{t=0.45,id="rbxassetid://88497957004619",vol=1,pitch=1},{t=0.75,id="rbxassetid://88497957004619",vol=0.9,pitch=1.1}},
["fists_piratehook_attack1"]={{t=0,id="rbxassetid://13160401062",vol=0.75,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://92294990091839",vol=1,pitch=1}},
["fists_piratehook_attack2"]={{t=0,id="rbxassetid://13160401062",vol=0.75,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://85995388343905",vol=1,pitch=1}},
["fists_piratehook_inspect"]={{t=1.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.7,id="rbxassetid://13158735106",vol=0.15,pitch=1.25}},
["flamethrower_extinguisher_inspect"]={{t=1.7,id="rbxassetid://137260230649042",vol=0.75,pitch=1},{t=2,id="rbxassetid://137260230649042",vol=0.875,pitch=1.25}},
["flamethrower_keythrower_inspect"]={{t=1.15,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8},{t=1.35,id="rbxassetid://96253147006478",vol=0.375,pitch=0.8},{t=2.9,id="rbxassetid://17209245734",vol=1,pitch=1,dur=0.65},{t=2.9,id="rbxassetid://129124742663895",vol=2.25,pitch=2,dur=0.65},{t=4.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["flamethrower_snowblower_inspect"]={{t=1.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.2,id="rbxassetid://13158735106",vol=0.2,pitch=1.25}},
["flaregun_bananaflare_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=0.4,id="rbxassetid://13456860578",vol=0.75,pitch=1.5},{t=0.8,id="rbxassetid://13160326139",vol=0.5,pitch=1.5}},
["flaregun_bananaflare_inspect"]={{t=2.4,id="rbxassetid://13456860578",vol=1,pitch=1.5},{t=2.9,id="rbxassetid://13160326139",vol=0.5,pitch=1.5}},
["flaregun_bananaflare_reload"]="mute",
["flaregun_bananaflare_shoot1"]={{t=0,id="rbxassetid://13169270306",vol=0.3,pitch=1},{t=0,id="rbxassetid://13245117413",vol=1,pitch=1},{t=0,id="rbxassetid://73229971227760",vol=1,pitch=1.25}},
["flaregun_dynamitegun_shoot1"]={{t=0,id="rbxassetid://18763764974",vol=1.5,pitch=1}},
["flaregun_pocketvolcano_equip"]="mute",
["flaregun_pocketvolcano_idle"]={{t=0,id="rbxassetid://91973216667023",vol=0.375,pitch=1,looped=true}},
["flaregun_pocketvolcano_inspect"]={{t=2.2,id="rbxassetid://111475442610934",vol=4,pitch=1},{t=2.48,id="rbxassetid://106855758356398",vol=0.25,pitch=1.5}},
["flaregun_pocketvolcano_reload"]="mute",
["flaregun_pocketvolcano_shoot1"]={{t=0,id="rbxassetid://106855758356398",vol=1,pitch=1}},
["flaregun_wrappedflaregun_equip"]={{t=0,id="rbxassetid://123443443495942",vol=0.5,pitch=1.25},{t=0,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=0.4,id="rbxassetid://13456860578",vol=0.75,pitch=1.5},{t=0.8,id="rbxassetid://13483008798",vol=1,pitch=2},{t=1.5,id="rbxassetid://13158330383",vol=1,pitch=1}},
["flashbang_camera_throw_start"]={{t=0,id="rbxassetid://71345681954674",vol=1.25,pitch=1}},
["flashbang_discoball_throw_start"]={{t=0,id="rbxassetid://105347278918241",vol=1,pitch=1}},
["flashbang_shiningstar_throw_start"]={{t=0,id="rbxassetid://137093951631680",vol=1.5,pitch=1}},
["flashbang_skullbang_throw_start"]={{t=0,id="rbxassetid://134829986351868",vol=1.25,pitch=1}},
["flashbang_sol_throw_start"]={{t=0,id="rbxassetid://136097723077303",vol=1.25,pitch=1,pitchRand=0.1}},
["freezeray_bubbleray_equip"]="mute",
["freezeray_cooler_equip"]={{t=0.45,id="rbxassetid://130350823905316",vol=0.875,pitch=1,pitchRand=0.2},{t=0.7,id="rbxassetid://91186416702443",vol=0.25,pitch=0.9,pitchRand=0.1},{t=0.8,id="rbxassetid://91186416702443",vol=0.2,pitch=0.9,pitchRand=0.1},{t=0.9,id="rbxassetid://91186416702443",vol=0.75,pitch=1.25,pitchRand=0.1},{t=1.15,id="rbxassetid://91186416702443",vol=0.75,pitch=1.25,pitchRand=0.1},{t=1.75,id="rbxassetid://130350823905316",vol=0.875,pitch=1,pitchRand=0.2}},
["freezeray_cooler_inspect"]={{t=0.5,id="rbxassetid://130350823905316",vol=0.875,pitch=1,pitchRand=0.2},{t=1.2,id="rbxassetid://91186416702443",vol=0.25,pitch=1,pitchRand=0.1},{t=3.15,id="rbxassetid://91186416702443",vol=0.5,pitch=0.9,pitchRand=0.1},{t=3.65,id="rbxassetid://130350823905316",vol=0.875,pitch=1,pitchRand=0.2}},
["freezeray_cooler_shoot1"]={{t=0,id="rbxassetid://18431054958",vol=0.5,pitch=1},{t=0,id="rbxassetid://130350823905316",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://115102837847414",vol=1,pitch=1,pitchRand=0.2}},
["freezeray_spiderray_equip"]={{t=0,id="rbxassetid://119827986766384",vol=0.75,pitch=1}},
["freezeray_spiderray_inspect"]={{t=0,id="rbxassetid://119827986766384",vol=0.75,pitch=1},{t=1,id="rbxassetid://119827986766384",vol=0.5,pitch=0.75},{t=2,id="rbxassetid://119827986766384",vol=0.375,pitch=0.5}},
["freezeray_spiderray_shoot1"]={{t=0,id="rbxassetid://117394649224413",vol=1,pitch=1}},
["freezeray_temporalray_shoot1"]={{t=0,id="rbxassetid://18431054535",vol=0.875,pitch=1}},
["freezeray_wrappedfreezeray_equip"]={{t=0,id="rbxassetid://123443443495942",vol=0.5,pitch=1.25}},
["grappler_arcadeclaw_equip"]={{t=0,id="rbxassetid://92185957223153",vol=0.875,pitch=1,pitchRand=0.2}},
["grappler_arcadeclaw_inspect"]={{t=2.6,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.7,id="rbxassetid://75469098017470",vol=1,pitch=1},{t=4.05,id="rbxassetid://75469098017470",vol=1,pitch=1.1},{t=4.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=5.7,id="rbxassetid://13158735106",vol=0.2,pitch=1.75},{t=6.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["grappler_fishingrod_equip"]={{t=0,id="rbxassetid://112149130345548",vol=1,pitch=1,pitchRand=0.2}},
["grappler_fishingrod_inspect"]={{t=1.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.55,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["grappler_genielamp_equip"]={{t=0,id="rbxassetid://128735130219172",vol=0.5,pitch=1,pitchRand=0.2},{t=0.75,id="rbxassetid://114830743588818",vol=0.5,pitch=1,pitchRand=0.1},{t=1,id="rbxassetid://114830743588818",vol=0.5,pitch=1.1,pitchRand=0.1}},
["grappler_genielamp_inspect"]={{t=1.2,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.1,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.45,id="rbxassetid://114830743588818",vol=0.5,pitch=1,pitchRand=0.1},{t=2.75,id="rbxassetid://114830743588818",vol=0.5,pitch=1.1,pitchRand=0.1},{t=3,id="rbxassetid://114830743588818",vol=0.5,pitch=1.2,pitchRand=0.1},{t=3.05,id="rbxassetid://135828654526098",vol=1,pitch=1},{t=6.15,id="rbxassetid://78252768764835",vol=1,pitch=1},{t=6.15,id="rbxassetid://92760487729234",vol=1,pitch=1.5}},
["grappler_webshooters_inspect"]={{t=2.11,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=2.25,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=2.41,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=2.85,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=3.09,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=3.14,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6},{t=3.44,id="rbxassetid://100300369951636",vol=0.75,volRand=0.75,pitch=0.9,pitchRand=0.6}},
["grenade_cuddlebomb_equip"]={{t=0.8,id="rbxassetid://89929936303974",vol=0.875,pitch=1,pitchRand=0.2}},
["grenade_cuddlebomb_inspect"]={{t=2,id="rbxassetid://102298651472826",vol=0.875,pitch=1,pitchRand=0.2}},
["grenade_cuddlebomb_lob_finish"]={{t=0.175,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25}},
["grenade_cuddlebomb_throw_start"]={{t=0,id="rbxassetid://93962161973678",vol=0.875,pitch=1,pitchRand=0.2}},
["grenade_dynamite_throw_start"]={{t=0,id="rbxassetid://102922954546365",vol=1.5,pitch=1}},
["grenade_fizzbomb_equip"]={{t=0.2,id="rbxassetid://14427935597",vol=0.75,pitch=1.125},{t=0.4,id="rbxassetid://130511754869111",vol=1.5,pitch=1,pitchRand=0.1},{t=0.4,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1},{t=0.7,id="rbxassetid://13160326139",vol=1,pitch=1.25}},
["grenade_fizzbomb_inspect"]={{t=1.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.55,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["grenade_fizzbomb_throw_idle"]={{t=0.1,id="rbxassetid://130511754869111",vol=1,pitch=1,pitchRand=0.1},{t=0.1,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1},{t=0.25,id="rbxassetid://130511754869111",vol=1,pitch=1,pitchRand=0.1},{t=0.25,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1},{t=0.45,id="rbxassetid://130511754869111",vol=1,pitch=1,pitchRand=0.1},{t=0.45,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1},{t=0.65,id="rbxassetid://130511754869111",vol=1,pitch=1,pitchRand=0.1},{t=0.65,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1},{t=0.8,id="rbxassetid://130511754869111",vol=1,pitch=1,pitchRand=0.1},{t=0.8,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1}},
["grenade_fizzbomb_throw_start"]={{t=0,id="rbxassetid://130511754869111",vol=1.5,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://119684878895970",vol=1,pitch=1,pitchRand=0.1}},
["grenade_idle"]="mute",
["grenade_jinglegrenade_equip"]={{t=0,id="rbxassetid://137900058595276",vol=0.75,pitch=1.25}},
["grenade_jinglegrenade_inspect"]={{t=2.75,id="rbxassetid://13158735106",vol=0.2,pitch=1},{t=2.75,id="rbxassetid://137900058595276",vol=0.75,pitch=1.25},{t=3.65,id="rbxassetid://13160326139",vol=0.2,pitch=1.25}},
["grenade_jinglegrenade_lob_finish"]={{t=0.125,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25},{t=0.125,id="rbxassetid://137900058595276",vol=1,pitch=1.25}},
["grenade_jinglegrenade_throw_finish"]={{t=0.175,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25},{t=0.175,id="rbxassetid://137900058595276",vol=1,pitch=1.25}},
["grenade_jinglegrenade_throw_start"]={{t=0,id="rbxassetid://121357741790029",vol=1.25,pitch=1.25}},
["grenade_keynade_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.125,pitch=1.5},{t=0,id="rbxassetid://135752369608304",vol=0.125,pitch=1.5}},
["grenade_keynade_idle"]={{t=0,id="rbxassetid://122734338191015",vol=0.1,pitch=1,looped=true}},
["grenade_keynade_inspect"]={{t=0,id="rbxassetid://96253147006478",vol=0.6,pitch=1.5},{t=0.15,id="rbxassetid://110122962237431",vol=0.75,pitch=0.5,pitchRand=0.1},{t=1,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=2,id="rbxassetid://13160326139",vol=0.375,pitch=1.5},{t=2.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["grenade_keynade_throw_finish"]={{t=0.175,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25},{t=0.175,id="rbxassetid://96253147006478",vol=0.6,pitch=1.75}},
["grenade_keynade_throw_start_pinpull"]={{t=0,id="rbxassetid://73396885066556",vol=0.75,pitch=2.5}},
["grenade_lob_start"]="mute",
["grenade_pixelgrenade_throw_start_pinpull"]={{t=0.4,id="rbxassetid://17650838003",vol=2,pitch=1.5}},
["grenade_throw_start"]="mute",
["grenade_waterballoon_throw_start"]={{t=0,id="rbxassetid://83611875921439",vol=1.25,pitch=1}},
["grenadelauncher_balloonlauncher_equip"]={{t=0.3,id="rbxassetid://17274369044",vol=0.375,pitch=1},{t=0.3,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.2}},
["grenadelauncher_balloonlauncher_inspect"]={{t=2.2,id="rbxassetid://17274387490",vol=0.375,pitch=1},{t=2.2,id="rbxassetid://17803360572",vol=1,pitch=2.5,pitchRand=0.25},{t=2.9,id="rbxassetid://17274387490",vol=0.25,pitch=0.9},{t=2.9,id="rbxassetid://17803360572",vol=1,pitch=2,pitchRand=0.2},{t=3.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.75,id="rbxassetid://13158735106",vol=0.2,pitch=1.25}},
["grenadelauncher_balloonlauncher_reload"]={{t=0.45,id="rbxassetid://17274798693",vol=0.75,pitch=1},{t=0.45,id="rbxassetid://17803360572",vol=1,pitch=2,pitchRand=0.2},{t=1.75,id="rbxassetid://17274798406",vol=0.75,pitch=1},{t=1.75,id="rbxassetid://17274798198",vol=0.75,pitch=1},{t=1.75,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.1},{t=2.35,id="rbxassetid://17274798538",vol=0.75,pitch=1},{t=2.35,id="rbxassetid://17803360572",vol=1,pitch=3,pitchRand=0.3}},
["grenadelauncher_balloonlauncher_shoot1"]={{t=0,id="rbxassetid://17274369233",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://17274368912",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.2}},
["grenadelauncher_gearnadelauncher_equip"]={{t=0.15,id="rbxassetid://117326796133738",vol=0.5,pitch=1}},
["grenadelauncher_gearnadelauncher_inspect"]={{t=2.2,id="rbxassetid://117326796133738",vol=0.375,pitch=1},{t=2.9,id="rbxassetid://117326796133738",vol=0.25,pitch=0.9},{t=3.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.75,id="rbxassetid://13158735106",vol=0.2,pitch=1.25}},
["grenadelauncher_gearnadelauncher_reload"]={{t=0.45,id="rbxassetid://132649078390815",vol=0.75,pitch=1},{t=1.75,id="rbxassetid://17274798406",vol=0.75,pitch=1},{t=1.75,id="rbxassetid://78941078184430",vol=0.75,pitch=1},{t=2.35,id="rbxassetid://130327989934666",vol=1.25,pitch=1}},
["grenadelauncher_gearnadelauncher_shoot1"]={{t=0,id="rbxassetid://17274369233",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://17274368912",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://117326796133738",vol=0.375,pitch=1}},
["grenadelauncher_skulllauncher_shoot1"]={{t=0,id="rbxassetid://17274369233",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://17274368912",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://138011737399738",vol=0.75,pitch=1,pitchRand=0.1}},
["grenadelauncher_snowballlauncher_equip"]={{t=0,id="rbxassetid://18429138544",vol=0.5,pitch=1},{t=0.3,id="rbxassetid://17274369044",vol=0.375,pitch=1}},
["gunblade_batblade_attack1_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.15,pitchRand=0.1},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.75,pitchRand=0.125}},
["gunblade_batblade_attack2_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.25,pitchRand=0.1},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.75,pitchRand=0.125}},
["gunblade_batblade_attack_blade_onhit"]={{t=0.38,id="rbxassetid://96886470957330",vol=0.875,pitch=1.25,pitchRand=0.125},{t=0.38,id="rbxassetid://122106573913822",vol=2,pitch=1.25,pitchRand=0.125}},
["gunblade_batblade_shoot1"]={{t=0,id="rbxassetid://96886470957330",vol=0.875,pitch=1.25,pitchRand=0.125},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.25,pitchRand=0.125}},
["gunblade_crudegunblade_attack1_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=0.9,pitchRand=0.1}},
["gunblade_crudegunblade_attack2_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1,pitchRand=0.1}},
["gunblade_crudegunblade_attack_blade_onhit"]={{t=0.38,id="rbxassetid://96886470957330",vol=0.875,pitch=1,pitchRand=0.125}},
["gunblade_crudegunblade_shoot1"]={{t=0,id="rbxassetid://96886470957330",vol=0.875,pitch=1,pitchRand=0.125}},
["gunblade_gunsaw_attack1_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.15,pitchRand=0.1},{t=0,id="rbxassetid://13682898881",vol=1,pitch=0.7,pitchRand=0.1}},
["gunblade_gunsaw_attack2_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.25,pitchRand=0.1},{t=0,id="rbxassetid://13682898881",vol=1,pitch=0.7,pitchRand=0.1}},
["gunblade_hypergunblade_attack1_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.15,pitchRand=0.1},{t=0,id="rbxassetid://81817529955162",vol=1,pitch=1,pitchRand=0.1}},
["gunblade_hypergunblade_attack2_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.25,pitchRand=0.1},{t=0,id="rbxassetid://82009091681573",vol=1,pitch=1,pitchRand=0.1}},
["gunblade_hypergunblade_attack_blade_onhit"]={{t=0.38,id="rbxassetid://82156077357708",vol=0.875,pitch=1,pitchRand=0.2},{t=0.38,id="rbxassetid://121373202237894",vol=0.875,pitch=1,pitchRand=0.2}},
["gunblade_hypergunblade_shoot1"]={{t=0,id="rbxassetid://82156077357708",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://121373202237894",vol=0.875,pitch=1,pitchRand=0.2}},
["gunblade_keyblade_attack1_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.15,pitchRand=0.1},{t=0,id="rbxassetid://135836738518083",vol=0.75,pitch=1.25}},
["gunblade_keyblade_attack2_blade"]={{t=0,id="rbxassetid://77594993345414",vol=0.875,pitch=1.25,pitchRand=0.1},{t=0,id="rbxassetid://135836738518083",vol=0.75,pitch=1.35}},
["gunblade_keyblade_attack_blade_onhit"]={{t=0.2,id="rbxassetid://96886470957330",vol=0.875,pitch=1.25,pitchRand=0.125},{t=0.2,id="rbxassetid://135836738518083",vol=0.5,pitch=1.25},{t=0.2,id="rbxassetid://115657023572170",vol=0.875,pitch=0.95,pitchRand=0.1}},
["gunblade_keyblade_inspect"]={{t=1.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.25,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=2.9,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.9,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=3.2,id="rbxassetid://13456860578",vol=1.25,pitch=1.25},{t=3.2,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=3.75,id="rbxassetid://13456860578",vol=1.125,pitch=1},{t=3.75,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=3.95,id="rbxassetid://13456860578",vol=1,pitch=1.5},{t=3.95,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=4.7,id="rbxassetid://13456860578",vol=0.875,pitch=1},{t=4.7,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=5,id="rbxassetid://13456860578",vol=1.25,pitch=2},{t=5,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=5.4,id="rbxassetid://13160326139",vol=1,pitch=1},{t=5.4,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25}},
["gunblade_keyblade_inspect_blade"]={{t=2,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=5,id="rbxassetid://13456860578",vol=1.25,pitch=1.25},{t=5,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=5.45,id="rbxassetid://13456860578",vol=1,pitch=1.5},{t=5.45,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=5.85,id="rbxassetid://13456860578",vol=0.75,pitch=1.75},{t=5.85,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=6.25,id="rbxassetid://13456860578",vol=0.25,pitch=1},{t=6.25,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=7.75,id="rbxassetid://96253147006478",vol=0.625,pitch=0.9},{t=8.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["gunblade_keyblade_shoot1"]={{t=0,id="rbxassetid://96886470957330",vol=0.875,pitch=1.25,pitchRand=0.125},{t=0,id="rbxassetid://135836738518083",vol=0.5,pitch=1.25},{t=0,id="rbxassetid://115657023572170",vol=0.875,pitch=0.95,pitchRand=0.1}},
["gunblade_keyblade_to_blade"]={{t=0,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8}},
["handgun_blaster_shoot1"]={{t=0,id="rbxassetid://17803104424",vol=0.75,pitch=1,pitchRand=0.2}},
["handgun_blaster_shoot_final"]={{t=0,id="rbxassetid://17803104424",vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1}},
["handgun_gingerbreadhandgun_shoot1"]={{t=0,ids={"rbxassetid://13110197302","rbxassetid://13110197220"},vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://103022841301405",vol=1,pitch=1,pitchRand=0.2}},
["handgun_gingerbreadhandgun_shoot_final"]={{t=0,id="rbxassetid://13110197302",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1},{t=0,id="rbxassetid://103022841301405",vol=1,pitch=1,pitchRand=0.2}},
["handgun_gumballhandgun_shoot1"]={{t=0,ids={"rbxassetid://13110197302","rbxassetid://13110197220"},vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://76996559479025",vol=1,pitch=1}},
["handgun_gumballhandgun_shoot_final"]={{t=0,id="rbxassetid://13110197302",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1},{t=0,id="rbxassetid://76996559479025",vol=1,pitch=1}},
["handgun_handgun_equip"]="mute",
["handgun_handgun_inspect"]="mute",
["handgun_handgun_reload"]={{t=0.35,id="rbxassetid://127707586685295",vol=1,pitch=1,pitchRand=0.2}},
["handgun_handgun_shoot1"]={{t=0,id="rbxassetid://123968428540207",vol=1.2,pitch=0.95,pitchRand=0.1}},
["handgun_inspect"]={{t=0.8,id="rbxassetid://13158330666",vol=1,pitch=1.4},{t=2.43,id="rbxassetid://13158330666",vol=1,pitch=1},{t=3.46,id="rbxassetid://13907558696",vol=1,pitch=1},{t=4.12,id="rbxassetid://13907558634",vol=1,pitch=1}},
["handgun_pixelhandgun_equip"]={{t=0.15,id="rbxassetid://17650837861",vol=1,pitch=2},{t=0.25,id="rbxassetid://17650837861",vol=1,pitch=1}},
["handgun_pixelhandgun_inspect"]={{t=0.8,id="rbxassetid://17650945056",vol=1.25,pitch=1.5},{t=0.8,id="rbxassetid://17650837503",vol=1.25,pitch=1},{t=2.43,id="rbxassetid://17650945056",vol=1,pitch=1},{t=2.43,id="rbxassetid://17650837718",vol=1,pitch=2},{t=3.46,id="rbxassetid://17650837861",vol=1,pitch=2},{t=4.12,id="rbxassetid://17650837861",vol=1,pitch=1}},
["handgun_pixelhandgun_reload"]={{t=0.1333,id="rbxassetid://17650945056",vol=1.25,pitch=1.5},{t=0.1333,id="rbxassetid://17650837503",vol=1.25,pitch=1},{t=1.05,id="rbxassetid://17650945056",vol=1,pitch=1},{t=1.05,id="rbxassetid://17650837718",vol=1,pitch=2},{t=1.5667,id="rbxassetid://17650838003",vol=2,pitch=1.25}},
["handgun_pixelhandgun_reload_empty"]={{t=0.1333,id="rbxassetid://17650945056",vol=1.25,pitch=1.5},{t=0.1333,id="rbxassetid://17650837503",vol=1.25,pitch=1},{t=1.05,id="rbxassetid://17650945056",vol=1,pitch=1},{t=1.05,id="rbxassetid://17650837718",vol=1,pitch=2},{t=1.55,id="rbxassetid://17650837861",vol=1,pitch=2},{t=1.65,id="rbxassetid://17650837861",vol=1,pitch=1}},
["handgun_pixelhandgun_shoot1"]={{t=0,id="rbxassetid://17650837718",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://17650837861",vol=1,pitch=1.5,pitchRand=0.25}},
["handgun_pixelhandgun_shoot_final"]={{t=0,id="rbxassetid://17650837718",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://17650837861",vol=1,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://17650837861",vol=1.5,pitch=3,pitchRand=0.5}},
["handgun_pumpkinhandgun_shoot1"]={{t=0,ids={"rbxassetid://13110197302","rbxassetid://13110197220"},vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://72347347286562",vol=1,pitch=1,pitchRand=0.2}},
["handgun_pumpkinhandgun_shoot_final"]={{t=0,id="rbxassetid://13110197302",vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1},{t=0,id="rbxassetid://72347347286562",vol=1,pitch=1,pitchRand=0.2}},
["handgun_sandgun_equip"]={{t=0.15,id="rbxassetid://13158610792",vol=1,pitch=1},{t=0.15,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_sandgun_inspect"]={{t=0.8,id="rbxassetid://13158330666",vol=1,pitch=1.4},{t=0.8,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=2.43,id="rbxassetid://13158330666",vol=1,pitch=1},{t=2.43,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=3.46,id="rbxassetid://13907558696",vol=1,pitch=1},{t=3.46,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=4.12,id="rbxassetid://13907558634",vol=1,pitch=1},{t=4.12,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_sandgun_reload"]={{t=0.1333,id="rbxassetid://13158330555",vol=1,pitch=1},{t=0.1333,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.05,id="rbxassetid://13158330666",vol=1,pitch=1},{t=1.05,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.5667,id="rbxassetid://13158330383",vol=1,pitch=1},{t=1.5667,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_sandgun_reload_empty"]={{t=0.1333,id="rbxassetid://13158330555",vol=1,pitch=1},{t=0.1333,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.05,id="rbxassetid://13158330666",vol=1,pitch=1},{t=1.05,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.55,id="rbxassetid://17247776127",vol=1,pitch=1},{t=1.55,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_sandgun_shoot1"]={{t=0,ids={"rbxassetid://13110197302","rbxassetid://13110197220"},vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_sandgun_shoot_final"]={{t=0,id="rbxassetid://13110197302",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1},{t=0,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["handgun_stealthhandgun_shoot1"]={{t=0,id="rbxassetid://108185335541864",vol=0.875,pitch=1,pitchRand=0.2}},
["handgun_stealthhandgun_shoot_final"]={{t=0,id="rbxassetid://108185335541864",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1}},
["katana_archkatana_attack1"]={{t=0,id="rbxassetid://14000023581",vol=1,pitch=0.75},{t=0,id="rbxassetid://86510987016114",vol=0.75,pitch=1.25}},
["katana_archkatana_attack2"]={{t=0,id="rbxassetid://14000023392",vol=1,pitch=0.75},{t=0,id="rbxassetid://86510987016114",vol=0.75,pitch=1}},
["katana_archkatana_deflect_idle"]={{t=0,id="rbxassetid://116868301514983",vol=1,pitch=1,pitchRand=0.1}},
["katana_archkatana_equip"]={{t=0.5,id="rbxassetid://118906938239363",vol=1,pitch=0.9,pitchRand=0.2}},
["katana_archkatana_inspect"]={{t=0,id="rbxassetid://137232955524669",vol=1,pitch=1,pitchRand=0.1},{t=4.55,id="rbxassetid://13158735106",vol=0.75,pitch=1.75},{t=5.95,id="rbxassetid://13158735106",vol=0.75,pitch=1.25}},
["katana_archkatana_inspect_rare"]={{t=0.95,id="rbxassetid://108879620126710",vol=1.25,pitch=1},{t=3,id="rbxassetid://14000023581",vol=1,pitch=0.75},{t=3,id="rbxassetid://86510987016114",vol=0.75,pitch=1.25},{t=3.82,id="rbxassetid://90310901394527",vol=1.25,pitch=1},{t=4.15,id="rbxassetid://14427782350",vol=1,pitch=0.875},{t=5.4,id="rbxassetid://118906938239363",vol=1,pitch=0.9,pitchRand=0.2}},
["katana_crystalkatana_attack1"]={{t=0,id="rbxassetid://14000023581",vol=1,pitch=1},{t=0,id="rbxassetid://118748685078128",vol=1,pitch=1}},
["katana_crystalkatana_attack2"]={{t=0,id="rbxassetid://14000023392",vol=1,pitch=1},{t=0,id="rbxassetid://118748685078128",vol=1,pitch=1.25}},
["katana_crystalkatana_deflect_idle"]={{t=0,id="rbxassetid://14798337918",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://118748685078128",vol=1,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://125777995479531",vol=1.25,pitch=1,pitchRand=0.25}},
["katana_crystalkatana_equip"]={{t=0.7,id="rbxassetid://134472359434980",vol=0.5,pitch=1}},
["katana_crystalkatana_inspect"]={{t=2.2,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.85,id="rbxassetid://134472359434980",vol=0.5,pitch=1},{t=5.5,id="rbxassetid://108380234827963",vol=0.5,pitch=1.75,pitchRand=0.25}},
["katana_crystalkatana_inspect_rare"]={{t=1,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.2,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.2,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.3,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.3,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.4,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.4,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.5,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.5,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.6,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.6,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.7,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.7,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.81,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.81,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.92,id="rbxassetid://14000023581",vol=1,pitch=1.125,pitchRand=0.25},{t=1.92,id="rbxassetid://118748685078128",vol=1,pitch=1.125,pitchRand=0.25},{t=1.995,id="rbxassetid://14427782350",vol=1,pitch=0.875},{t=2.545,id="rbxassetid://118748685078128",vol=1,pitch=1.5,pitchRand=0.25},{t=4.895,id="rbxassetid://14000023581",vol=1,pitch=2,pitchRand=0.25},{t=4.895,id="rbxassetid://118748685078128",vol=1,pitch=2,pitchRand=0.25},{t=5.495,id="rbxassetid://134472359434980",vol=0.5,pitch=1}},
["katana_cutlass_attack1"]={{t=0,id="rbxassetid://95394392315850",vol=1,pitch=1},{t=0,id="rbxassetid://14000023581",vol=0.25,pitch=1}},
["katana_cutlass_attack2"]={{t=0,id="rbxassetid://88960734678343",vol=1,pitch=1},{t=0,id="rbxassetid://14000023392",vol=0.25,pitch=1}},
["katana_cutlass_deflect_idle"]={{t=0,id="rbxassetid://14798337918",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://127529424452704",vol=0.875,pitch=1.25,pitchRand=0.25}},
["katana_cutlass_equip"]={{t=0,id="rbxassetid://127529424452704",vol=0.875,pitch=1,pitchRand=0.2}},
["katana_cutlass_inspect"]={{t=3.05,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.75},{t=3.4,id="rbxassetid://95394392315850",vol=0.25,pitch=1},{t=3.65,id="rbxassetid://13158735106",vol=0.25,pitch=2},{t=3.65,id="rbxassetid://88960734678343",vol=0.25,pitch=1.25}},
["katana_cutlass_inspect_rare"]={{t=0.9,id="rbxassetid://13160326139",vol=0.5,pitch=1},{t=1.95,id="rbxassetid://95394392315850",vol=0.5,pitch=1},{t=1.95,id="rbxassetid://14000023581",vol=0.125,pitch=1},{t=2.85,id="rbxassetid://113130804676761",vol=0.5,pitch=1},{t=3.21,id="rbxassetid://113130804676761",vol=0.4,pitch=1.25},{t=6.61,id="rbxassetid://92660146054151",vol=0.5,pitch=1}},
["katana_eviltrident_attack1"]={{t=0,id="rbxassetid://134511176124672",vol=1,pitch=1,pitchRand=0.125}},
["katana_eviltrident_attack2"]={{t=0,id="rbxassetid://134511176124672",vol=1,pitch=0.875,pitchRand=0.125}},
["katana_keytana_attack1"]={{t=0,id="rbxassetid://14000023581",vol=1,pitch=1},{t=0,id="rbxassetid://96253147006478",vol=1,pitch=1.25}},
["katana_keytana_attack2"]={{t=0,id="rbxassetid://14000023392",vol=1,pitch=1},{t=0,id="rbxassetid://96253147006478",vol=1,pitch=1}},
["katana_keytana_deflect_idle"]={{t=0,id="rbxassetid://14798337918",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://90757583550672",vol=0.75,pitch=1,pitchRand=0.125}},
["katana_keytana_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=1.2,id="rbxassetid://71387264231358",vol=1.5,pitch=0.875},{t=1.75,id="rbxassetid://96253147006478",vol=0.75,pitch=1.25},{t=2,id="rbxassetid://96253147006478",vol=0.25,pitch=1.5}},
["katana_keytana_inspect"]={{t=2.05,id="rbxassetid://96253147006478",vol=0.5,pitch=0.8},{t=3.1,id="rbxassetid://96253147006478",vol=0.625,pitch=0.9},{t=4.3,id="rbxassetid://96253147006478",vol=0.75,pitch=1.25},{t=4.55,id="rbxassetid://96253147006478",vol=0.5,pitch=1.375},{t=4.8,id="rbxassetid://96253147006478",vol=0.25,pitch=1.5}},
["katana_keytana_inspect_rare"]={{t=2,id="rbxassetid://14427935597",vol=0.5,pitch=1.125},{t=2,id="rbxassetid://96253147006478",vol=0.75,pitch=1.25},{t=2.25,id="rbxassetid://96253147006478",vol=0.5,pitch=1.375},{t=2.5,id="rbxassetid://96253147006478",vol=0.25,pitch=1.5},{t=2.875,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=2.875,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=2.9333,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=2.9333,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=2.9917,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=2.9917,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.05,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.05,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.1083,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.1083,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.1667,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.1667,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.225,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.225,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.2833,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.2833,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.3417,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.3417,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.4,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.4,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.4583,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.4583,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.5167,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.5167,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.575,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.575,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.6333,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.6333,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.6917,ids={"rbxassetid://14000023581","rbxassetid://14000023392"},vol=1,pitch=1,pitchRand=0.25},{t=3.6917,id="rbxassetid://96253147006478",vol=0.375,pitch=1,pitchRand=0.5},{t=3.9,id="rbxassetid://96253147006478",vol=0.2,pitch=1.25},{t=4.15,id="rbxassetid://96253147006478",vol=0.1,pitch=1.5},{t=4.15,id="rbxassetid://89056031983351",vol=0.75,pitch=1.117},{t=5.083,id="rbxassetid://133090858473825",vol=0.75,pitch=1},{t=5.583,id="rbxassetid://90757583550672",vol=0.75,pitch=1,pitchRand=0.125},{t=5.583,id="rbxassetid://14427782350",vol=1,pitch=1},{t=5.633,id="rbxassetid://14427782350",vol=1,pitch=1.25},{t=5.683,id="rbxassetid://14427782350",vol=1,pitch=1.5},{t=6.233,id="rbxassetid://71387264231358",vol=1,pitch=0.875},{t=7,id="rbxassetid://82637145735352",vol=0.5,pitch=1,pitchRand=0.1,dur=2.5},{t=8.45,id="rbxassetid://13160326139",vol=0.75,pitch=1,pitchRand=0.25},{t=8.65,id="rbxassetid://13160326139",vol=0.75,pitch=1,pitchRand=0.25},{t=8.85,id="rbxassetid://13160326139",vol=0.75,pitch=1,pitchRand=0.25},{t=9.05,id="rbxassetid://13160326139",vol=0.75,pitch=1,pitchRand=0.25},{t=9.25,id="rbxassetid://13160326139",vol=0.75,pitch=1,pitchRand=0.25}},
["katana_lightningbolt_attack1"]={{t=0,id="rbxassetid://130523978733899",vol=0.875,pitch=1.25}},
["katana_lightningbolt_attack2"]={{t=0,id="rbxassetid://130523978733899",vol=0.875,pitch=1.5}},
["katana_lightningbolt_deflect_idle"]={{t=0,id="rbxassetid://101419032712753",vol=1.75,pitch=1.25},{t=0,id="rbxassetid://130523978733899",vol=1,pitch=1}},
["katana_lightningbolt_equip"]={{t=0,id="rbxassetid://84837088413827",vol=1,pitch=1}},
["katana_lightningbolt_inspect_rare"]={{t=1.6,id="rbxassetid://14427935597",vol=0.5,pitch=1},{t=1.88,id="rbxassetid://14427935597",vol=0.5,pitch=1.125},{t=2.3,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=2.7,id="rbxassetid://130523978733899",vol=0.875,pitch=1.25},{t=2.7,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.05,id="rbxassetid://130523978733899",vol=0.875,pitch=1.5},{t=3.05,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.63,id="rbxassetid://130523978733899",vol=0.875,pitch=1.25},{t=3.63,id="rbxassetid://14427782350",vol=1,pitch=1}},
["katana_linkedsword_attack1"]={{t=0,id="rbxassetid://114436319908436",vol=1,pitch=1}},
["katana_linkedsword_attack2"]={{t=0,id="rbxassetid://114436319908436",vol=1,pitch=1.25}},
["katana_linkedsword_deflect_idle"]={{t=0,id="rbxassetid://14798337918",vol=0.75,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://12222208",vol=1,pitch=0.9,pitchRand=0.2}},
["katana_linkedsword_equip"]={{t=0,id="rbxassetid://12222225",vol=1,pitch=1}},
["katana_linkedsword_inspect"]={{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.95,id="rbxassetid://13158735106",vol=0.125,pitch=1.25},{t=3.95,id="rbxassetid://114436319908436",vol=0.75,pitch=1.4},{t=4.35,id="rbxassetid://114436319908436",vol=0.625,pitch=1.5},{t=4.7,id="rbxassetid://114436319908436",vol=0.5,pitch=1.6},{t=5.15,id="rbxassetid://114436319908436",vol=1,pitch=1}},
["katana_linkedsword_inspect_rare"]={{t=1.6,id="rbxassetid://14427935597",vol=0.5,pitch=1},{t=1.88,id="rbxassetid://14427935597",vol=0.5,pitch=1.125},{t=2.3,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=2.7,id="rbxassetid://12222208",vol=0.5,pitch=1},{t=2.7,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.05,id="rbxassetid://12222208",vol=0.5,pitch=1},{t=3.05,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.63,id="rbxassetid://12222208",vol=0.5,pitch=1},{t=3.63,id="rbxassetid://14427782350",vol=1,pitch=1}},
["katana_pixelkatana_attack1"]={{t=0,id="rbxassetid://106994976644858",vol=1,pitch=0.875}},
["katana_pixelkatana_attack2"]={{t=0,id="rbxassetid://106994976644858",vol=1,pitch=1.25}},
["katana_pixelkatana_deflect_idle"]={{t=0,id="rbxassetid://114054077914317",vol=1,pitch=0.9,pitchRand=0.2}},
["katana_pixelkatana_inspect"]={{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.95,id="rbxassetid://13158735106",vol=0.125,pitch=1.25},{t=3.95,id="rbxassetid://106994976644858",vol=0.75,pitch=2},{t=4.35,id="rbxassetid://106994976644858",vol=0.625,pitch=2.25},{t=4.7,id="rbxassetid://106994976644858",vol=0.5,pitch=2.5},{t=5.15,id="rbxassetid://106994976644858",vol=0.75,pitch=1.5}},
["katana_pixelkatana_inspect_rare"]={{t=1.6,id="rbxassetid://17650945056",vol=0.5,pitch=1.75},{t=1.88,id="rbxassetid://17650945056",vol=0.5,pitch=2},{t=2.3,id="rbxassetid://17650945056",vol=0.5,pitch=2},{t=2.7,id="rbxassetid://106994976644858",vol=1,pitch=1.25},{t=3.05,id="rbxassetid://106994976644858",vol=1,pitch=0.875},{t=3.63,id="rbxassetid://106994976644858",vol=1,pitch=1.25}},
["katana_riptidekatana_attack1"]={{t=0,id="rbxassetid://14000023581",vol=0.5,pitch=0.75},{t=0,id="rbxassetid://118319832364364",vol=0.875,pitch=1,pitchRand=0.125}},
["katana_riptidekatana_attack2"]={{t=0,id="rbxassetid://14000023581",vol=0.5,pitch=1},{t=0,id="rbxassetid://118319832364364",vol=0.875,pitch=1.125,pitchRand=0.125}},
["katana_riptidekatana_deflect_idle"]={{t=0,id="rbxassetid://14798337918",vol=0.75,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://119694489557952",vol=1.25,pitch=1.3,pitchRand=0.1}},
["katana_riptidekatana_equip"]={{t=0,id="rbxassetid://70883497288606",vol=0.875,pitch=1,pitchRand=0.1}},
["katana_riptidekatana_inspect"]={{t=1.05,id="rbxassetid://13160326139",vol=0.25,pitch=1.25},{t=1.65,id="rbxassetid://70883497288606",vol=0.75,pitch=1,pitchRand=0.1},{t=2.05,id="rbxassetid://70883497288606",vol=0.6,pitch=0.875,pitchRand=0.075},{t=2.35,id="rbxassetid://70883497288606",vol=0.45,pitch=0.75,pitchRand=0.05},{t=4.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["katana_riptidekatana_inspect_rare"]={{t=1.7,id="rbxassetid://14427935597",vol=0.5,pitch=1},{t=2.15,id="rbxassetid://14427935597",vol=0.5,pitch=1.125},{t=2.55,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=3.1,id="rbxassetid://14000023581",vol=0.5,pitch=1},{t=3.1,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.1,id="rbxassetid://118319832364364",vol=0.875,pitch=1,pitchRand=0.125},{t=3.25,id="rbxassetid://14000023581",vol=0.5,pitch=1},{t=3.25,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.25,id="rbxassetid://118319832364364",vol=0.875,pitch=1.125,pitchRand=0.125},{t=3.8,id="rbxassetid://14000023581",vol=0.5,pitch=1},{t=3.8,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.8,id="rbxassetid://118319832364364",vol=0.875,pitch=1.25,pitchRand=0.125},{t=5.35,id="rbxassetid://70883497288606",vol=0.625,pitch=1.25,pitchRand=0.1}},
["katana_saber_attack1"]={{t=0,id="rbxassetid://17640978498",vol=1,pitch=1}},
["katana_saber_attack2"]={{t=0,id="rbxassetid://17640978271",vol=1,pitch=1}},
["katana_saber_deflect_idle"]={{t=0,id="rbxassetid://17640978498",vol=0.6,pitch=1},{t=0,id="rbxassetid://17641044986",vol=2.5,pitch=0.95}},
["katana_saber_equip"]={{t=0.4,id="rbxassetid://17641562119",vol=1.5,pitch=1}},
["katana_saber_inspect"]={{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.95,id="rbxassetid://13158735106",vol=0.125,pitch=1.25},{t=3.95,id="rbxassetid://17640978498",vol=0.75,pitch=1.3},{t=4.35,id="rbxassetid://17640978498",vol=0.625,pitch=1.35},{t=4.7,id="rbxassetid://17640978498",vol=0.4,pitch=1.4},{t=5.15,id="rbxassetid://17640978498",vol=1,pitch=1}},
["katana_saber_inspect_rare"]={{t=1.6,id="rbxassetid://14427935597",vol=0.5,pitch=1},{t=1.88,id="rbxassetid://14427935597",vol=0.5,pitch=1.125},{t=2.3,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=2.7,id="rbxassetid://17640978498",vol=0.5,pitch=1},{t=2.7,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.05,id="rbxassetid://17640978271",vol=0.5,pitch=1},{t=3.05,id="rbxassetid://14427782350",vol=1,pitch=1},{t=3.63,id="rbxassetid://17640978498",vol=0.5,pitch=1},{t=3.63,id="rbxassetid://14427782350",vol=1,pitch=1}},
["knife_balisong_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=1.75,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1}},
["knife_balisong_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=0.95,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.95,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=1.6,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=1.6,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25},{t=1.6,id="rbxassetid://76064160033456",vol=1,pitch=1.25,pitchRand=0.25},{t=2.25,id="rbxassetid://13160326139",vol=1,pitch=1.25},{t=2.25,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25}},
["knife_balisong_equip"]={{t=0,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=0.7,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.9,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2}},
["knife_balisong_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://113941779770778",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=1.9,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=2.05,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2}},
["knife_balisong_inspect"]={{t=0.25,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.25,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=0.85,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25},{t=0.85,id="rbxassetid://76064160033456",vol=1,pitch=1.25,pitchRand=0.25},{t=1.65,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.8,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2},{t=3.6,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=3.6,id="rbxassetid://115912967875581",vol=1.25,pitch=1,pitchRand=0.1},{t=4,id="rbxassetid://108891371725091",vol=0.5,pitch=1.5,pitchRand=0.2},{t=4,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=4.35,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=6.15,id="rbxassetid://113941779770778",vol=1,pitch=1,pitchRand=0.1},{t=6.55,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=6.55,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=7.3,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1}},
["knife_balisong_inspect_rare"]="mute",
["knife_birthdaycandle_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://96691716528954",vol=0.75,pitch=1,pitchRand=0.1}},
["knife_birthdaycandle_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://96691716528954",vol=0.75,pitch=1,pitchRand=0.1}},
["knife_birthdaycandle_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://96691716528954",vol=0.75,pitch=1.25,pitchRand=0.1}},
["knife_birthdaycandle_idle"]={{t=0,id="rbxassetid://14812965418",vol=0.375,pitch=1,looped=true}},
["knife_caladbolg_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.75,pitchRand=0.5},{t=0,id="rbxassetid://136174258344321",vol=1,pitch=2,pitchRand=0.25}},
["knife_caladbolg_attack2"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.875,pitchRand=0.5},{t=0,id="rbxassetid://136174258344321",vol=1,pitch=2.125,pitchRand=0.25}},
["knife_caladbolg_equip"]={{t=0.55,id="rbxassetid://101161696630107",vol=1.5,pitch=1},{t=0.55,id="rbxassetid://136174258344321",vol=0.5,pitch=2,pitchRand=0.25},{t=1.45,id="rbxassetid://14427935597",vol=0.75,pitch=1.125},{t=2.05,id="rbxassetid://13160326139",vol=1,pitch=1.25}},
["knife_caladbolg_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://136174258344321",vol=1,pitch=2.25,pitchRand=0.25}},
["knife_caladbolg_inspect"]={{t=1.25,id="rbxassetid://101161696630107",vol=1.5,pitch=0.5},{t=1.25,id="rbxassetid://136174258344321",vol=0.375,pitch=1.5,pitchRand=0.25},{t=2.8,id="rbxassetid://13158735106",vol=0.125,pitch=1.5},{t=4.55,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["knife_karambat_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.25,pitchRand=0.125}},
["knife_karambat_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.25,pitchRand=0.125}},
["knife_karambat_equip"]={{t=0,id="rbxassetid://122106573913822",vol=1,pitch=1,pitchRand=0.25}},
["knife_karambat_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=1.75,pitchRand=0.125}},
["knife_karambit_equip"]="mute",
["knife_karambit_inspect"]="mute",
["knife_karambit_inspect_rare"]="mute",
["knife_keylisong_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://96253147006478",vol=0.75,pitch=1.75,pitchRand=0.5},{t=0,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.05,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.75,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.75,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5}},
["knife_keylisong_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://96253147006478",vol=0.75,pitch=1.75,pitchRand=0.5},{t=0,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=0.95,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.95,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=0.95,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.6,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=1.6,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25},{t=1.6,id="rbxassetid://76064160033456",vol=1,pitch=1.25,pitchRand=0.25},{t=1.6,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=2.25,id="rbxassetid://13160326139",vol=1,pitch=1.25},{t=2.25,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25},{t=2.25,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5}},
["knife_keylisong_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=0.7,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.7,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=0.9,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2},{t=0.9,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5}},
["knife_keylisong_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://101733853413710",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://96253147006478",vol=0.75,pitch=1.75,pitchRand=0.5},{t=0,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.05,id="rbxassetid://113941779770778",vol=1,pitch=1,pitchRand=0.1},{t=1.05,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.35,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=1.35,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.9,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.9,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=2.05,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2},{t=2.05,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5}},
["knife_keylisong_inspect"]={{t=0.25,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=0.25,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=0.25,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=0.85,id="rbxassetid://108891371725091",vol=1,pitch=1.25,pitchRand=0.25},{t=0.85,id="rbxassetid://76064160033456",vol=1,pitch=1.25,pitchRand=0.25},{t=0.85,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.65,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=1.65,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=1.8,id="rbxassetid://106430462780583",vol=1,pitch=1.5,pitchRand=0.2},{t=1.8,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=3.6,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=3.6,id="rbxassetid://115912967875581",vol=1.25,pitch=1,pitchRand=0.1},{t=3.6,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=4,id="rbxassetid://108891371725091",vol=0.5,pitch=1.5,pitchRand=0.2},{t=4,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=4,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=4.35,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=4.35,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=6.15,id="rbxassetid://113941779770778",vol=1,pitch=1,pitchRand=0.1},{t=6.15,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=6.55,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=6.55,id="rbxassetid://76064160033456",vol=1,pitch=1,pitchRand=0.1},{t=6.55,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5},{t=7.3,id="rbxassetid://108891371725091",vol=1,pitch=1,pitchRand=0.1},{t=7.3,id="rbxassetid://110122962237431",vol=0.5,pitch=1,pitchRand=0.5}},
["knife_keyrambit_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://96253147006478",vol=0.75,pitch=1.75,pitchRand=0.5}},
["knife_keyrambit_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://96253147006478",vol=0.75,pitch=1.75,pitchRand=0.5}},
["knife_keyrambit_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=0.9,pitchRand=0.2},{t=0,id="rbxassetid://96253147006478",vol=1,pitch=1.75,pitchRand=0.5}},
["knife_machete_equip"]="mute",
["knife_machete_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=0.5,pitch=0.9,pitchRand=0.2}},
["knife_machete_inspect"]={{t=3.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.35,id="rbxassetid://80771716293563",vol=0.75,pitch=1,pitchRand=0.1}},
["knife_pencil_attack1"]={{t=0,id="rbxassetid://13455968853",vol=1,pitch=2,pitchRand=0.5}},
["knife_pencil_attack2"]={{t=0,id="rbxassetid://13455968789",vol=1,pitch=2,pitchRand=0.5}},
["knife_pencil_equip"]="mute",
["knife_pencil_heavyattack1"]={{t=0,id="rbxassetid://13160400909",vol=1,pitch=1.4,pitchRand=0.2}},
["knife_pencil_inspect"]={{t=0.75,id="rbxassetid://13158735106",vol=0.125,pitch=1.75},{t=1.6,id="rbxassetid://13158735106",vol=0.125,pitch=1.75},{t=2.95,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.3,id="rbxassetid://13158735106",vol=0.125,pitch=1.75},{t=4.6,id="rbxassetid://13158735106",vol=0.1,pitch=1.25}},
["maul_banhammer_attack1"]={{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.625},{t=0.5,id="rbxassetid://21343225",vol=0.25,volRand=0.125,pitch=0.9,pitchRand=0.2}},
["maul_banhammer_attack2"]={{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.75},{t=0.5,id="rbxassetid://21343225",vol=0.25,volRand=0.125,pitch=0.9,pitchRand=0.2}},
["maul_sleighmaul_attack1"]={{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.625},{t=0.5,id="rbxassetid://111488886881644",vol=1,pitch=0.875}},
["maul_sleighmaul_attack2"]={{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.75},{t=0.5,id="rbxassetid://111488886881644",vol=1,pitch=1}},
["maul_starforgemaul_attack1"]={{t=0,id="rbxassetid://85453370165436",vol=1,pitch=1},{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.625}},
["maul_starforgemaul_attack2"]={{t=0,id="rbxassetid://85453370165436",vol=1,pitch=1.1},{t=0.5,id="rbxassetid://136633555539199",vol=1,pitch=0.75}},
["medkit_boxofchocolates_inspect"]={{t=1.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.95,id="rbxassetid://13158735106",vol=0.125,pitch=1},{t=3.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["medkit_boxofchocolates_use"]={{t=0.5,id="rbxassetid://75064925834262",vol=0.875,pitch=1,pitchRand=0.2},{t=2.55,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=2.55,id="rbxassetid://18128896325",vol=0.75,pitch=1,pitchRand=0.25},{t=3.65,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=3.65,id="rbxassetid://18128896325",vol=0.75,pitch=1,pitchRand=0.25},{t=4.5,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=4.6,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=4.67,id="rbxassetid://128380920423591",vol=0.75,pitch=0.9,pitchRand=0.2},{t=4.71,id="rbxassetid://128380920423591",vol=0.625,pitch=1,pitchRand=0.2},{t=4.74,id="rbxassetid://18128896325",vol=0.75,pitch=1,pitchRand=0.25}},
["medkit_boxofchocolates_use_quick"]={{t=0,id="rbxassetid://75064925834262",vol=0.875,pitch=1,pitchRand=0.2},{t=0.3,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=0.4,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=0.5,id="rbxassetid://128380920423591",vol=0.875,pitch=0.8,pitchRand=0.2},{t=0.6,id="rbxassetid://18128896325",vol=0.75,pitch=1,pitchRand=0.25}},
["medkit_bucketofcandy_equip"]={{t=0,id="rbxassetid://125248293081026",vol=1,pitch=1}},
["medkit_bucketofcandy_inspect"]="mute",
["medkit_bucketofcandy_use"]={{t=0.35,id="rbxassetid://125248293081026",vol=1,pitch=1},{t=1.65,id="rbxassetid://110013540349061",vol=1,pitch=1},{t=2.35,id="rbxassetid://125248293081026",vol=1,pitch=1},{t=3.1,id="rbxassetid://96411310492226",vol=1,pitch=1},{t=4.1,id="rbxassetid://92333760834779",vol=0.5,pitch=1},{t=4.35,id="rbxassetid://127123065378139",vol=1,pitch=1}},
["medkit_bucketofcandy_use_quick"]={{t=0.25,id="rbxassetid://92333760834779",vol=1,pitch=1}},
["medkit_icecream_inspect"]={{t=2.85,id="rbxassetid://122265646069920",vol=0.875,pitch=1,pitchRand=0.2}},
["medkit_icecream_use"]={{t=1.5,id="rbxassetid://115253895253213",vol=0.875,pitch=1,pitchRand=0.2},{t=1.9,id="rbxassetid://115253895253213",vol=0.875,pitch=1,pitchRand=0.2},{t=2.65,id="rbxassetid://137209644295911",vol=0.875,pitch=1,pitchRand=0.2},{t=3.6,id="rbxassetid://137209644295911",vol=0.875,pitch=1,pitchRand=0.2},{t=4.7,id="rbxassetid://137209644295911",vol=0.875,pitch=1,pitchRand=0.2},{t=4.7,id="rbxassetid://135586619814232",vol=0.875,pitch=1,pitchRand=0.2},{t=4.7,id="rbxassetid://92587536325720",vol=0.875,pitch=1,pitchRand=0.2}},
["medkit_icecream_use_quick"]={{t=0.5,id="rbxassetid://137209644295911",vol=0.875,pitch=1,pitchRand=0.2},{t=0.5,id="rbxassetid://135586619814232",vol=0.875,pitch=1,pitchRand=0.2}},
["medkit_laptop_inspect"]="mute",
["medkit_laptop_use"]={{t=0.5,id="rbxassetid://107901458751913",vol=1.5,pitch=2},{t=2,id="rbxassetid://92573395473684",vol=1.25,pitchSpd=0.96022}},
["medkit_laptop_use_quick"]={{t=0,id="rbxassetid://107901458751913",vol=1.5,pitch=2},{t=0.4,id="rbxassetid://134279576638277",vol=1.25,pitch=2}},
["medkit_medkitty_equip"]={{t=0.375,id="rbxassetid://134160823775126",vol=0.5,pitch=1},{t=1.125,id="rbxassetid://128990235337969",vol=0.75,pitch=0.75}},
["medkit_medkitty_inspect"]={{t=0.65,id="rbxassetid://92941076104902",vol=1,pitch=0.75},{t=1.75,id="rbxassetid://128990235337969",vol=1.5,pitch=1}},
["medkit_medkitty_use"]={{t=0,id="rbxassetid://128632959026124",vol=1.5,pitch=1},{t=0.7,id="rbxassetid://106320000244648",vol=1.5,pitch=1},{t=1.5,id="rbxassetid://103145233607638",vol=1.5,pitch=0.875},{t=2.5,id="rbxassetid://103145233607638",vol=1.35,pitch=0.9},{t=3.25,id="rbxassetid://103145233607638",vol=1.2,pitch=0.925},{t=4.25,id="rbxassetid://103145233607638",vol=1,pitch=0.95},{t=4.5,id="rbxassetid://81623846775515",vol=0.75,pitch=2.25},{t=4.875,id="rbxassetid://128990235337969",vol=1.5,pitch=1}},
["medkit_medkitty_use_quick"]={{t=0.2,id="rbxassetid://134160823775126",vol=1.25,pitch=1.5},{t=0.4,id="rbxassetid://85750875050391",vol=1.25,pitch=1}},
["medkit_milkcookies_inspect"]={{t=1.85,id="rbxassetid://13456860578",vol=0.5,pitch=1.25},{t=1.85,id="rbxassetid://13160326139",vol=0.5,pitch=1}},
["medkit_milkcookies_use"]={{t=1.4,id="rbxassetid://92914419322840",vol=1,pitch=1,pitchRand=0.1},{t=1.7,id="rbxassetid://92914419322840",vol=0.875,pitch=1,pitchRand=0.1},{t=2.8,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=3.2,id="rbxassetid://78700624599503",vol=1.25,pitch=1,pitchRand=0.1},{t=4.2,id="rbxassetid://18128896325",vol=0.85,pitch=1.1},{t=4.3,id="rbxassetid://18128896325",vol=0.7,pitch=1.2},{t=4.4,id="rbxassetid://18128896325",vol=0.55,pitch=1.3},{t=4.5,id="rbxassetid://18128896325",vol=0.4,pitch=1.4},{t=4.6,id="rbxassetid://18128896325",vol=0.25,pitch=1.5}},
["medkit_milkcookies_use_quick"]={{t=0.1,id="rbxassetid://78700624599503",vol=1,pitch=1,pitchRand=0.1},{t=0.55,id="rbxassetid://120187119176806",vol=1.5,pitch=1,pitchRand=0.1}},
["medkit_sandwich_inspect"]="mute",
["medkit_sandwich_use"]={{t=0,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.4,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=2.35,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=2.91,id="rbxassetid://18128896162",vol=1,pitch=1,pitchRand=0.25},{t=3.2,id="rbxassetid://18128896162",vol=0.5,pitch=1,pitchRand=0.25},{t=4,id="rbxassetid://18128949754",vol=0.6,pitch=1,pitchRand=0.1}},
["medkit_sandwich_use_quick"]={{t=0.2,id="rbxassetid://18128895977",vol=1,pitch=1},{t=0.6,id="rbxassetid://18128896325",vol=1.25,pitch=1}},
["minigun_fighterjet_equip"]={{t=0.25,id="rbxassetid://17247639614",vol=0.25,pitch=1,pitchRand=0.1}},
["minigun_fighterjet_inspect"]={{t=0.4,id="rbxassetid://17247639614",vol=0.25,pitch=1,pitchRand=0.05},{t=2,id="rbxassetid://17247639272",vol=0.2,pitch=0.95,pitchRand=0.05},{t=5.1,id="rbxassetid://17247639272",vol=0.15,pitch=0.9,pitchRand=0.05}},
["minigun_wrappedminigun_equip"]={{t=0,id="rbxassetid://17247639614",vol=0.25,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://123443443495942",vol=0.5,pitch=1.25}},
["molotov_archmolotov_equip"]={{t=0.55,id="rbxassetid://118906938239363",vol=1,pitch=0.9,pitchRand=0.2}},
["molotov_archmolotov_idle"]={{t=0,id="rbxassetid://14812965418",vol=0.375,pitch=0.5,looped=true}},
["molotov_archmolotov_inspect"]={{t=0,id="rbxassetid://135079010981403",vol=1,pitch=1,pitchRand=0.1}},
["molotov_coffee_inspect"]={{t=1.9,id="rbxassetid://17814389291",vol=1,pitch=1.25}},
["molotov_hotcoals_idle"]="mute",
["molotov_hotcoals_lob_finish"]="mute",
["molotov_hotcoals_throw_finish"]="mute",
["molotov_lavalamp_idle"]={{t=0,id="rbxassetid://126501912769166",vol=0.375,pitch=1,looped=true}},
["molotov_shipinabottle_inspect"]="mute",
["paintballgun_bobagun_shoot1"]={{t=0,id="rbxassetid://17641356840",vol=0.75,pitch=2,pitchRand=0.25},{t=0,id="rbxassetid://18763517194",vol=1,pitch=1,pitchRand=0.1}},
["paintballgun_ketchupgun_shoot1"]={{t=0,id="rbxassetid://17641356840",vol=1.25,pitch=2,pitchRand=0.25}},
["paintballgun_lemonadegun_shoot1"]={{t=0,id="rbxasset://sounds//paintball.wav",vol=0.5,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://74462162324970",vol=1,pitch=1,pitchRand=0.1}},
["paintballgun_paintballoongun_reload"]={{t=0.6,id="rbxassetid://17092564046",vol=0.5,pitch=1.75},{t=0.6,id="rbxassetid://17803360572",vol=1,pitch=2,pitchRand=0.2},{t=1.2,id="rbxassetid://14427935597",vol=0.5,pitch=0.75},{t=1.2,id="rbxassetid://13456860578",vol=1.25,pitch=1.25},{t=2.15,id="rbxassetid://17092564046",vol=0.75,pitch=1},{t=2.15,id="rbxassetid://17803360572",vol=1,pitch=1,pitchRand=0.1}},
["paintballgun_paintballoongun_shoot1"]={{t=0,id="rbxasset://sounds//paintball.wav",vol=0.875,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://17803360572",vol=1,pitch=3,pitchRand=0.3}},
["paintballgun_slimegun_shoot1"]={{t=0,id="rbxassetid://17641356840",vol=1,pitch=1.5,pitchRand=0.25}},
["paintballgun_snowballgun_shoot1"]={{t=0,id="rbxassetid://78027467712109",vol=1,pitch=1.5,pitchRand=0.25}},
["permafrost_permasand_inspect"]={{t=1.8,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.8,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=3.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.7,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["permafrost_permasand_reload"]={{t=0.3,id="rbxassetid://97621886814272",vol=1,pitch=3,pitchRand=0.25},{t=0.3,id="rbxassetid://13160326139",vol=0.375,pitch=1.5},{t=0.3,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=0.5,id="rbxassetid://13236026280",vol=0.5,pitch=2.25},{t=0.5,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=1.7,id="rbxassetid://97621886814272",vol=1,pitch=2.5,pitchRand=0.125},{t=1.7,id="rbxassetid://13160326139",vol=0.375,pitch=1.25},{t=1.7,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4},{t=2.05,id="rbxassetid://13236026280",vol=0.375,pitch=1.75},{t=2.05,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["permafrost_permasand_shoot1"]={{t=0,id="rbxassetid://108185335541864",vol=0.875,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://100912632191313",vol=0.875,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["permafrost_permasand_throw"]={{t=0,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://87740786635301",vol=0.375,volRand=0.25,pitch=0.9,pitchRand=0.4}},
["permafrost_starforgepermafrost_shoot1"]={{t=0,id="rbxassetid://108185335541864",vol=0.875,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://100912632191313",vol=0.375,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://115754385002046",vol=0.875,pitch=1.5,pitchRand=0.25}},
["permafrost_temporalpermafrost_equip"]={{t=0,id="rbxassetid://134759861381574",vol=0.875,pitch=1,pitchRand=0.125}},
["permafrost_temporalpermafrost_shoot1"]={{t=0,id="rbxassetid://108185335541864",vol=0.875,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://107749254486160",vol=0.875,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://71198770216353",vol=0.875,pitch=1,pitchRand=0.25}},
["revolver_boneclawrevolver_shoot1"]={{t=0,ids={"rbxassetid://14417089307","rbxassetid://14417089152","rbxassetid://14417089046","rbxassetid://14417088974"},vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://104731232227748",vol=1,pitch=0.95,pitchRand=0.1}},
["revolver_cruiserevolver_equip"]={{t=0.5,id="rbxassetid://134815282110155",vol=1,pitch=1}},
["revolver_cruiserevolver_equip_empty"]="mute",
["revolver_cruiserevolver_inspect"]={{t=2.95,id="rbxassetid://134815282110155",vol=0.75,pitch=1.5},{t=3.55,id="rbxassetid://134815282110155",vol=0.5,pitch=1}},
["revolver_cruiserevolver_inspect_empty"]={{t=1.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.65,id="rbxassetid://13158735106",vol=0.15,pitch=1.625},{t=4.05,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["revolver_cruiserevolver_quickshot"]={{t=0,ids={"rbxassetid://14417089307","rbxassetid://14417089152","rbxassetid://14417089046","rbxassetid://14417088974"},vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://94299557217235",vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://134815282110155",vol=1.25,pitch=1}},
["revolver_cruiserevolver_reload"]={{t=0.5,id="rbxassetid://134815282110155",vol=1,pitch=1},{t=1,id="rbxassetid://134815282110155",vol=1,pitch=1.05},{t=1.1286,id="rbxassetid://134815282110155",vol=1,pitch=1.1},{t=1.2571,id="rbxassetid://134815282110155",vol=1,pitch=1.15},{t=1.3857,id="rbxassetid://134815282110155",vol=1,pitch=1.2},{t=1.5143,id="rbxassetid://134815282110155",vol=1,pitch=1.25},{t=1.6429,id="rbxassetid://134815282110155",vol=1,pitch=1.3},{t=1.7714,id="rbxassetid://134815282110155",vol=1,pitch=1.35}},
["revolver_cruiserevolver_reload_empty"]={{t=0.3,id="rbxassetid://134815282110155",vol=1,pitch=1},{t=0.3563,id="rbxassetid://134815282110155",vol=1,pitch=1.05},{t=0.4125,id="rbxassetid://134815282110155",vol=1,pitch=1.1},{t=0.4688,id="rbxassetid://134815282110155",vol=1,pitch=1.15},{t=0.525,id="rbxassetid://134815282110155",vol=1,pitch=1.2},{t=0.5813,id="rbxassetid://134815282110155",vol=1,pitch=1.25},{t=0.6375,id="rbxassetid://134815282110155",vol=1,pitch=1.3},{t=0.6937,id="rbxassetid://134815282110155",vol=1,pitch=1.35}},
["revolver_cruiserevolver_shoot1"]={{t=0,ids={"rbxassetid://14417089307","rbxassetid://14417089152","rbxassetid://14417089046","rbxassetid://14417088974"},vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://94299557217235",vol=1,pitch=0.95,pitchRand=0.1},{t=0.3,id="rbxassetid://134815282110155",vol=1,pitch=1}},
["revolver_deserteagle_equip"]={{t=0.15,id="rbxassetid://13158610792",vol=1,pitch=1}},
["revolver_deserteagle_reload"]={{t=0.1333,id="rbxassetid://13158330555",vol=1,pitch=1},{t=1.05,id="rbxassetid://13158330666",vol=1,pitch=1},{t=1.5667,id="rbxassetid://13158330383",vol=1,pitch=1}},
["revolver_deserteagle_reload_empty"]={{t=0.1333,id="rbxassetid://13158330555",vol=1,pitch=1},{t=1.05,id="rbxassetid://13158330666",vol=1,pitch=1},{t=1.55,id="rbxassetid://17247776127",vol=1,pitch=1}},
["revolver_deserteagle_shoot1"]={{t=0,id="rbxassetid://17803630344",vol=1.25,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://14417089307",vol=0.75,pitch=1,pitchRand=0.1}},
["revolver_keyvolver_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.5,id="rbxassetid://13483008798",vol=0.5,pitch=2},{t=0.5,id="rbxassetid://110122962237431",vol=0.375,pitch=1.5,pitchRand=0.5}},
["revolver_keyvolver_inspect"]={{t=0.25,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=0.25,id="rbxassetid://110122962237431",vol=1.25,pitch=1.25,pitchRand=0.25},{t=0.8,id="rbxassetid://13483008798",vol=1,pitch=2},{t=0.8,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=2.55,id="rbxassetid://71387264231358",vol=0.25,pitch=1.5},{t=3.1,id="rbxassetid://71387264231358",vol=0.125,pitch=1.25}},
["revolver_keyvolver_reload"]={{t=0.283,id="rbxassetid://13483008798",vol=1.25,pitch=2.5},{t=0.283,id="rbxassetid://90757583550672",vol=0.625,pitch=1.25,pitchRand=0.25},{t=0.75,id="rbxassetid://14241444681",vol=1,pitch=1.125},{t=0.75,id="rbxassetid://110122962237431",vol=1.25,pitch=1.375,pitchRand=0.25},{t=0.8478,id="rbxassetid://14241444681",vol=1,pitch=1.25},{t=0.8478,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.9457,id="rbxassetid://14241444681",vol=1,pitch=1.375},{t=0.9457,id="rbxassetid://110122962237431",vol=1.25,pitch=1.625,pitchRand=0.25},{t=1.0435,id="rbxassetid://14241444681",vol=1,pitch=1.5},{t=1.0435,id="rbxassetid://110122962237431",vol=1.25,pitch=1.75,pitchRand=0.25},{t=1.1413,id="rbxassetid://14241444681",vol=1,pitch=1.625},{t=1.1413,id="rbxassetid://110122962237431",vol=1.25,pitch=1.875,pitchRand=0.25},{t=1.2392,id="rbxassetid://14241444681",vol=1,pitch=1.75},{t=1.2392,id="rbxassetid://110122962237431",vol=1.25,pitch=2,pitchRand=0.25},{t=1.637,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=1.837,id="rbxassetid://13483008798",vol=1.25,pitch=1.75},{t=1.837,id="rbxassetid://90757583550672",vol=0.625,pitch=1,pitchRand=0.1}},
["revolver_keyvolver_reload_empty"]={{t=0.283,id="rbxassetid://13483008798",vol=1.25,pitch=2.5},{t=0.283,id="rbxassetid://90757583550672",vol=0.625,pitch=1.25,pitchRand=0.25},{t=0.566,id="rbxassetid://14241444681",vol=1,pitch=1.125},{t=0.566,id="rbxassetid://110122962237431",vol=1.25,pitch=1.375,pitchRand=0.25},{t=0.6105,id="rbxassetid://14241444681",vol=1,pitch=1.25},{t=0.6105,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.655,id="rbxassetid://14241444681",vol=1,pitch=1.375},{t=0.655,id="rbxassetid://110122962237431",vol=1.25,pitch=1.625,pitchRand=0.25},{t=0.6995,id="rbxassetid://14241444681",vol=1,pitch=1.5},{t=0.6995,id="rbxassetid://110122962237431",vol=1.25,pitch=1.75,pitchRand=0.25},{t=0.744,id="rbxassetid://14241444681",vol=1,pitch=1.625},{t=0.744,id="rbxassetid://110122962237431",vol=1.25,pitch=1.875,pitchRand=0.25},{t=0.7885,id="rbxassetid://14241444681",vol=1,pitch=1.75},{t=0.7885,id="rbxassetid://110122962237431",vol=1.25,pitch=2,pitchRand=0.25},{t=0.833,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=1.283,id="rbxassetid://13483008798",vol=1.25,pitch=1.75},{t=1.283,id="rbxassetid://90757583550672",vol=0.625,pitch=1,pitchRand=0.1},{t=2.05,id="rbxassetid://13483008798",vol=0.5,pitch=2},{t=2.05,id="rbxassetid://110122962237431",vol=0.375,pitch=1.5,pitchRand=0.5}},
["revolver_keyvolver_shoot1"]={{t=0,ids={"rbxassetid://14417089307","rbxassetid://14417089152","rbxassetid://14417089046","rbxassetid://14417088974"},vol=1,pitch=0.75,pitchRand=0.125},{t=0,ids={"rbxassetid://14417089307","rbxassetid://14417089152","rbxassetid://14417089046","rbxassetid://14417088974"},vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://13483008798",vol=1.25,pitch=2},{t=0,id="rbxassetid://90757583550672",vol=0.625,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1}},
["revolver_peppergun_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=0.4,id="rbxassetid://13456860578",vol=0.75,pitch=1.5},{t=0.9,id="rbxassetid://13483008798",vol=1,pitch=2},{t=1.65,id="rbxassetid://13158330383",vol=1,pitch=1}},
["revolver_peppergun_equip_empty"]={{t=0,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=0.4,id="rbxassetid://13456860578",vol=0.75,pitch=1.5},{t=0.9,id="rbxassetid://13483008798",vol=1,pitch=2}},
["revolver_peppergun_inspect"]={{t=2.4,id="rbxassetid://13456860578",vol=1,pitch=1.5},{t=2.9,id="rbxassetid://13483008798",vol=0.5,pitch=2}},
["revolver_peppergun_reload"]={{t=0.15,id="rbxassetid://13483008798",vol=1,pitch=2},{t=0.85,id="rbxassetid://14240944488",vol=0.75,pitch=1},{t=2,id="rbxassetid://14240944327",vol=1,pitch=1},{t=2.6,id="rbxassetid://13483008798",vol=1,pitch=1.5}},
["revolver_peppergun_reload_empty"]={{t=0.15,id="rbxassetid://13483008798",vol=1,pitch=2},{t=1.2,id="rbxassetid://14240944327",vol=1,pitch=1},{t=1.8,id="rbxassetid://13483008798",vol=1,pitch=1.5}},
["revolver_peppergun_shoot1"]={{t=0,ids={"rbxassetid://116197718267373","rbxassetid://70565429278087","rbxassetid://134615455726492"},vol=1,pitch=1,pitchRand=0.1}},
["revolver_peppermintsheriff_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=0.4,id="rbxassetid://13483008798",vol=1,pitch=2}},
["revolver_peppermintsheriff_inspect"]={{t=0.2,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=0.55,id="rbxassetid://13456860578",vol=1.25,pitch=1.75},{t=1,id="rbxassetid://13483008798",vol=1,pitch=2.25},{t=4.95,id="rbxassetid://13456860578",vol=1.5,pitch=1.75},{t=5.4,id="rbxassetid://13483008798",vol=1.25,pitch=2.75},{t=5.65,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=6.06,id="rbxassetid://13483008798",vol=1,pitch=2.25}},
["revolver_peppermintsheriff_reload"]={{t=0.25,id="rbxassetid://13483008798",vol=1,pitch=2.25},{t=0.9,id="rbxassetid://14240944488",vol=0.75,pitch=1.25},{t=1.8,id="rbxassetid://14240944327",vol=1,pitch=1.25},{t=2.15,id="rbxassetid://13483008798",vol=1,pitch=1.75}},
["revolver_peppermintsheriff_reload_empty"]={{t=0.25,id="rbxassetid://13483008798",vol=1,pitch=2.25},{t=1.75,id="rbxassetid://14240944327",vol=1,pitch=1.25},{t=2.15,id="rbxassetid://13483008798",vol=1,pitch=1.75}},
["revolver_peppermintsheriff_shoot1"]={{t=0,ids={"rbxassetid://137835445333923"},vol=1,pitch=1.5,pitchRand=0.25},{t=0,ids={"rbxassetid://111635700014206","rbxassetid://71082815960227","rbxassetid://102452124576950"},vol=1,pitch=1.2,pitchRand=0.1}},
["revolver_sheriff_equip"]={{t=0,id="rbxassetid://13456860578",vol=1.25,pitch=1.25},{t=0.4,id="rbxassetid://13483008798",vol=1,pitch=2}},
["revolver_sheriff_inspect"]={{t=0.2,id="rbxassetid://13456860578",vol=1.5,pitch=1.25},{t=0.55,id="rbxassetid://13456860578",vol=1.25,pitch=1.5},{t=1,id="rbxassetid://13483008798",vol=1,pitch=2},{t=4.95,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=5.4,id="rbxassetid://13483008798",vol=1.25,pitch=2.5},{t=5.65,id="rbxassetid://13456860578",vol=1.25,pitch=1.25},{t=6.06,id="rbxassetid://13483008798",vol=1,pitch=2}},
["revolver_sheriff_reload"]={{t=0.25,id="rbxassetid://13483008798",vol=1,pitch=2},{t=0.9,id="rbxassetid://14240944488",vol=0.75,pitch=1},{t=1.8,id="rbxassetid://14240944327",vol=1,pitch=1},{t=2.15,id="rbxassetid://13483008798",vol=1,pitch=1.5}},
["revolver_sheriff_reload_empty"]={{t=0.25,id="rbxassetid://13483008798",vol=1,pitch=2},{t=1.75,id="rbxassetid://14240944327",vol=1,pitch=1},{t=2.15,id="rbxassetid://13483008798",vol=1,pitch=1.5}},
["revolver_sheriff_shoot1"]={{t=0,ids={"rbxassetid://137835445333923"},vol=1,pitch=1.25,pitchRand=0.25},{t=0,ids={"rbxassetid://111635700014206","rbxassetid://71082815960227","rbxassetid://102452124576950"},vol=1,pitch=0.95,pitchRand=0.1}},
["riotshield_energyshield_attack1"]={{t=0,id="rbxassetid://98658929863025",vol=0.875,pitch=1.1,pitchRand=0.2},{t=0,id="rbxassetid://104396544264853",vol=0.25,pitch=1.5,pitchRand=0.25}},
["riotshield_energyshield_attack2"]={{t=0,id="rbxassetid://98658929863025",vol=0.875,pitch=0.9,pitchRand=0.1},{t=0,id="rbxassetid://104396544264853",vol=0.25,pitch=1.5,pitchRand=0.25}},
["riotshield_energyshield_equip"]={{t=0,id="rbxassetid://104396544264853",vol=0.375,pitch=1,pitchRand=0.1}},
["rpg_rocketlauncher_inspect"]={{t=2.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.05,id="rbxassetid://13158735106",vol=0.2,pitch=1.25}},
["rpg_rocketlauncher_reload"]={{t=0.85,id="rbxassetid://13456746075",vol=0.75,pitch=1.25}},
["satchel_advancedsatchel_detonate"]={{t=0,id="rbxassetid://77105035737299",vol=1,pitch=1,pitchRand=0.1}},
["satchel_lifeguardsatchel_detonate"]={{t=0,id="rbxassetid://75265411785539",vol=1,pitch=1.75,pitchRand=0.25},{t=0,id="rbxassetid://105553937408843",vol=0.5,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://124144337176625",vol=0.5,pitch=1.25,pitchRand=0.25}},
["satchel_pizzabox_detonate"]={{t=0.15,id="rbxassetid://129245637994313",vol=1,pitch=1.5},{t=0.15,id="rbxassetid://80643999817278",vol=1,pitch=1.5}},
["satchel_pizzabox_inspect"]={{t=0.3,id="rbxassetid://124893673183314",vol=1,pitch=1},{t=1.9,id="rbxassetid://129245637994313",vol=0.5,pitch=1.5},{t=1.9,id="rbxassetid://80643999817278",vol=0.5,pitch=1.5},{t=2.65,id="rbxassetid://13456860578",vol=1,pitch=1},{t=2.65,id="rbxassetid://13160326139",vol=0.25,pitch=1}},
["satchel_potionsatchel_detonate"]={{t=0,id="rbxassetid://98591199808287",vol=1,pitch=1,pitchRand=0.1}},
["scythe_anchor_attack1"]={{t=0,id="rbxassetid://18763594759",vol=0.75,pitch=1.25}},
["scythe_anchor_attack2"]={{t=0,id="rbxassetid://18763594759",vol=0.75,pitch=1.5}},
["scythe_batscythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=1.5}},
["scythe_batscythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://122106573913822",vol=1,pitch=1.25}},
["scythe_bugnet_attack1"]={{t=0,id="rbxassetid://14111617408",vol=0.5,pitch=1},{t=0,id="rbxassetid://112262347612742",vol=1,pitch=1}},
["scythe_bugnet_attack2"]={{t=0,id="rbxassetid://14111617269",vol=0.5,pitch=1},{t=0,id="rbxassetid://88326684922300",vol=1,pitch=1}},
["scythe_cryoscythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://101947200611951",vol=0.75,pitch=1}},
["scythe_cryoscythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://75229437160477",vol=0.75,pitch=1}},
["scythe_cryoscythe_equip"]={{t=0,id="rbxassetid://87530961030230",vol=1,pitch=1}},
["scythe_crystalscythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://118748685078128",vol=0.75,pitch=1.5}},
["scythe_crystalscythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://118748685078128",vol=0.75,pitch=1.75}},
["scythe_crystalscythe_equip"]={{t=0.2,id="rbxassetid://134472359434980",vol=0.5,pitch=1},{t=0.7,id="rbxassetid://134472359434980",vol=0.4,pitch=1.25}},
["scythe_crystalscythe_inspect"]={{t=1.95,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.05,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.95,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.3,id="rbxassetid://134472359434980",vol=0.5,pitch=1},{t=4.8,id="rbxassetid://134472359434980",vol=0.4,pitch=1.25},{t=5.175,id="rbxassetid://134472359434980",vol=0.3,pitch=1.5},{t=5.95,id="rbxassetid://13160326139",vol=0.375,pitch=1},{t=6.65,id="rbxassetid://108380234827963",vol=0.5,pitch=1.75,pitchRand=0.25},{t=7.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["scythe_keythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://135836738518083",vol=0.75,pitch=1.25}},
["scythe_keythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://135836738518083",vol=0.75,pitch=1.5}},
["scythe_palmscythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://113094896439924",vol=1.5,pitch=1}},
["scythe_palmscythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://113094896439924",vol=1.5,pitch=1.25}},
["scythe_palmscythe_equip"]={{t=0,id="rbxassetid://97240602665126",vol=1,pitch=0.95,pitchRand=0.1}},
["scythe_palmscythe_inspect"]="mute",
["scythe_sakurascythe_attack1"]={{t=0,id="rbxassetid://14111617408",vol=1,pitch=1},{t=0,id="rbxassetid://92508229482425",vol=1,pitch=1}},
["scythe_sakurascythe_attack2"]={{t=0,id="rbxassetid://14111617269",vol=1,pitch=1},{t=0,id="rbxassetid://92508229482425",vol=1,pitch=1.1}},
["shorty_balloonshorty_inspect_rare"]={{t=2.5,id="rbxassetid://13158735106",vol=0.75,pitch=2},{t=3.6667,id="rbxassetid://13456860578",vol=1.5,pitch=1.5},{t=4.4167,id="rbxassetid://17803360572",vol=1,pitch=2}},
["shorty_balloonshorty_reload"]={{t=0.2833,id="rbxassetid://17803360572",vol=1,pitch=2},{t=0.5833,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=0.5833,id="rbxassetid://17803360572",vol=1,pitch=3},{t=1.6833,id="rbxassetid://13235979356",vol=1,pitch=1},{t=1.6833,id="rbxassetid://17803360572",vol=1,pitch=1.5},{t=2.3,id="rbxassetid://17803360572",vol=1,pitch=2}},
["shorty_balloonshorty_reload_empty"]={{t=0.2833,id="rbxassetid://17803360572",vol=1,pitch=2},{t=0.5833,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=0.5833,id="rbxassetid://17803360572",vol=1,pitch=3},{t=0.6167,id="rbxassetid://13236026280",vol=0.5,pitch=1.1},{t=0.6167,id="rbxassetid://17803360572",vol=1,pitch=3},{t=1.6833,id="rbxassetid://13235979356",vol=1,pitch=1},{t=1.6833,id="rbxassetid://17803360572",vol=1,pitch=1.5},{t=1.75,id="rbxassetid://13235979356",vol=1,pitch=1.1},{t=1.75,id="rbxassetid://17803360572",vol=1,pitch=1.5},{t=2.3,id="rbxassetid://13483008798",vol=1,pitch=1},{t=2.3,id="rbxassetid://17803360572",vol=1,pitch=2}},
["shorty_balloonshorty_shoot1"]={{t=0.02,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.04,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.06,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.08,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.1,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3}},
["shorty_bubbleshorty_inspect"]={{t=1.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["shorty_bubbleshorty_reload"]={{t=0.3,id="rbxassetid://13483008798",vol=1,pitch=1.25},{t=0.35,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=1.75,id="rbxassetid://13235979356",vol=1,pitch=1},{t=2.3,id="rbxassetid://13483008798",vol=1,pitch=1}},
["shorty_bubbleshorty_reload_empty"]={{t=0.3,id="rbxassetid://13483008798",vol=1,pitch=1.25},{t=0.3,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=0.4,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=1.75,id="rbxassetid://13235979356",vol=1,pitch=1},{t=1.85,id="rbxassetid://13235979356",vol=1,pitch=1},{t=2.3,id="rbxassetid://13483008798",vol=1,pitch=1}},
["shorty_bubbleshorty_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://113753648748200",vol=1.125,pitch=1,pitchRand=0.1}},
["shorty_cannonshorty_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=0.75,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://115048215905027",vol=1.25,pitch=0.95,pitchRand=0.1}},
["shorty_demonshorty_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=0.75,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://108887853497578",vol=1.25,pitch=0.95,pitchRand=0.1}},
["shorty_reload2"]={{t=0.2833,id="rbxassetid://13483008798",vol=1,pitch=1.25},{t=1.6833,id="rbxassetid://13235979356",vol=1,pitch=1},{t=2.3,id="rbxassetid://13483008798",vol=1,pitch=1}},
["shorty_reload2_empty"]={{t=0.2833,id="rbxassetid://13483008798",vol=1,pitch=1.25},{t=1.6833,id="rbxassetid://13235979356",vol=1,pitch=1},{t=1.75,id="rbxassetid://13235979356",vol=1,pitch=1.1},{t=2.3,id="rbxassetid://13483008798",vol=1,pitch=1}},
["shotgun_balloonshotgun_equip"]={{t=0,id="rbxassetid://17803341029",vol=1,pitch=1}},
["shotgun_balloonshotgun_inspect"]={{t=1.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.25,id="rbxassetid://17803360572",vol=1,pitch=2},{t=3.5,id="rbxassetid://17803360572",vol=1,pitch=1.25},{t=4.1,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["shotgun_balloonshotgun_inspect_rare"]={{t=1,id="rbxassetid://17803360572",vol=1,pitch=2},{t=1,id="rbxassetid://13236026280",vol=1,pitch=1},{t=1.717,id="rbxassetid://13160326139",vol=1,pitch=1.25},{t=4.5,id="rbxassetid://13160326139",vol=0.5,pitch=1.75},{t=5.1,id="rbxassetid://17803360572",vol=1,pitch=3},{t=5.25,id="rbxassetid://17803360572",vol=1,pitch=1.25}},
["shotgun_balloonshotgun_reload_empty_finish2"]={{t=0.56,id="rbxassetid://17803360572",vol=1,pitch=2},{t=0.75,id="rbxassetid://17803360572",vol=1,pitch=1.25}},
["shotgun_balloonshotgun_reload_empty_start"]={{t=0.05,id="rbxassetid://17803360572",vol=1,pitch=2},{t=0.9,id="rbxassetid://17803360572",vol=1,pitch=3},{t=1.45,id="rbxassetid://17803360572",vol=1,pitch=1.25}},
["shotgun_balloonshotgun_reload_finish"]={{t=0.125,id="rbxassetid://17803360572",vol=1,pitch=3}},
["shotgun_balloonshotgun_reload_segment"]={{t=0.15,id="rbxassetid://17803360572",vol=1,pitch=3}},
["shotgun_balloonshotgun_shoot1"]={{t=0.03,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.06,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.09,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.12,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.15,id="rbxassetid://17803308936",vol=1,volRand=0.25,pitch=1,pitchRand=0.3},{t=0.35,id="rbxassetid://17803360572",vol=1,pitch=2},{t=0.5,id="rbxassetid://17803360572",vol=1,pitch=1.25},{t=0.6,id="rbxassetid://17803368105",vol=0.5,pitch=0.75,pitchRand=0.25}},
["shotgun_broomstick_equip"]={{t=0,id="rbxassetid://124072278569896",vol=0.5,pitch=0.95,pitchRand=0.1}},
["shotgun_broomstick_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://83828319245396",vol=1.5,pitch=1,pitchRand=0.25},{t=0.35,id="rbxassetid://13515046921",vol=1,pitch=1.25},{t=0.5,id="rbxassetid://13515046988",vol=1,pitch=1.25},{t=0.6,id="rbxassetid://13531443905",vol=0.125,pitch=0.75,pitchRand=0.25}},
["shotgun_cactusshotgun_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=1,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://117893025759206",vol=1.25,pitch=1,pitchRand=0.25},{t=0.35,id="rbxassetid://13515046921",vol=1,pitch=1.25},{t=0.5,id="rbxassetid://13515046988",vol=1,pitch=1.25},{t=0.6,id="rbxassetid://13531443905",vol=0.125,pitch=0.75,pitchRand=0.25}},
["shotgun_hypershotgun_shoot1"]={{t=0,id="rbxassetid://18763645670",vol=1.125,pitch=0.95,pitchRand=0.1},{t=0.35,id="rbxassetid://13515046921",vol=1,pitch=1.25},{t=0.5,id="rbxassetid://13515046988",vol=1,pitch=1.25},{t=0.6,id="rbxassetid://13531443905",vol=0.125,pitch=0.75,pitchRand=0.25}},
["shotgun_sharkshotgun_equip"]={{t=0.7,id="rbxassetid://93644201634454",vol=0.75,pitch=0.75,pitchRand=0.1},{t=0.7,id="rbxassetid://107381185026224",vol=0.5,pitch=1,pitchRand=0.1}},
["shotgun_sharkshotgun_inspect"]={{t=1.65,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1},{t=2.1,id="rbxassetid://93644201634454",vol=0.75,pitch=0.75,pitchRand=0.1},{t=2.7,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.1,id="rbxassetid://93644201634454",vol=0.375,pitch=0.875,pitchRand=0.05},{t=3.45,id="rbxassetid://93644201634454",vol=0.375,pitch=0.875,pitchRand=0.05},{t=4,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1},{t=4.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=5.35,id="rbxassetid://93644201634454",vol=0.75,pitch=0.75,pitchRand=0.1},{t=6,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["shotgun_sharkshotgun_reload_empty_finish2"]={{t=0.45,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1},{t=0.85,id="rbxassetid://93644201634454",vol=0.25,pitch=0.75,pitchRand=0.1}},
["shotgun_sharkshotgun_reload_empty_start"]={{t=0.35,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1},{t=0.9,id="rbxassetid://13515046872",vol=1,pitch=1},{t=0.9,id="rbxassetid://71924311860992",vol=0.75,pitch=1}},
["shotgun_sharkshotgun_reload_finish"]="mute",
["shotgun_sharkshotgun_reload_segment"]={{t=0.1,id="rbxassetid://13515046872",vol=1,pitch=1},{t=0.1,id="rbxassetid://71924311860992",vol=0.75,pitch=1}},
["shotgun_sharkshotgun_reload_start"]={{t=0.3,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1}},
["shotgun_sharkshotgun_shoot1"]={{t=0,id="rbxassetid://13479562219",vol=0.75,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://89420994269759",vol=1,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://107381185026224",vol=1,pitch=1,pitchRand=0.1},{t=0.3,id="rbxassetid://93644201634454",vol=0.75,pitch=1,pitchRand=0.1},{t=0.45,id="rbxassetid://93644201634454",vol=0.25,pitch=0.75,pitchRand=0.1}},
["shotgun_shotkey_inspect"]={{t=1.85,id="rbxassetid://71387264231358",vol=2.5,pitch=1.25},{t=2.16,id="rbxassetid://13236026280",vol=0.625,pitch=2},{t=5,id="rbxassetid://71387264231358",vol=2.5,pitch=0.875},{t=5.4,id="rbxassetid://13236026280",vol=0.5,pitch=1.75}},
["shotgun_shotkey_inspect_empty"]={{t=1.75,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["shotgun_shotkey_reload_empty_finish2"]="mute",
["shotgun_shotkey_reload_empty_start"]={{t=0.2,id="rbxassetid://71387264231358",vol=2.5,pitch=1},{t=0.4,id="rbxassetid://71387264231358",vol=1.5,pitch=0.875},{t=0.9,id="rbxassetid://13515046872",vol=0.75,pitch=1},{t=0.9,id="rbxassetid://90757583550672",vol=0.5,pitch=3,pitchRand=0.25}},
["shotgun_shotkey_reload_segment"]={{t=0.1,id="rbxassetid://13515046872",vol=0.75,pitch=1},{t=0.1,id="rbxassetid://90757583550672",vol=0.5,pitch=3,pitchRand=0.25}},
["shotgun_shotkey_shoot1"]={{t=0,id="rbxassetid://115657023572170",vol=1,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://13479562219",vol=0.875,pitch=2,pitchRand=0.25},{t=0.2,id="rbxassetid://96253147006478",vol=0.75,pitch=1.25},{t=0.4,id="rbxassetid://96253147006478",vol=0.25,pitch=1.5}},
["slingshot_harp_inspect"]={{t=3.6,id="rbxassetid://106485622539697",vol=1,pitch=1,pitchRand=0.1}},
["slingshot_harp_shoot1"]={{t=0,id="rbxassetid://117069125273832",vol=0.75,pitch=1.75,cam=0.5},{t=0,id="rbxassetid://127039236309973",vol=1,pitch=1,cam=0.25}},
["slingshot_keyshot_inspect"]={{t=0.55,id="rbxassetid://8971407217",vol=0.5,pitch=1.25},{t=0.55,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=3.4,id="rbxassetid://14241444681",vol=0.5,pitch=1.5},{t=3.4,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=3.4,id="rbxasset://sounds//Rubber band sling shot.mp3",vol=0.75,pitch=1.4,pitchRand=0.2}},
["slingshot_keyshot_shoot1"]={{t=0,id="rbxasset://sounds//Rubber band sling shot.mp3",vol=0.75,pitch=1,pitchRand=0.375},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1.4,pitchRand=0.1}},
["slingshot_palmshot_shoot1"]={{t=0,id="rbxasset://sounds//Rubber band sling shot.mp3",vol=1,pitch=1,pitchRand=0.375},{t=0,id="rbxassetid://93884348190930",vol=0.75,pitch=1,pitchRand=0.375}},
["slingshot_slingshotula_shoot1"]={{t=0,id="rbxasset://sounds//Rubber band sling shot.mp3",vol=1,pitch=1,pitchRand=0.375},{t=0,id="rbxassetid://122106573913822",vol=2,pitch=3,pitchRand=0.5}},
["sniper_campfiresniper_inspect"]={{t=0.3,id="rbxassetid://112852622692949",vol=0.875,pitch=1.1,pitchRand=0.1},{t=1.4667,id="rbxassetid://117184161634687",vol=0.875,pitch=1,pitchRand=0.05},{t=2.1833,id="rbxassetid://13455395017",vol=1,pitch=2},{t=2.3667,id="rbxassetid://13455395017",vol=1,pitch=1},{t=3.5833,id="rbxassetid://13455394948",vol=1,pitch=1},{t=3.8167,id="rbxassetid://13455394948",vol=1,pitch=2}},
["sniper_campfiresniper_reload"]={{t=0.5,id="rbxassetid://112852622692949",vol=0.875,pitch=1.1,pitchRand=0.1},{t=1.42,id="rbxassetid://117184161634687",vol=0.875,pitch=1,pitchRand=0.05}},
["sniper_campfiresniper_reload_empty"]={{t=0.65,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.65,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.883,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25},{t=1.083,id="rbxassetid://112852622692949",vol=0.875,pitch=1.1,pitchRand=0.1},{t=1.933,id="rbxassetid://117184161634687",vol=0.875,pitch=1,pitchRand=0.05},{t=2.713,id="rbxassetid://13455394948",vol=1,pitch=1},{t=2.963,id="rbxassetid://13455394948",vol=1,pitch=2}},
["sniper_eventhorizon_equip"]={{t=0,id="rbxassetid://17672502716",vol=0.75,pitch=0.75,pitchRand=0.05}},
["sniper_eventhorizon_inspect"]={{t=1.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.5,id="rbxassetid://13158735106",vol=0.25,pitch=1.25}},
["sniper_eventhorizon_reload"]={{t=0,id="rbxassetid://113227486192611",vol=0.875,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://122971606160018",vol=0.875,pitch=1,pitchRand=0.1},{t=1.43,id="rbxassetid://17672502879",vol=0.875,pitch=0.875},{t=1.9,id="rbxassetid://17672502879",vol=0.5,pitch=3}},
["sniper_eventhorizon_reload_empty"]={{t=0,id="rbxassetid://113227486192611",vol=0.875,pitch=0.7,pitchRand=0.1},{t=0,id="rbxassetid://122971606160018",vol=0.875,pitch=0.7,pitchRand=0.1},{t=2.13,id="rbxassetid://17672502879",vol=0.875,pitch=0.875},{t=2.75,id="rbxassetid://17672502879",vol=0.5,pitch=3}},
["sniper_eventhorizon_shoot1"]={{t=0,id="rbxassetid://17672502566",vol=0.875,pitch=0.725,pitchRand=0.05},{t=0,ids={"rbxassetid://124463680760542","rbxassetid://93542288707517","rbxassetid://110622947899700","rbxassetid://96443038656377"},vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,ids={"rbxassetid://77109116351775","rbxassetid://134101368984038"},vol=0.875,pitch=0.6,pitchRand=0.1}},
["sniper_eyethingsniper_shoot1"]={{t=0,id="rbxassetid://13270206222",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206087",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://71304774842482",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0.5,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.567,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.617,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.8,id="rbxassetid://13455394948",vol=1,pitch=2},{t=0.85,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25}},
["sniper_gingerbreadsniper_shoot1"]={{t=0,id="rbxassetid://13270206222",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206087",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://77337417964164",vol=1.125,pitch=0.95,pitchRand=0.1},{t=0.5,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.567,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.617,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.8,id="rbxassetid://13455394948",vol=1,pitch=2},{t=0.85,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25}},
["sniper_hypersniper_shoot1"]={{t=0,id="rbxassetid://18763645923",vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206087",vol=0.875,pitch=0.75,pitchRand=0.1},{t=0.5,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.567,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.617,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.8,id="rbxassetid://13455394948",vol=1,pitch=2},{t=0.85,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25}},
["sniper_keyper_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.35,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.55,id="rbxassetid://13455394948",vol=1,pitch=2}},
["sniper_keyper_shoot1"]={{t=0,id="rbxassetid://115657023572170",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206222",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206087",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0.5,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.567,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.617,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.8,id="rbxassetid://13455394948",vol=1,pitch=2},{t=0.85,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25}},
["sniper_krakensniper_equip"]={{t=0,id="rbxassetid://94840995308277",vol=1,pitch=0.95,pitchRand=0.1}},
["sniper_krakensniper_inspect"]={{t=1.25,id="rbxassetid://13158735106",vol=0.125,pitch=1.75},{t=2.55,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=3.05,id="rbxassetid://13455395017",vol=1,pitch=2},{t=3.2,id="rbxassetid://13455395017",vol=1,pitch=1},{t=4.45,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=4.7,id="rbxassetid://13455395017",vol=1,pitch=1},{t=4.85,id="rbxassetid://13455395017",vol=1,pitch=2},{t=5.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["sniper_krakensniper_reload"]={{t=0.5,id="rbxassetid://13455229044",vol=1,pitch=1.1},{t=1.42,id="rbxassetid://13455229188",vol=1,pitch=1.1},{t=1.42,id="rbxassetid://95037373534371",vol=1,pitch=0.95,pitchRand=0.1}},
["sniper_krakensniper_reload_empty"]={{t=0.65,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.65,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.883,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25},{t=1.083,id="rbxassetid://13455229044",vol=1,pitch=1.1},{t=1.083,id="rbxassetid://120851430271859",vol=1,pitch=0.95,pitchRand=0.1},{t=1.933,id="rbxassetid://13455229188",vol=1,pitch=1.1},{t=1.933,id="rbxassetid://95037373534371",vol=1,pitch=0.95,pitchRand=0.1},{t=2.713,id="rbxassetid://13455394948",vol=1,pitch=1},{t=2.963,id="rbxassetid://13455394948",vol=1,pitch=2}},
["sniper_krakensniper_shoot1"]={{t=0,id="rbxassetid://13270206222",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://13270206087",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://99859788549322",vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://114298883120933",vol=1,pitch=0.95,pitchRand=0.1},{t=0.65,id="rbxassetid://13455395017",vol=1,pitch=2},{t=0.717,id="rbxassetid://13455395017",vol=1,pitch=1},{t=0.767,id="rbxassetid://13455394948",vol=1,pitch=1},{t=0.95,id="rbxassetid://13455394948",vol=1,pitch=2},{t=1,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25}},
["sniper_lightfifty_equip"]={{t=0.35,id="rbxassetid://13455229044",vol=1,pitch=2}},
["sniper_lightfifty_inspect"]={{t=4.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["sniper_lightfifty_reload"]={{t=0.4,id="rbxassetid://13455229044",vol=1,pitch=0.8},{t=1.7,id="rbxassetid://13455229188",vol=1,pitch=0.8}},
["sniper_lightfifty_reload_empty"]={{t=0.75,id="rbxassetid://13455395017",vol=1,pitch=1.25},{t=1.5,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25},{t=1.5,id="rbxassetid://13455229044",vol=1,pitch=0.8},{t=2.25,id="rbxassetid://13455229188",vol=1,pitch=0.8},{t=2.9,id="rbxassetid://13455395017",vol=1,pitch=0.7}},
["sniper_lightfifty_shoot1"]={{t=0,id="rbxassetid://13270206222",vol=1.1,pitch=0.7,pitchRand=0.05},{t=0,id="rbxassetid://13270206087",vol=1.1,pitch=0.7,pitchRand=0.05},{t=0.55,id="rbxassetid://13455395017",vol=1,pitch=1.25},{t=1,id="rbxassetid://13455395090",vol=0.25,pitch=0.75,pitchRand=0.25},{t=1,id="rbxassetid://13455395017",vol=1,pitch=0.7}},
["sniper_pixelsniper_equip"]={{t=0.35,id="rbxassetid://17650837861",vol=1,pitch=2},{t=0.55,id="rbxassetid://17650837861",vol=1,pitch=3}},
["sniper_pixelsniper_inspect"]={{t=0.2,id="rbxassetid://17650945056",vol=1,pitch=1.5},{t=1.3333,id="rbxassetid://17650945056",vol=1,pitch=1},{t=2,id="rbxassetid://17650837861",vol=1,pitch=3},{t=2.2,id="rbxassetid://17650837861",vol=1,pitch=2},{t=2.9333,id="rbxassetid://17650837861",vol=1,pitch=2},{t=3.1333,id="rbxassetid://17650837861",vol=1,pitch=3}},
["sniper_pixelsniper_reload"]={{t=0.5,id="rbxassetid://17650945056",vol=1,pitch=1.5},{t=1.42,id="rbxassetid://17650945056",vol=1,pitch=1}},
["sniper_pixelsniper_reload_empty"]={{t=0.65,id="rbxassetid://17650837861",vol=1,pitch=3},{t=0.65,id="rbxassetid://17650837861",vol=1,pitch=2},{t=0.883,id="rbxassetid://17650838003",vol=0.5,pitch=0.875,pitchRand=0.25},{t=1.083,id="rbxassetid://17650945056",vol=1,pitch=1.5},{t=1.933,id="rbxassetid://17650945056",vol=1,pitch=1},{t=2.713,id="rbxassetid://17650837861",vol=1,pitch=2},{t=2.963,id="rbxassetid://17650837861",vol=1,pitch=3}},
["sniper_pixelsniper_shoot1"]={{t=0,id="rbxassetid://17650837718",vol=1,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://17650837503",vol=0.875,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://17650964342",vol=0.75,pitch=1,pitchRand=0.1},{t=0.5,id="rbxassetid://17650837861",vol=1,pitch=3},{t=0.567,id="rbxassetid://17650837861",vol=1,pitch=2},{t=0.617,id="rbxassetid://17650837861",vol=1,pitch=2},{t=0.8,id="rbxassetid://17650837861",vol=1,pitch=3},{t=0.85,id="rbxassetid://17650838003",vol=0.5,pitch=0.875,pitchRand=0.25}},
["spear_thunderpike_attack1"]={{t=0,ids={"rbxassetid://117634080761694","rbxassetid://119713534712313","rbxassetid://105025971160103"},vol=0.9,volRand=0.2,pitch=0.95,pitchRand=0.1},{t=0,id="rbxassetid://105878511538586",vol=0.875,pitch=1,pitchRand=0.2}},
["spray_boneclawspray_shoot1"]={{t=0,id="rbxassetid://100354903585817",vol=0.75,pitch=0.75,pitchRand=0.1},{t=0,id="rbxassetid://104731232227748",vol=0.75,pitch=1.5,pitchRand=0.25}},
["spray_boneclawspray_shoot_final"]={{t=0,id="rbxassetid://100354903585817",vol=0.75,pitch=0.75,pitchRand=0.1},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1.5},{t=0,id="rbxassetid://104731232227748",vol=0.75,pitch=1.5,pitchRand=0.25}},
["spray_campfirespray_inspect"]={{t=1.15,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=1.85,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["spray_campfirespray_reload"]={{t=0.55,id="rbxassetid://112852622692949",vol=0.875,pitch=1.1,pitchRand=0.1},{t=1.3,id="rbxassetid://117184161634687",vol=0.875,pitch=1,pitchRand=0.05}},
["spray_campfirespray_reload_empty"]={{t=0.45,id="rbxassetid://112852622692949",vol=0.875,pitch=1.1,pitchRand=0.1},{t=1.5,id="rbxassetid://117184161634687",vol=0.875,pitch=1,pitchRand=0.05}},
["spray_campfirespray_shoot1"]={{t=0,id="rbxassetid://100354903585817",vol=0.875,pitch=1,pitchRand=0.2}},
["spray_keyspray_equip"]={{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.3833,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.3833,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.45,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.45,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.5,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.5,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.6,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.6,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.6833,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.6833,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.7833,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.7833,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.8167,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.8167,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.9,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.9,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=1.3167,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["spray_keyspray_inspect"]={{t=0,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.4167,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.4167,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.55,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.55,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.6167,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.6167,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.75,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.75,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.85,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.85,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=0.9333,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=0.9333,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=1.1,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=1.1,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=1.7833,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=1.7833,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=2.0667,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=2.0667,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=2.2,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=2.2,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25},{t=2.5333,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=2.5333,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25}},
["spray_keyspray_reload"]={{t=0.4,id="rbxassetid://13158330555",vol=1,pitch=1.25},{t=0.4,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=0.85,id="rbxassetid://96253147006478",vol=0.625,pitch=0.9},{t=1.3,id="rbxassetid://84163808107137",vol=1,pitch=1},{t=1.3,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=1.6,id="rbxassetid://13158735106",vol=0.25,pitch=1.5}},
["spray_keyspray_reload_empty"]={{t=0.4,id="rbxassetid://13158330555",vol=1,pitch=1.25},{t=0.4,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=0.95,id="rbxassetid://96253147006478",vol=0.625,pitch=0.9},{t=1.5,id="rbxassetid://84163808107137",vol=1,pitch=1},{t=1.5,id="rbxassetid://110122962237431",vol=1,pitch=1.1,pitchRand=0.1},{t=1.75,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25},{t=1.75,id="rbxassetid://110122962237431",vol=1.25,pitch=1.5,pitchRand=0.25}},
["spray_keyspray_shoot1"]={{t=0,id="rbxassetid://100354903585817",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://90757583550672",vol=0.4,pitch=3,pitchRand=0.3},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1}},
["spray_keyspray_shoot_final"]={{t=0,id="rbxassetid://100354903585817",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://90757583550672",vol=0.4,pitch=3,pitchRand=0.3},{t=0,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://14241444681",vol=1,pitch=1,pitchRand=0.25}},
["spray_nailgun_shoot1"]={{t=0,id="rbxassetid://72698186314258",vol=0.875,pitch=1,pitchRand=0.2}},
["spray_nailgun_shoot_final"]={{t=0,id="rbxassetid://72698186314258",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1.5}},
["spray_pinespray_shoot1"]={{t=0,id="rbxassetid://100354903585817",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://127946504679537",vol=1.125,pitch=1,pitchRand=0.2}},
["spray_pinespray_shoot_final"]={{t=0,id="rbxassetid://100354903585817",vol=0.5,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://13158330479",vol=1,pitch=1.5},{t=0,id="rbxassetid://127946504679537",vol=1.125,pitch=1,pitchRand=0.2}},
["spray_spraybottle_equip"]={{t=0.15,id="rbxassetid://98906484629283",vol=1.5,pitch=1,pitchRand=0.2}},
["spray_spraybottle_reload"]="mute",
["spray_spraybottle_reload_empty"]="mute",
["spray_spraybottle_shoot1"]={{t=0,id="rbxassetid://100354903585817",vol=0.5,pitch=1.5,pitchRand=0.2},{t=0,id="rbxassetid://17812566584",vol=1,pitch=2,pitchRand=0.2},{t=0,id="rbxassetid://17812566721",vol=1,pitch=2,pitchRand=0.2}},
["uzi_demonuzi_shoot1"]={{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=1.25,pitch=0.75,pitchRand=0.5},{t=0,id="rbxassetid://108887853497578",vol=0.75,pitch=1.75,pitchRand=0.5}},
["uzi_duckyuzi_shoot1"]={{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=1.25,pitch=0.75,pitchRand=0.5},{t=0,ids={"rbxassetid://82734275723667","rbxassetid://94668708681028","rbxassetid://114970794949077"},vol=1,pitch=0.95,pitchRand=0.1}},
["uzi_electrouzi_reload"]={{t=0.4,id="rbxassetid://17803231630",vol=1,pitch=1.25},{t=1.5,id="rbxassetid://13158330666",vol=1,pitch=1.25},{t=1.9,id="rbxassetid://13158330666",vol=1,pitch=2},{t=1.9,id="rbxassetid://17803231954",vol=0.75,pitch=1.25}},
["uzi_electrouzi_shoot1"]={{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,id="rbxassetid://17803231833",vol=0.875,pitch=1,pitchRand=0.4}},
["uzi_keyzi_equip"]={{t=0,id="rbxassetid://13456860578",vol=1,pitch=2},{t=0,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=0.55,id="rbxassetid://13483008798",vol=1,pitch=2},{t=0.55,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1}},
["uzi_keyzi_inspect"]={{t=1.4,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.9,id="rbxassetid://13456860578",vol=1,pitch=2},{t=2.9,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=3.25,id="rbxassetid://13456860578",vol=1,pitch=2.5},{t=3.25,id="rbxassetid://100664516053133",vol=0.25,pitch=1.75},{t=3.75,id="rbxassetid://13483008798",vol=1,pitch=2},{t=3.75,id="rbxassetid://110122962237431",vol=1.25,pitch=1,pitchRand=0.1}},
["uzi_keyzi_reload"]={{t=0.35,id="rbxassetid://13483008798",vol=1.25,pitch=2.5},{t=0.35,id="rbxassetid://90757583550672",vol=0.625,pitch=1.25,pitchRand=0.25},{t=0.85,id="rbxassetid://13456860578",vol=0.25,pitch=2},{t=0.85,id="rbxassetid://100664516053133",vol=0.25,pitch=1.5},{t=1.1,id="rbxassetid://71387264231358",vol=1.25,pitch=1},{t=1.5,id="rbxassetid://14241444681",vol=1,pitch=1.125},{t=1.5,id="rbxassetid://110122962237431",vol=1.25,pitch=1.375,pitchRand=0.25}},
["uzi_keyzi_shoot1"]={{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=0.75,pitch=1.25,pitchRand=0.75},{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=0.75,pitch=2.5,pitchRand=1},{t=0,id="rbxassetid://90757583550672",vol=0.5,pitch=2.5,pitchRand=0.5},{t=0,id="rbxassetid://110122962237431",vol=1,pitch=1,pitchRand=0.1}},
["uzi_moneygun_equip"]={{t=0,id="rbxassetid://136485588193503",vol=0.5,pitch=1,pitchRand=0.1}},
["uzi_moneygun_inspect"]={{t=1.25,id="rbxassetid://13158735106",vol=0.25,pitch=1.5},{t=2.65,id="rbxassetid://13236026280",vol=0.5,pitch=1.5},{t=4.75,id="rbxassetid://13236026280",vol=0.5,pitch=1},{t=5.35,id="rbxassetid://13158735106",vol=0.2,pitch=1.25}},
["uzi_moneygun_reload"]={{t=0.1,id="rbxassetid://13236026280",vol=0.5,pitch=1.5},{t=0.35,id="rbxassetid://120574582651469",vol=0.5,pitch=1},{t=1.45,id="rbxassetid://76703369839400",vol=0.875,pitch=1},{t=1.95,id="rbxassetid://13236026280",vol=0.5,pitch=1}},
["uzi_moneygun_shoot1"]={{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=0.5,pitch=0.75,pitchRand=0.5},{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,ids={"rbxassetid://88544860864804","rbxassetid://129694620679651","rbxassetid://102804344908530"},vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://76983701785959",vol=1.5,pitch=1}},
["uzi_pineuzi_shoot1"]={{t=0,id="rbxassetid://16397424081",vol=0.2,pitch=4,pitchRand=0.5},{t=0,id="rbxassetid://16526184265",vol=0.5,pitch=2,pitchRand=0.5},{t=0,ids={"rbxassetid://16526185100","rbxassetid://16526184479","rbxassetid://16526184730"},vol=0.875,pitch=0.75,pitchRand=0.5},{t=0,id="rbxassetid://127946504679537",vol=1.125,pitch=1,pitchRand=0.2}},
["uzi_wateruzi_shoot1"]={{t=0,id="rbxassetid://16526185100",vol=0.875,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://17812566584",vol=1,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://17812566721",vol=1,pitch=1,pitchRand=0.2}},
["warhorn_airhorn_use"]={{t=0,id="rbxassetid://128459467144728",vol=1,pitch=1},{t=0,id="rbxassetid://94406584083681",vol=1,pitch=1}},
["warhorn_boneclawhorn_equip"]={{t=0,id="rbxassetid://90300689645572",vol=0.75,pitch=1,pitchRand=0.25}},
["warhorn_boneclawhorn_use"]={{t=0,id="rbxassetid://73325703605178",vol=0.5,pitch=1},{t=0,id="rbxassetid://94406584083681",vol=0.5,pitch=1},{t=0,id="rbxassetid://101461584188367",vol=1,pitch=1}},
["warhorn_lifeguardwhistle_equip"]={{t=0.7,id="rbxassetid://14427935597",vol=0.75,pitch=1.125},{t=1.2,id="rbxassetid://13160326139",vol=1,pitch=1.25}},
["warhorn_lifeguardwhistle_inspect"]={{t=3.7,id="rbxassetid://14427935597",vol=0.75,pitch=1.125},{t=4.2,id="rbxassetid://13160326139",vol=0.25,pitch=1.75},{t=4.55,id="rbxassetid://13160326139",vol=0.5,pitch=1.5},{t=7.25,id="rbxassetid://14427935597",vol=0.75,pitch=1.125},{t=7.75,id="rbxassetid://13160326139",vol=0.25,pitch=1.75}},
["warhorn_lifeguardwhistle_use"]={{t=0,id="rbxassetid://72342434543613",vol=1,pitch=1},{t=0,id="rbxassetid://94406584083681",vol=1,pitch=1},{t=0.07,id="rbxassetid://13158735106",vol=0.5,pitch=1.25}},
["warhorn_mammothhorn_use"]={{t=0,id="rbxassetid://116889597355364",vol=1,pitch=1}},
["warhorn_megaphone_use"]={{t=0,id="rbxassetid://73325703605178",vol=0.25,pitch=1},{t=0,id="rbxassetid://94406584083681",vol=0.25,pitch=1},{t=0,id="rbxassetid://106770345116398",vol=1.5,pitch=1}},
["warhorn_trumpet_use"]={{t=0,id="rbxassetid://112012319935983",vol=1,pitch=1}},
["warper_arcanewarper_equip"]={{t=0,id="rbxassetid://107539891279940",vol=0.75,pitch=1,pitchRand=0.1},{t=0,id="rbxassetid://114718006479081",vol=0.75,pitch=1,pitchRand=0.1}},
["warper_arcanewarper_shoot1"]={{t=0,id="rbxassetid://84239597144951",vol=0.75,pitch=1.5,pitchRand=0.5},{t=0,id="rbxassetid://99734844867178",vol=1.5,pitch=1.75,pitchRand=0.5}},
["warper_bubbler_shoot1"]={{t=0,id="rbxassetid://84239597144951",vol=0.75,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://99734844867178",vol=1.5,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://113753648748200",vol=1.125,pitch=1,pitchRand=0.1}},
["warper_electropunkwarper_shoot1"]={{t=0,id="rbxassetid://84239597144951",vol=0.375,pitch=1.25,pitchRand=0.25},{t=0,id="rbxassetid://99734844867178",vol=0.75,pitch=1.5,pitchRand=0.25},{t=0,id="rbxassetid://78079958008757",vol=1.25,pitch=1.75,pitchRand=0.25}},
["warper_hotelbell_equip"]="mute",
["warper_hotelbell_inspect"]={{t=1.1,id="rbxassetid://120936003285451",vol=0.5,pitch=1},{t=1.3,id="rbxassetid://120936003285451",vol=0.625,pitch=1.125}},
["warper_hotelbell_shoot1"]={{t=0,id="rbxassetid://120936003285451",vol=0.875,pitch=1,cam=0.25}},
["warpstone_teleportdisc_equip"]={{t=0,id="rbxassetid://13456860578",vol=1,pitch=2},{t=0.35,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=0.65,id="rbxassetid://13160326139",vol=0.75,pitch=1.5}},
["warpstone_teleportdisc_inspect"]={{t=2.6,id="rbxassetid://14427935597",vol=0.5,pitch=1.25},{t=3.18,id="rbxassetid://13160326139",vol=0.75,pitch=1.5}},
["warpstone_teleportdisc_throw_finish"]={{t=0,id="rbxassetid://92027252831890",vol=1,pitch=1.25,pitchRand=0.25}},
["warpstone_warpeye_equip"]={{t=0.25,id="rbxassetid://73717852775255",vol=1,pitch=1,pitchRand=0.2}},
["warpstone_warpeye_inspect"]={{t=0.2,id="rbxassetid://111876623538044",vol=1,pitch=1,pitchRand=0.1}},
["warpstone_warpeye_throw_finish"]={{t=0.175,id="rbxassetid://14522189766",vol=2,pitch=1,pitchRand=0.25},{t=0.175,id="rbxassetid://113757264480839",vol=1,pitch=1,pitchRand=0.25}},
["warpstone_warpstar_inspect"]="mute",
["wildcat_plasmawildcat_state1_shoot1"]={{t=0,ids={"rbxassetid://72815891526849","rbxassetid://134260292117186"},vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://101461115963186",vol=1,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://137470456653256",vol=1.2,pitch=1.1,pitchRand=0.1}},
["wildcat_plasmawildcat_state2_shoot1"]={{t=0,ids={"rbxassetid://72815891526849","rbxassetid://134260292117186"},vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://101461115963186",vol=1.2,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://137470456653256",vol=1.2,pitch=1.1,pitchRand=0.1}},
["wildcat_shadowwildcat_state1_equip"]={{t=0.3,id="rbxassetid://103973278699608",vol=1,pitch=1,pitchRand=0.1},{t=0.43,id="rbxassetid://103973278699608",vol=1,pitch=1.1,pitchRand=0.1}},
["wildcat_shadowwildcat_state1_inspect"]="mute",
["wildcat_shadowwildcat_state1_reload"]={{t=0,id="rbxassetid://96879246023969",vol=1.75,pitch=1,pitchRand=0.1}},
["wildcat_shadowwildcat_state1_shoot1"]={{t=0,ids={"rbxassetid://72815891526849","rbxassetid://134260292117186"},vol=0.75,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://101461115963186",vol=1.2,pitch=1,pitchRand=0.2},{t=0,id="rbxassetid://115140983811870",vol=1,pitch=1.375,pitchRand=0.25}},
["wildcat_shadowwildcat_state2_equip"]={{t=0.3,id="rbxassetid://103973278699608",vol=1,pitch=1,pitchRand=0.1}},
["wildcat_shadowwildcat_state2_inspect"]="mute",
["wildcat_shadowwildcat_state2_reload"]={{t=0,id="rbxassetid://96879246023969",vol=1.75,pitch=1,pitchRand=0.1},{t=1.2,id="rbxassetid://103973278699608",vol=1,pitch=1,pitchRand=0.1},{t=1.32,id="rbxassetid://103973278699608",vol=1,pitch=1.1,pitchRand=0.1}},
}
SC_soundSeq["assaultrifle_augmentedrifle_inspect"]=SC_soundSeq["assaultrifle_aug_inspect"]
SC_soundSeq["assaultrifle_augmentedrifle_reload"]=SC_soundSeq["assaultrifle_aug_reload"]
SC_soundSeq["assaultrifle_augmentedrifle_shoot1"]=SC_soundSeq["assaultrifle_aug_shoot1"]
SC_soundSeq["assaultrifle_drumgun_inspect"]=SC_soundSeq["assaultrifle_tommygun_inspect"]
SC_soundSeq["assaultrifle_drumgun_reload"]=SC_soundSeq["assaultrifle_tommygun_reload"]
SC_soundSeq["assaultrifle_drumgun_shoot1"]=SC_soundSeq["assaultrifle_tommygun_shoot1"]
SC_soundSeq["assaultrifle_gingerbreadaug_inspect"]=SC_soundSeq["assaultrifle_aug_inspect"]
SC_soundSeq["assaultrifle_gingerbreadaug_reload"]=SC_soundSeq["assaultrifle_aug_reload"]
SC_soundSeq["assaultrifle_gingerbreadaugmentedrifle_inspect"]=SC_soundSeq["assaultrifle_aug_inspect"]
SC_soundSeq["assaultrifle_gingerbreadaugmentedrifle_reload"]=SC_soundSeq["assaultrifle_aug_reload"]
SC_soundSeq["assaultrifle_gingerbreadaugmentedrifle_shoot1"]=SC_soundSeq["assaultrifle_gingerbreadaug_shoot1"]
SC_soundSeq["assaultrifle_tommygun_inspect_empty"]=SC_soundSeq["assaultrifle_tommygun_inspect"]
SC_soundSeq["burstrifle_bullpupburst_inspect"]=SC_soundSeq["burstrifle_famas_inspect"]
SC_soundSeq["burstrifle_bullpupburst_reload"]=SC_soundSeq["burstrifle_famas_reload"]
SC_soundSeq["burstrifle_bullpupburst_shoot1"]=SC_soundSeq["burstrifle_famas_shoot1"]
SC_soundSeq["burstrifle_keystrifle_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["burstrifle_sandbullpupburst_inspect"]=SC_soundSeq["burstrifle_sandfamas_inspect"]
SC_soundSeq["burstrifle_sandbullpupburst_reload"]=SC_soundSeq["burstrifle_sandfamas_reload"]
SC_soundSeq["burstrifle_sandbullpupburst_shoot1"]=SC_soundSeq["burstrifle_sandfamas_shoot1"]
SC_soundSeq["chainsaw_handsaws_attack2"]=SC_soundSeq["chainsaw_handsaws_attack1"]
SC_soundSeq["chainsaw_megadrill_attack2"]=SC_soundSeq["chainsaw_megadrill_attack1"]
SC_soundSeq["crossbow_spidercrossbow_reload"]=SC_soundSeq["crossbow_harpooncrossbow_reload"]
SC_soundSeq["daggers_keynais_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["daggers_toaster_reload"]=SC_soundSeq["daggers_toaster_equip"]
SC_soundSeq["distortion_bubbledistortion_inspect"]=SC_soundSeq["distortion_inspect2"]
SC_soundSeq["distortion_electropunkdistortion_inspect"]=SC_soundSeq["distortion_inspect2"]
SC_soundSeq["distortion_magmadistortion_inspect"]=SC_soundSeq["distortion_inspect2"]
SC_soundSeq["distortion_plasmadistortion_inspect"]=SC_soundSeq["distortion_inspect2"]
SC_soundSeq["energyrifle_enerkeyrifle_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["energyrifle_voidrifle_equip"]=SC_soundSeq["energypistols_voidpistols_equip"]
SC_soundSeq["fists_crabclaws_attack2"]=SC_soundSeq["fists_crabclaws_attack1"]
SC_soundSeq["fists_fistsofhurt_attack2"]=SC_soundSeq["fists_fistsofhurt_attack1"]
SC_soundSeq["fists_toaster_equip"]=SC_soundSeq["daggers_toaster_equip"]
SC_soundSeq["fists_toaster_inspect"]=SC_soundSeq["daggers_toaster_inspect_empty"]
SC_soundSeq["flamethrower_keythrower_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["flaregun_bananaflare_equip_empty"]=SC_soundSeq["flaregun_bananaflare_equip"]
SC_soundSeq["flaregun_bananaflare_inspect_empty"]=SC_soundSeq["flaregun_bananaflare_inspect"]
SC_soundSeq["flaregun_pocketvolcano_equip_empty"]=SC_soundSeq["flaregun_pocketvolcano_equip"]
SC_soundSeq["flaregun_pocketvolcano_idle_empty"]=SC_soundSeq["flaregun_pocketvolcano_idle"]
SC_soundSeq["flaregun_pocketvolcano_inspect_empty"]=SC_soundSeq["flaregun_pocketvolcano_inspect"]
SC_soundSeq["flashbang_camera_lob_start"]=SC_soundSeq["flashbang_camera_throw_start"]
SC_soundSeq["flashbang_discoball_lob_start"]=SC_soundSeq["flashbang_discoball_throw_start"]
SC_soundSeq["flashbang_shiningstar_lob_start"]=SC_soundSeq["flashbang_shiningstar_throw_start"]
SC_soundSeq["flashbang_skullbang_lob_start"]=SC_soundSeq["flashbang_skullbang_throw_start"]
SC_soundSeq["flashbang_sol_lob_start"]=SC_soundSeq["flashbang_sol_throw_start"]
SC_soundSeq["grenade_archmolotov_equip"]=SC_soundSeq["molotov_archmolotov_equip"]
SC_soundSeq["grenade_archmolotov_idle"]=SC_soundSeq["molotov_archmolotov_idle"]
SC_soundSeq["grenade_archmolotov_inspect"]=SC_soundSeq["molotov_archmolotov_inspect"]
SC_soundSeq["grenade_balance_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_balance_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_batnade_equip"]=SC_soundSeq["knife_karambat_equip"]
SC_soundSeq["grenade_beachball_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_beachball_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_camera_lob_start_pinpull"]=SC_soundSeq["flashbang_camera_throw_start"]
SC_soundSeq["grenade_camera_throw_start_pinpull"]=SC_soundSeq["flashbang_camera_throw_start"]
SC_soundSeq["grenade_campfirestick_equip"]=SC_soundSeq["crossbow_campfirecrossbow_equip"]
SC_soundSeq["grenade_coffee_idle"]=SC_soundSeq["grenade_idle"]
SC_soundSeq["grenade_coffee_inspect"]=SC_soundSeq["molotov_coffee_inspect"]
SC_soundSeq["grenade_cuddlebomb_lob_start"]=SC_soundSeq["grenade_cuddlebomb_throw_start"]
SC_soundSeq["grenade_cuddlebomb_lob_start_pinpull"]=SC_soundSeq["grenade_cuddlebomb_throw_start"]
SC_soundSeq["grenade_cuddlebomb_throw_start_pinpull"]=SC_soundSeq["grenade_cuddlebomb_throw_start"]
SC_soundSeq["grenade_discoball_lob_start_pinpull"]=SC_soundSeq["flashbang_discoball_throw_start"]
SC_soundSeq["grenade_discoball_throw_start_pinpull"]=SC_soundSeq["flashbang_discoball_throw_start"]
SC_soundSeq["grenade_dynamite_lob_start"]=SC_soundSeq["grenade_dynamite_throw_start"]
SC_soundSeq["grenade_dynamite_lob_start_pinpull"]=SC_soundSeq["grenade_dynamite_throw_start"]
SC_soundSeq["grenade_dynamite_throw_start_pinpull"]=SC_soundSeq["grenade_dynamite_throw_start"]
SC_soundSeq["grenade_emojicloud_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_emojicloud_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_eyeball_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_eyeball_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_fizzbomb_lob_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["grenade_fizzbomb_lob_idle"]=SC_soundSeq["grenade_fizzbomb_throw_idle"]
SC_soundSeq["grenade_fizzbomb_lob_start_pinpull"]=SC_soundSeq["grenade_fizzbomb_throw_start"]
SC_soundSeq["grenade_fizzbomb_throw_start_pinpull"]=SC_soundSeq["grenade_fizzbomb_throw_start"]
SC_soundSeq["grenade_hotcoals_idle"]=SC_soundSeq["molotov_hotcoals_idle"]
SC_soundSeq["grenade_hotcoals_lob_finish"]=SC_soundSeq["molotov_hotcoals_lob_finish"]
SC_soundSeq["grenade_hotcoals_throw_finish"]=SC_soundSeq["molotov_hotcoals_throw_finish"]
SC_soundSeq["grenade_hourglass_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_hourglass_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_jinglegrenade_lob_start"]=SC_soundSeq["grenade_jinglegrenade_throw_start"]
SC_soundSeq["grenade_jinglegrenade_lob_start_pinpull"]=SC_soundSeq["grenade_jinglegrenade_throw_start"]
SC_soundSeq["grenade_jinglegrenade_throw_start_pinpull"]=SC_soundSeq["grenade_jinglegrenade_throw_start"]
SC_soundSeq["grenade_keynade_lob_finish"]=SC_soundSeq["grenade_keynade_throw_finish"]
SC_soundSeq["grenade_keynade_lob_start_pinpull"]=SC_soundSeq["grenade_keynade_throw_start_pinpull"]
SC_soundSeq["grenade_lavalamp_idle"]=SC_soundSeq["molotov_lavalamp_idle"]
SC_soundSeq["grenade_pixelflashbang_lob_start_pinpull"]=SC_soundSeq["grenade_pixelgrenade_throw_start_pinpull"]
SC_soundSeq["grenade_pixelflashbang_throw_start_pinpull"]=SC_soundSeq["grenade_pixelgrenade_throw_start_pinpull"]
SC_soundSeq["grenade_pixelgrenade_lob_start_pinpull"]=SC_soundSeq["grenade_pixelgrenade_throw_start_pinpull"]
SC_soundSeq["grenade_pizzabox_inspect"]=SC_soundSeq["satchel_pizzabox_inspect"]
SC_soundSeq["grenade_pizzabox_lob_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["grenade_shiningstar_lob_start_pinpull"]=SC_soundSeq["flashbang_shiningstar_throw_start"]
SC_soundSeq["grenade_shiningstar_throw_start_pinpull"]=SC_soundSeq["flashbang_shiningstar_throw_start"]
SC_soundSeq["grenade_shipinabottle_inspect"]=SC_soundSeq["molotov_shipinabottle_inspect"]
SC_soundSeq["grenade_skullbang_lob_start_pinpull"]=SC_soundSeq["flashbang_skullbang_throw_start"]
SC_soundSeq["grenade_skullbang_throw_start_pinpull"]=SC_soundSeq["flashbang_skullbang_throw_start"]
SC_soundSeq["grenade_snowglobe_lob_start_pinpull"]=SC_soundSeq["grenade_lob_start"]
SC_soundSeq["grenade_snowglobe_throw_start_pinpull"]=SC_soundSeq["grenade_throw_start"]
SC_soundSeq["grenade_sol_lob_start_pinpull"]=SC_soundSeq["flashbang_sol_throw_start"]
SC_soundSeq["grenade_sol_throw_start_pinpull"]=SC_soundSeq["flashbang_sol_throw_start"]
SC_soundSeq["grenade_teleportdisc_equip"]=SC_soundSeq["warpstone_teleportdisc_equip"]
SC_soundSeq["grenade_teleportdisc_inspect"]=SC_soundSeq["warpstone_teleportdisc_inspect"]
SC_soundSeq["grenade_teleportdisc_lob_finish"]=SC_soundSeq["warpstone_teleportdisc_throw_finish"]
SC_soundSeq["grenade_teleportdisc_throw_finish"]=SC_soundSeq["warpstone_teleportdisc_throw_finish"]
SC_soundSeq["grenade_warpeye_equip"]=SC_soundSeq["warpstone_warpeye_equip"]
SC_soundSeq["grenade_warpeye_inspect"]=SC_soundSeq["warpstone_warpeye_inspect"]
SC_soundSeq["grenade_warpeye_lob_finish"]=SC_soundSeq["warpstone_warpeye_throw_finish"]
SC_soundSeq["grenade_warpeye_throw_finish"]=SC_soundSeq["warpstone_warpeye_throw_finish"]
SC_soundSeq["grenade_warpstar_inspect"]=SC_soundSeq["warpstone_warpstar_inspect"]
SC_soundSeq["grenade_warpstar_lob_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["grenade_waterballoon_lob_start"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_waterballoon_lob_start_pinpull"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_waterballoon_throw_start_pinpull"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_whoopeecushion_lob_start"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_whoopeecushion_lob_start_pinpull"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_whoopeecushion_throw_start"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["grenade_whoopeecushion_throw_start_pinpull"]=SC_soundSeq["grenade_waterballoon_throw_start"]
SC_soundSeq["gunblade_batblade_attack_blade_onhit2"]=SC_soundSeq["gunblade_batblade_attack_blade_onhit"]
SC_soundSeq["gunblade_batblade_equip"]=SC_soundSeq["knife_karambat_equip"]
SC_soundSeq["gunblade_crudegunblade_attack_blade_onhit2"]=SC_soundSeq["gunblade_crudegunblade_attack_blade_onhit"]
SC_soundSeq["gunblade_hypergunblade_attack_blade_onhit2"]=SC_soundSeq["gunblade_hypergunblade_attack_blade_onhit"]
SC_soundSeq["gunblade_keyblade_attack_blade_onhit2"]=SC_soundSeq["gunblade_keyblade_attack_blade_onhit"]
SC_soundSeq["gunblade_keyblade_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["gunblade_keyblade_equip_blade"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["gunblade_keyblade_to_gun"]=SC_soundSeq["gunblade_keyblade_to_blade"]
SC_soundSeq["gunblade_keyblade_to_gun2"]=SC_soundSeq["gunblade_keyblade_to_blade"]
SC_soundSeq["handgun_handgun_reload_empty"]=SC_soundSeq["handgun_handgun_reload"]
SC_soundSeq["handgun_handgun_shoot_final"]=SC_soundSeq["handgun_handgun_shoot1"]
SC_soundSeq["knife_armature001_attack1"]=SC_soundSeq["knife_balisong_attack1"]
SC_soundSeq["knife_armature001_attack2"]=SC_soundSeq["knife_balisong_attack2"]
SC_soundSeq["knife_armature001_equip"]=SC_soundSeq["knife_balisong_equip"]
SC_soundSeq["knife_armature001_heavyattack1"]=SC_soundSeq["knife_balisong_heavyattack1"]
SC_soundSeq["knife_armature001_inspect"]=SC_soundSeq["knife_balisong_inspect"]
SC_soundSeq["knife_armature001_inspect_rare"]=SC_soundSeq["knife_balisong_inspect"]
SC_soundSeq["knife_balisong_inspect_rare"]=SC_soundSeq["knife_balisong_inspect"]
SC_soundSeq["knife_caladbolg_inspect_rare"]=SC_soundSeq["knife_caladbolg_inspect"]
SC_soundSeq["knife_candycane_equip"]=SC_soundSeq["knife_karambit_equip"]
SC_soundSeq["knife_candycane_inspect"]=SC_soundSeq["knife_karambit_inspect"]
SC_soundSeq["knife_candycane_inspect_rare"]=SC_soundSeq["knife_karambit_inspect"]
SC_soundSeq["knife_karambat_inspect"]=SC_soundSeq["knife_karambit_inspect"]
SC_soundSeq["knife_karambat_inspect_rare"]=SC_soundSeq["knife_karambit_inspect_rare"]
SC_soundSeq["knife_karambit_inspect_rare"]=SC_soundSeq["knife_karambit_inspect"]
SC_soundSeq["knife_keylisong_inspect_rare"]=SC_soundSeq["knife_balisong_inspect_rare"]
SC_soundSeq["knife_keyrambit_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["knife_keyrambit_inspect"]=SC_soundSeq["knife_karambit_inspect"]
SC_soundSeq["knife_keyrambit_inspect_rare"]=SC_soundSeq["knife_karambit_inspect_rare"]
SC_soundSeq["knife_machete_inspect_rare"]=SC_soundSeq["knife_machete_inspect"]
SC_soundSeq["knife_pencil_inspect_rare"]=SC_soundSeq["knife_pencil_inspect"]
SC_soundSeq["molotov_campfirestick_equip"]=SC_soundSeq["crossbow_campfirecrossbow_equip"]
SC_soundSeq["molotov_coffee_idle"]=SC_soundSeq["grenade_idle"]
SC_soundSeq["paintballgun_braingun_shoot1"]=SC_soundSeq["paintballgun_slimegun_shoot1"]
SC_soundSeq["revolver_boneclawrevolver_quickshot"]=SC_soundSeq["revolver_boneclawrevolver_shoot1"]
SC_soundSeq["revolver_deserteagle_inspect"]=SC_soundSeq["handgun_inspect"]
SC_soundSeq["revolver_deserteagle_quickshot"]=SC_soundSeq["revolver_deserteagle_shoot1"]
SC_soundSeq["revolver_keyvolver_equip_empty"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["revolver_keyvolver_inspect_empty"]=SC_soundSeq["revolver_keyvolver_inspect"]
SC_soundSeq["revolver_keyvolver_quickshot"]=SC_soundSeq["revolver_keyvolver_shoot1"]
SC_soundSeq["revolver_peppergun_inspect_empty"]=SC_soundSeq["revolver_peppergun_inspect"]
SC_soundSeq["revolver_peppergun_quickshot"]=SC_soundSeq["revolver_peppergun_shoot1"]
SC_soundSeq["revolver_peppermintsheriff_quickshot"]=SC_soundSeq["revolver_peppermintsheriff_shoot1"]
SC_soundSeq["revolver_sheriff_quickshot"]=SC_soundSeq["revolver_sheriff_shoot1"]
SC_soundSeq["rpg_rocketlauncher_inspect_rare"]=SC_soundSeq["rpg_rocketlauncher_inspect"]
SC_soundSeq["rpg_rpkey_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["satchel_pizzabox_lob_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["satchel_pizzabox_throw_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["satchel_suspiciousgift_equip"]=SC_soundSeq["freezeray_wrappedfreezeray_equip"]
SC_soundSeq["scythe_keythe_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["shorty_bubbleshorty_inspect_rare"]=SC_soundSeq["shorty_bubbleshorty_inspect"]
SC_soundSeq["shorty_cannonshorty_reload"]=SC_soundSeq["shorty_reload2"]
SC_soundSeq["shorty_cannonshorty_reload_empty"]=SC_soundSeq["shorty_reload2_empty"]
SC_soundSeq["shorty_wrappedshorty_equip"]=SC_soundSeq["freezeray_wrappedfreezeray_equip"]
SC_soundSeq["shotgun_sharkshotgun_inspect_rare"]=SC_soundSeq["shotgun_sharkshotgun_inspect"]
SC_soundSeq["shotgun_shotkey_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["shotgun_shotkey_inspect_rare"]=SC_soundSeq["shotgun_shotkey_inspect"]
SC_soundSeq["shotgun_shotkey_reload_finish"]=SC_soundSeq["shotgun_shotkey_reload_segment"]
SC_soundSeq["shotgun_wrappedshotgun_equip"]=SC_soundSeq["freezeray_wrappedfreezeray_equip"]
SC_soundSeq["slingshot_keyshot_equip"]=SC_soundSeq["assaultrifle_akey47_equip"]
SC_soundSeq["slingshot_slingshotula_equip"]=SC_soundSeq["knife_karambat_equip"]
SC_soundSeq["sniper_campfiresniper_equip"]=SC_soundSeq["crossbow_campfirecrossbow_equip"]
SC_soundSeq["spear_thunderpike_attack2"]=SC_soundSeq["spear_thunderpike_attack1"]
SC_soundSeq["spray_campfirespray_equip"]=SC_soundSeq["crossbow_campfirecrossbow_equip"]
SC_soundSeq["spray_campfirespray_shoot_final"]=SC_soundSeq["spray_campfirespray_shoot1"]
SC_soundSeq["spray_spraybottle_shoot_final"]=SC_soundSeq["spray_spraybottle_shoot1"]
SC_soundSeq["warpstone_teleportdisc_lob_finish"]=SC_soundSeq["warpstone_teleportdisc_throw_finish"]
SC_soundSeq["warpstone_warpeye_lob_finish"]=SC_soundSeq["warpstone_warpeye_throw_finish"]
SC_soundSeq["warpstone_warpstar_lob_finish"]=SC_soundSeq["grenade_cuddlebomb_lob_finish"]
SC_soundSeq["wildcat_shadowwildcat_state2_shoot1"]=SC_soundSeq["wildcat_shadowwildcat_state1_shoot1"]
do
local SC_skinShorts = {
["Armature.001"]={"balisong","armature001"},
["Augmented Rifle"]={"aug","augmentedrifle"},
["Brain Gun"]={"slimegun","braingun"},
["Bullpup Burst"]={"famas","bullpupburst"},
["Bullpup Rifle"]={"famas"},
["Candy Cane"]={"karambit","candycane"},
["Drum Gun"]={"tommygun","drumgun"},
["Festive Buzzsaw"]={"buzzsaw","festivebuzzsaw"},
["Gingerbread Augmented Rifle"]={"gingerbreadaug","gingerbreadaugmentedrifle"},
["Karambat"]={"karambat","karambit"},
["Keylisong"]={"keylisong","balisong"},
["Keyrambit"]={"keyrambit","karambit"},
["Pixel Flashbang"]={"pixelgrenade","pixelflashbang"},
["Sand Bullpup Burst"]={"famas","sandfamas","sandbullpupburst"},
["Sand Bullpup Rifle"]={"sandfamas"},
["Spider Crossbow"]={"harpooncrossbow","spidercrossbow"},
["Tommy Gun"]={"tommygun"},
}
for k2, v2 in pairs(b) do
local pfx, mid, sfx = k2:match("^([^_]+)_([^_]+)_(.+)$")
if pfx and mid and sfx then
if mid == "augmentedrifle" and not b[pfx .. "_aug_" .. sfx] then b[pfx .. "_aug_" .. sfx] = v2 end
if mid == "gingerbreadaugmentedrifle" and not b[pfx .. "_gingerbreadaug_" .. sfx] then b[pfx .. "_gingerbreadaug_" .. sfx] = v2 end
if mid == "tommygun" and not b[pfx .. "_drumgun_" .. sfx] then b[pfx .. "_drumgun_" .. sfx] = v2 end
if mid == "famas" and not b[pfx .. "_bullpupburst_" .. sfx] then b[pfx .. "_bullpupburst_" .. sfx] = v2 end
if mid == "sandfamas" and not b[pfx .. "_sandbullpupburst_" .. sfx] then b[pfx .. "_sandbullpupburst_" .. sfx] = v2 end
end
end
SC_getSkinShorts = function(co)
return SC_skinShorts[co] or {fb(co)}
end
end
-- Play the sequence for `name` at play-speed `spd`, tied to the lifetime of replacement track `hd`.
local SC_seqCDLast = {}
local function SC_playSoundSeq(name, spd, hd, hr, iv, histEntry)
local seq = SC_soundSeq[name]
if seq == "mute" then if histEntry then histEntry.muteAllBase = true end return true end
if not seq or #seq == 0 then return false end
if histEntry then histEntry.muteAllBase = true end
local cd = SC_soundSeqCD and SC_soundSeqCD[name]
if cd then
local nowt = tick()
if nowt - (SC_seqCDLast[name] or 0) < cd then return true end
SC_seqCDLast[name] = nowt
end
if not spd or spd <= 0 then spd = 1 end
local parent = dl() or workspace.CurrentCamera or workspace
-- Immediately mute base sounds of THIS animation that already spawned on frame 0 before AnimationPlayed
if parent then
local bname = histEntry and histEntry.key
local set = bname and SC_baseAnimSounds and SC_baseAnimSounds[bname]
local keepUniversal = name:find("equip", 1, true) or name:find("inspect", 1, true)
for _, ch in ipairs(parent:GetChildren()) do
if ch:IsA("Sound") and not ch:GetAttribute("SC_Extra") and ch.TimePosition < 0.15 then
local sid = ch.SoundId
if not (keepUniversal and SC_universalClick and SC_universalClick[sid]) then
if not set or set[sid] then
ch.Volume = 0
pcall(function() ch:Stop() end)
end
end
end
end
end
local seqSounds = {}
local stopped = false
local function stopSeqSounds()
if stopped then return end
stopped = true
-- native one-shots always ring out to their natural end even if the animation was
-- stopped/replayed; only Looped sounds are tied to the animation's lifetime.
for _, s in ipairs(seqSounds) do
if s.Looped and not s:GetAttribute("SC_KeepSeq") then pcall(function() s:Stop() s:Destroy() end) end
end
end
if hd then hd.Stopped:Once(stopSeqSounds) end
task.spawn(function()
local cycle = SC_soundSeqLoop and SC_soundSeqLoop[name] or nil
while not stopped do
local elapsed = 0
for _, ev in ipairs(seq) do
local wait_for = (ev.t - elapsed) / spd
if wait_for > 0 then task.wait(wait_for) end
elapsed = ev.t
-- abort if the replacement animation was cancelled (matches the game's _AnimationWait hash check)
if stopped or not hd or not hd.IsPlaying then
stopSeqSounds()
return
end
local c = Instance.new("Sound")
c.SoundId = ev.ids and ev.ids[math.random(#ev.ids)] or ev.id
c.Volume = (ev.vol or 1) + (ev.volRand and (math.random() * ev.volRand) or 0)
local pitch = (ev.pitch or 1) + (ev.pitchRand and (math.random() * ev.pitchRand) or 0)
if ev.pitchSpd then pitch = pitch + ev.pitchSpd * spd end
if ev.cam then
local cam = workspace.CurrentCamera
if cam then
local okA, ang = pcall(function() return (cam.CFrame:ToEulerAnglesYXZ()) end)
if okA and ang then pitch = pitch + ev.cam * math.clamp(ang / 1.3962634015954636, -1, 1) end
end
end
c.PlaybackSpeed = pitch
if ev.looped then c.Looped = true end
if ev.shift then local ps = Instance.new("PitchShiftSoundEffect") ps.Octave = ev.shift ps.Parent = c end
c:SetAttribute("SC_Extra", true)
SC_applySoundGroup(c)
if ev.keep then c:SetAttribute("SC_KeepSeq", true) end
c.Parent = parent
seqSounds[#seqSounds + 1] = c
pcall(function() c:Play() end)
SC_Debris:AddItem(c, ev.dur and math.max(ev.dur / spd, 0.1) or 15)
end
if not cycle then break end
local tail = (cycle - elapsed) / spd
if tail > 0 then task.wait(tail) end
if stopped or not hd or not hd.IsPlaying then
stopSeqSounds()
return
end
end
end)
return true
end
local dz = {}
local SC_vmAnimators = {}
SC_syncFromAnimators = function(soundId)
for wName, info in pairs(SC_vmAnimators) do
local be2 = info.be
local ew2 = info.ew
if be2 and be2.Parent and ew2 and ew2.Parent then
local ok, tracks = pcall(function() return be2:GetPlayingAnimationTracks() end)
if ok and tracks then
for _, tr in ipairs(tracks) do
if tr and tr.IsPlaying and not info.isRep[tr] and not info.rep[tr] then
pcall(info.hv, tr)
end
end
end
end
end
end
local function dt(ew, iv)
if dz[ew] then return end
dz[ew] = true
local fs = ap[iv]
if not fs then return end
local be
pcall(function()
local ax = ew:WaitForChild("AnimationController", 5)
if ax then be = ax:WaitForChild("Animator", 5) end
end)
if not be then return end
local isReplacementTrack = setmetatable({}, {__mode = "k"})
local replacementTracks = {}
local mutedTracks = {}
local function SC_unmute(hr)
local m = mutedTracks[hr]
if m then
mutedTracks[hr] = nil
pcall(function() hr:AdjustWeight(1) end)
if type(m) == "table" and m.p then pcall(function() hr.Priority = m.p end) end
end
end
local function SC_mute(hr)
if not mutedTracks[hr] then
mutedTracks[hr] = { p = hr.Priority }
end
pcall(function() hr:AdjustWeight(0.001) end)
pcall(function() hr.Priority = Enum.AnimationPriority.Core end)
end
local df = fs .. "_"
local orphanTracks = {}
local SC_sawActionFlag = false
local function SC_stopOrphans(pred)
for idx = #orphanTracks, 1, -1 do
local o = orphanTracks[idx]
if pred(o) then
pcall(function() o.hd:Stop(0.1) end)
table.remove(orphanTracks, idx)
end
end
end
local SC_POOF = {
["wildcat_shadowwildcat_state1_equip"] = {{t = 0.3, st = 1, at = true}, {t = 0.43, st = 2, at = true}},
["wildcat_shadowwildcat_state1_reload"] = {{t = 0, st = 1}},
["wildcat_shadowwildcat_state2_reload"] = {{t = 0, st = 2}, {t = 1.2, st = 1, at = true}, {t = 1.32, st = 2, at = true}},
}
local function SC_emitPoof(stateNo, attach)
local misc
pcall(function() misc = k.PlayerScripts:FindFirstChild("Assets"):FindFirstChild("Misc") end)
local tpl = misc and misc:FindFirstChild("ShadowPoofEffect")
local att = tpl and tpl:FindFirstChild("Attachment")
if not att then return end
local part
if stateNo == 1 then
local body = ew:FindFirstChild("Body", true)
part = body and body:FindFirstChild("BodyPrimary", true)
else
local rw = ew:FindFirstChild("ReloadWildcat", true)
part = rw and rw:FindFirstChild("ReloadWildcatPrimary", true)
end
if not part then return end
local clone = att:Clone()
if attach then
clone.Parent = part
else
local hrp = ew:FindFirstChild("HumanoidRootPart", true)
if not hrp then return end
clone.Parent = hrp
clone.WorldCFrame = part.CFrame * att.CFrame
end
SC_Debris:AddItem(clone, 5)
for _, v in ipairs(clone:GetDescendants()) do
if v:IsA("ParticleEmitter") then
local cnt = v:GetAttribute("EmitCount") or 0
local dl2 = v:GetAttribute("EmitDelay") or 0
local dur = v:GetAttribute("EmitDuration") or 0
if dl2 > 0 then task.delay(dl2, function() pcall(v.Emit, v, cnt) end) else task.spawn(function() pcall(v.Emit, v, cnt) end) end
if dur > 0 then task.defer(function() v.Enabled = true task.wait(dur) if v.Parent then v.Enabled = false end end) end
end
end
end
local function hv(hr)
if not hr or isReplacementTrack[hr] or not hr.Animation then return end
local bb = hr.Animation.AnimationId
local bc = (a[fs] and a[fs][bb]) or (a["grenade"] and a["grenade"][bb]) or (a["general"] and a["general"][bb])
if not bc then return end
-- amenity: base daggers uses one asset for both equip and reload; bucket resolves to equip. after any
-- action has been played on this viewmodel, a later "equip" hit is really the reload animation.
if fs == "daggers" and bc == "daggers_equip" and SC_sawActionFlag then bc = "daggers_reload" end
if fs == "daggers" and bc ~= "daggers_equip" and bc ~= "daggers_idle" and bc ~= "daggers_sprint" then SC_sawActionFlag = true end
local histEntry = SC_noteAnim(iv, bc, hr)
local bpfx = bc:match("^([^_]+)_")
if not bpfx then return end
-- ammo-empty tracker (animation-observed): final shot -> empty; reload track end -> loaded
if bc:find("shoot_final", 1, true) or bc:find("final", 1, true) and (bc:find("shoot", 1, true) or bc:find("quickshot", 1, true) or bc:find("throw", 1, true)) then
SC_ammoEmpty[iv] = true
elseif bc:find("reload", 1, true) then
hr.Stopped:Once(function() SC_ammoEmpty[iv] = false end)
end
local co = ai.ActiveSkins[iv]
if not co or co == "Default" then
	SC_unmute(hr)
	if replacementTracks[hr] then
		pcall(function() replacementTracks[hr]:Stop(0.1) end)
		replacementTracks[hr] = nil
		pcall(function() hr:AdjustWeight(1) end)
	end
	return
end
local bd = bc:sub(#bpfx + 2)
local gz, skinAnimName, emptyUsed
-- (2026 patch) authoritative per-role resolution from the skin's real viewmodel definition
local roleKey = co .. "|" .. bc
local nativeAnim = SC_roleAnim and SC_roleAnim[roleKey]
if SC_ammoEmpty[iv] then
local evs = SC_emptyVariants and SC_emptyVariants[co]
if evs then
local suffix = nil
for _, sfx in ipairs({"equip", "idle", "sprint", "inspect"}) do
if bd == sfx or bd:sub(-(#sfx + 1)) == "_" .. sfx then suffix = sfx break end
end
local va = suffix and evs[suffix]
if va and b[va] then skinAnimName = va gz = b[va] emptyUsed = true end
end
end
if not gz and nativeAnim and b[nativeAnim] then
skinAnimName = nativeAnim
gz = b[nativeAnim]
end
if not gz then
for _, fa in ipairs(SC_getSkinShorts(co)) do
	local ha = bpfx .. "_" .. fa .. "_" .. bd
	local haAlt = df .. fa .. "_" .. bd
	if b[ha] then gz = b[ha]; skinAnimName = ha; break
	elseif b[haAlt] then gz = b[haAlt]; skinAnimName = haAlt; break end
end
end
if not gz then
	-- the skin's viewmodel has no animation for this role: the game plays nothing here, so hide the base track
	if agm[co] and agm[co][bc] then
		if replacementTracks[hr] then
			pcall(function() replacementTracks[hr]:Stop(0.1) end)
			replacementTracks[hr] = nil
		end
		SC_mute(hr)
		hr.Stopped:Once(function() mutedTracks[hr] = nil end)
	else
		SC_unmute(hr)
	end
	return
end
-- stop leftover skin tracks that outlived a shorter base animation
SC_stopOrphans(function(o) return o.name == skinAnimName end)
if (SC_overridePrev and SC_overridePrev[co]) or bd:find("inspect", 1, true) then
SC_stopOrphans(function(o) return not (o.bd:match("_idle$") or o.bd:match("_sprint$") or o.bd == "idle" or o.bd == "sprint") end)
end
local function playSeq(playSpeed, bindTrack)
if emptyUsed then
local es = SC_emptySeq and SC_emptySeq[roleKey]
if es == "same" then return end
if es then SC_playSoundSeq(es, playSpeed, bindTrack, hr, iv, histEntry) return end
end
local byRole = SC_seqByRole and SC_seqByRole[roleKey]
if byRole == "mute" then
if histEntry then histEntry.muteAllBase = true end
return
elseif byRole then
SC_playSoundSeq(byRole, playSpeed, bindTrack, hr, iv, histEntry)
return
elseif nativeAnim then
-- native animation known and its callback is identical to base: base sounds already correct
return
end
if SC_playSoundSeq(skinAnimName, playSpeed, bindTrack, hr, iv, histEntry) then return end
for _, fa in ipairs(SC_getSkinShorts(co)) do
	if SC_playSoundSeq(bpfx .. "_" .. fa .. "_" .. bd, playSpeed, bindTrack, hr, iv, histEntry) then break end
end
end
if gz == bb then
	SC_unmute(hr)
	playSeq(hr.Speed, hr)
	return
end

if replacementTracks[hr] then
	pcall(function() replacementTracks[hr]:Stop(0.05) end)
	replacementTracks[hr] = nil
end

local timePos = hr.TimePosition
local baseSpeed = SC_bakedSpeed(bc)
local skinSpeed = SC_bakedSpeed(skinAnimName)
if skinSpeed == 1 then
	for _, fa in ipairs(SC_getSkinShorts(co)) do
		local s2 = SC_bakedSpeed(bpfx .. "_" .. fa .. "_" .. bd)
		if s2 ~= 1 then skinSpeed = s2; break end
	end
end
local speed = hr.Speed
if baseSpeed > 0 then speed = speed * (skinSpeed / baseSpeed) end
local isLooped = hr.Looped
local gy = Instance.new("Animation")
gy.AnimationId = gz
local hd = be:LoadAnimation(gy)
isReplacementTrack[hd] = true
hd.Looped = isLooped
local baseOrigPrio = hr.Priority
local function SC_syncPriority()
if hd.Priority == Enum.AnimationPriority.Core and baseOrigPrio ~= Enum.AnimationPriority.Core then
hd.Priority = baseOrigPrio
end
end
SC_syncPriority()
task.delay(0.25, function() if replacementTracks[hr] == hd then SC_syncPriority() end end)
local fadeIn = 0.1
if bd == "idle" or bd:sub(-5) == "_idle" or bd:find("_loop", 1, true) or bd:find("charge_loop", 1, true) then
fadeIn = 0
elseif bd:find("inspect", 1, true) then
fadeIn = 0.2
elseif bd:find("shoot", 1, true) or bd:find("attack", 1, true) or bd:find("quickshot", 1, true) or bd:find("charge_release", 1, true) or bd:find("throw", 1, true) or bd:find("lob", 1, true) then
fadeIn = 0.03
end
replacementTracks[hr] = hd
hd:Play(fadeIn, nil, speed)
SC_mute(hr)
pcall(function()
if hd.Length > 0 then hd.TimePosition = math.min(timePos, math.max(hd.Length - 0.02, 0)) else hd.TimePosition = timePos end
end)
playSeq(speed, hd)
-- Shadow Wildcat poof particles (EffectCallbacks)
local poofs = SC_POOF[skinAnimName]
if poofs then
for _, pf in ipairs(poofs) do
task.delay(pf.t / (speed > 0 and speed or 1), function()
if hd and hd.IsPlaying then SC_emitPoof(pf.st, pf.at) end
end)
end
end

hr.Stopped:Once(function()
	if replacementTracks[hr] == hd then
		replacementTracks[hr] = nil
		-- explicit stop (unequip/override/death) vs natural end of a shorter base asset:
		-- native skin animations always play to their own end unless the game stops them.
		local explicit = hr.Looped or (hr.Length > 0 and hr.TimePosition < hr.Length * 0.98)
		if explicit or not hd.IsPlaying then
			pcall(function() hd:Stop(0.15) end)
		else
			table.insert(orphanTracks, {hd = hd, name = skinAnimName, bd = bd})
			hd.Stopped:Once(function()
				for idx = #orphanTracks, 1, -1 do
					if orphanTracks[idx].hd == hd then table.remove(orphanTracks, idx) break end
				end
			end)
		end
	end
end)
end


SC_vmAnimators[iv] = {be = be, ew = ew, fs = fs, hv = hv, rep = replacementTracks, isRep = isReplacementTrack}
SC_vmsGlobal = SC_vmsGlobal or {}
SC_vmsGlobal[iv] = SC_vmAnimators[iv]

refreshAnimators[iv] = function()
	if not be or not be.Parent then return end
	for _, hr in ipairs(be:GetPlayingAnimationTracks()) do
		if not isReplacementTrack[hr] then
			SC_unmute(hr)
			if replacementTracks[hr] then
				pcall(function() replacementTracks[hr]:Stop(0.1) end)
				replacementTracks[hr] = nil
				pcall(function() hr:AdjustWeight(1) end)
			end
			task.defer(hv, hr)
		end
	end
end

be.AnimationPlayed:Connect(hv)
for _, hr in ipairs(be:GetPlayingAnimationTracks()) do
task.defer(hv, hr)
end
-- Jeremiah eyelid blink (native _SetupEyelids)
task.spawn(function()
while ew and ew.Parent do
if ai.ActiveSkins[iv] == "Jeremiah" then
local body = ew:FindFirstChild("Body", true)
local lids = body and body:FindFirstChild("Eyelids", true)
if lids then
for _, lid in ipairs(lids:GetChildren()) do
pcall(function() lid.LocalTransparencyModifier = 1 end)
end
local nextBlink = tick() + 0.5 + 3.5 * math.random()
while ew and ew.Parent and ai.ActiveSkins[iv] == "Jeremiah" and lids.Parent do
if tick() >= nextBlink then
nextBlink = tick() + 0.5 + 3.5 * math.random()
for _, lid in ipairs(lids:GetChildren()) do
pcall(function() lid.LocalTransparencyModifier = 0 end)
local ll = lid
task.delay(0.1, function() pcall(function() ll.LocalTransparencyModifier = 1 end) end)
end
end
task.wait(0.05)
end
end
end
task.wait(0.5)
end
end)
end
task.spawn(function()
local ii = workspace:WaitForChild("ViewModels", 15)
if not ii then return end
local dj = ii:WaitForChild("FirstPerson", 10)
if not dj then return end
local function hu(ew)
if not ew:IsA("Model") then return end
local ix = ew.Name:match("^.+ %- (.+) %- .+$")
if ix and ap[ix] then
task.spawn(dt, ew, ix)
end
end
for _, bz in ipairs(dj:GetChildren()) do
hu(bz)
end
dj.ChildAdded:Connect(hu)
end)
-- r51: live reload entrypoint (appended at embed; chunk locals in scope) --
local SC_skinReload = function()
local __ok = pcall(function()
local __old = {}
if type(ai.ActiveSkins) == "table" then for __w, __s in pairs(ai.ActiveSkins) do __old[__w] = __s end end
ai.ActiveSkins = {}
ai.Charms = nil
ai.Wraps = nil
ai.Finishers = nil
eo()
ai.Charms = type(ai.Charms) == "table" and ai.Charms or {}
ai.Wraps = type(ai.Wraps) == "table" and ai.Wraps or {}
ai.Finishers = type(ai.Finishers) == "table" and ai.Finishers or {}
if type(ai.ActiveSkins) == "table" then
for __w, __s in pairs(__old) do if ai.ActiveSkins[__w] ~= __s then pcall(bj, __w, __s, false) end end
for __w, __s in pairs(ai.ActiveSkins) do if type(__w) == "string" and type(__s) == "string" then pcall(bj, __w, __s, true) end end
end
if type(SC_applyCharmAll) == "function" then pcall(SC_applyCharmAll) end
if type(SC_applyWrapAll) == "function" then pcall(SC_applyWrapAll) end
if type(SC_refreshLobbyButtons) == "function" then pcall(SC_refreshLobbyButtons) end
if type(SC_refreshFloating) == "function" then pcall(SC_refreshFloating) end
end)
return __ok
end

-- star executor entrypoints. dtc/phobia still uses __phobia_skin_reload, so
-- both names point at the same reload pass.
do
local hooks = {
__star_skin_reload = SC_skinReload,
__star_skin_save = go,
__star_skin_persist = go,
__phobia_skin_reload = SC_skinReload,
}
local ok, env = pcall(function() return getgenv() end)
if ok and type(env) == "table" then
for name, fn in pairs(hooks) do env[name] = fn end
end
end
-- autosave: catches state written from anywhere (game UI hooks, live reload,
-- future settings) without adding a call at every site, and retries when the
-- local file server was not reachable on the first try.
task.spawn(function()
task.wait(2)
while true do
local ok, sig = pcall(SCV.signature)
if ok and sig ~= SCV.sig then
pcall(go)
end
task.wait(5)
end
end)
