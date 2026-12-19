// Runs template, direct pickup/drop, and per-tool module regressions without Studio.
const fs = require('node:fs');
const path = require('node:path');
const cp = require('node:child_process');
process.chdir(path.resolve(__dirname, '..'));
const base = 'ServerScriptService/EquipmentSystem/';
const read = file => fs.readFileSync(file, 'utf8');
const wrap = (name, source) => 'local ' + name + ' = (function()\n' + source + '\nend)()\n';
let bundle = wrap('definitions', read(base + 'EquipmentDefinitions.luau'))
    + wrap('display', read('ReplicatedStorage/Shared/EquipmentDisplayData.luau'));
const factory = read(base + 'TemplateFactory.luau')
    .replace('require(game.ReplicatedStorage.Shared.EquipmentDisplayData).Aliases', 'display.Aliases')
    .replace('require(script.Parent.EquipmentDefinitions)', 'definitions');
bundle += read('tests/equipment-templates.spec.luau').replace('-- FACTORY', wrap('factory', factory));
let modules = wrap('Charges', read(base + 'Components/Charges.luau')) + wrap('Power', read(base + 'Components/Power.luau'));
modules += wrap('setLights', read('ReplicatedStorage/Shared/EquipmentLights.luau'));
modules += 'local toolModules = {}\n';
for (const file of fs.readdirSync(base + 'Tools')) {
    const id = file.replace('.luau', '');
    modules += 'toolModules["' + id + '"] = (function()\n' + read(base + 'Tools/' + file) + '\nend)()\n';
}
const replacements = {
    'require(game.ReplicatedStorage.Shared.EquipmentLights)': 'setLights',
    'require(script.Parent.TemplateFactory)': 'factory',
    'require(script.Parent.EquipmentDefinitions)': 'definitions',
    'require(script.Parent.Equipment)': 'State',
    'require(script.Parent.ToolInteractions)': 'Interactions',
    'require(script.Parent.Pickup)': 'Pickup',
    'require(script.Parent.Components.Placement)': '{}',
    'require(script.Parent.Components.Charges)': 'Charges',
    'require(script.Parent.Components.Power)': 'Power',
    'require(script.Parent.Tools[definition.Id])': 'toolModules[definition.Id]',
    'require(game.ReplicatedStorage.Shared.EquipmentDisplayData)': 'display',
};
for (const [name, file] of [['State', 'Equipment'], ['Interactions', 'ToolInteractions'], ['Pickup', 'Pickup'], ['ToolRuntime', 'ToolRuntime']]) {
    let source = read(base + file + '.luau');
    for (const [from, to] of Object.entries(replacements)) source = source.replaceAll(from, to);
    modules += wrap(name, source);
}
bundle += read('tests/pickup.spec.luau').replace('-- MODULES', modules);
fs.mkdirSync('.tools', { recursive: true });
fs.writeFileSync('.tools/equipment-tests.luau', bundle);
const result = cp.spawnSync('luau', ['.tools/equipment-tests.luau'], { encoding: 'utf8' });
process.stdout.write(result.stdout || '');
process.stderr.write(result.stderr || '');
process.exitCode = result.status ?? 1;
