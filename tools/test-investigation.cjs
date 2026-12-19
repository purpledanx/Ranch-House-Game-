// Runs the investigation regression suite with lightweight engine substitutes.
const fs = require('node:fs');
const path = require('node:path');
const cp = require('node:child_process');
const root = path.resolve(__dirname, '..');
process.chdir(root);
const paths = {
    Config: 'ServerScriptService/GhostSystem/Config.luau',
    ContractRules: 'ServerScriptService/GhostSystem/ContractRules.luau',
    HuntRules: 'ServerScriptService/GhostSystem/HuntRules.luau',
    GhostDefinitions: 'ServerScriptService/GhostSystem/GhostDefinitions.luau',
    GhostMovement: 'ServerScriptService/GhostSystem/GhostMovement.luau',
    GhostPerception: 'ServerScriptService/GhostSystem/GhostPerception.luau',
    GhostHunt: 'ServerScriptService/GhostSystem/GhostHunt.luau',
    Ghost: 'ServerScriptService/GhostSystem/Ghost.luau',
    Charges: 'ServerScriptService/EquipmentSystem/Components/Charges.luau',
    Power: 'ServerScriptService/EquipmentSystem/Components/Power.luau',
    SpiritBox: 'ServerScriptService/EquipmentSystem/Tools/SpiritBox.luau',
    EquipmentDefinitions: 'ServerScriptService/EquipmentSystem/EquipmentDefinitions.luau',
    InventoryService: 'ServerScriptService/PlayerSystem/InventoryService.luau',
    EvidenceService: 'ServerScriptService/WorldSystem/EvidenceService.luau',
    TruckService: 'ServerScriptService/WorldSystem/TruckService.luau',
};
let bundle = `local factories, cache = {}, {}
local function import(name)
    if not cache[name] then cache[name] = assert(factories[name], name)() end
    return cache[name]
end
local game = { GetService = function() return {} end }
factories.Network = function() return { FireClient = function() end } end
local vectorMeta = {}
local Vector3 = {}
function Vector3.new(x,y,z) return setmetatable({X=x,Y=y,Z=z},vectorMeta) end
vectorMeta.__sub = function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vectorMeta.__index = function(a,k) if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end end
`;
for (const [name, file] of Object.entries(paths)) {
    const source = fs.readFileSync(file, 'utf8')
        .replace(/require\(script(?:\.[A-Za-z_][A-Za-z_0-9]*)*\.([A-Za-z_][A-Za-z_0-9]*)\)/g, (_, dependency) => `import("${dependency}")`)
        .replace('require(game.ReplicatedStorage.Modules.Util.Network)', 'import("Network")');
    bundle += `\nfactories["${name}"] = function()\n${source}\nend\n`;
}
bundle += '\n' + fs.readFileSync('tests/investigation.spec.luau', 'utf8');
fs.mkdirSync('.tools', { recursive: true });
const target = '.tools/investigation-tests.luau';
fs.writeFileSync(target, bundle);
const result = cp.spawnSync('luau', [target], { encoding: 'utf8' });
process.stdout.write(result.stdout || '');
process.stderr.write(result.stderr || '');
process.exitCode = result.status ?? 1;
