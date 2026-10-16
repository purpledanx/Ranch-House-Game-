// Builds a Studio source patch that preserves existing models and backs up replaced scripts.
const fs = require('node:fs');
const path = require('node:path');
const cp = require('node:child_process');

const root = path.resolve(__dirname, '..');
process.chdir(root);

const changed = cp.execFileSync('git', ['ls-files', '--modified', '--others', '--exclude-standard'], { encoding: 'utf8' });
const files = [...new Set(changed.split(/\r?\n/))].filter(file =>
    file.endsWith('.luau') && fs.existsSync(file) && /^(ServerScriptService|StarterPlayerScripts|StarterCharacterScripts|ReplicatedStorage)\//.test(file)
);

function target(file) {
    const pieces = file.split('/');
    const filename = pieces.pop();
    const kind = /\.(server|legacy)\.luau$/.test(filename) ? 'Script'
        : /\.(client|local)\.luau$/.test(filename) ? 'LocalScript' : 'ModuleScript';
    const name = filename.replace(/\.(server|legacy|client|local)\.luau$/, '').replace(/\.luau$/, '');

    if (name !== 'init') {
        pieces.push(name);
    }
    if (pieces[0] === 'StarterPlayerScripts' || pieces[0] === 'StarterCharacterScripts') {
        pieces.unshift('StarterPlayer');
    }

    return { path: pieces.join('/'), kind };
}

const installer = `-- Applies the investigation source patch in edit mode and preserves existing asset children.
return function()
    assert(not game:GetService("RunService"):IsRunning(), "Stop the playtest before applying this patch")
    local ServerStorage = game:GetService("ServerStorage")
    local backup = Instance.new("Folder")
    backup.Name = "InvestigationBackup_" .. tostring(os.time())
    backup.Parent = ServerStorage
    local entries = script.Parent.Files:GetChildren()

    table.sort(entries, function(a, b)
        local left = string.split(a.TargetPath.Value, "/")
        local right = string.split(b.TargetPath.Value, "/")
        if #left == #right then
            return a.TargetPath.Value < b.TargetPath.Value
        end
        return #left < #right
    end)

    for _, entry in ipairs(entries) do
        local segments = string.split(entry.TargetPath.Value, "/")
        local parent = game:GetService(segments[1])

        for index = 2, #segments - 1 do
            local child = parent:FindFirstChild(segments[index])
            if not child then
                child = Instance.new("Folder")
                child.Name = segments[index]
                child.Parent = parent
            end
            parent = child
        end

        local name = segments[#segments]
        local className = entry.TargetClass.Value
        local existing = parent:FindFirstChild(name)

        if existing and existing:IsA("LuaSourceContainer") then
            local saved = Instance.new("ModuleScript")
            saved.Name = entry.Name
            saved.Source = existing.Source
            local location = Instance.new("StringValue", saved)
            location.Name = "TargetPath"
            location.Value = entry.TargetPath.Value
            saved.Parent = backup
        end

        if existing and existing.ClassName ~= className then
            local replacement = Instance.new(className)
            replacement.Name = name
            for _, child in ipairs(existing:GetChildren()) do
                child.Parent = replacement
            end
            existing.Parent = backup
            replacement.Parent = parent
            existing = replacement
        end

        if not existing then
            existing = Instance.new(className)
            existing.Name = name
            existing.Parent = parent
        end

        existing.Source = entry.Source
    end

    local equipment = game:GetService("ServerScriptService"):FindFirstChild("EquipmentSystem")
    if equipment then
        local oldService = equipment:FindFirstChild("EquipmentService")
        if oldService then oldService.Parent = backup end
        local classes = equipment:FindFirstChild("Classes")
        if classes then
            for _, name in ipairs({ "Detector", "Utility", "Protection", "SpiritBox", "CursedObject" }) do
                local old = classes:FindFirstChild(name)
                if old then
                    old.Name = "RetiredToolClass_" .. name
                    old.Parent = backup
                end
            end
        end
    end

    local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
    local oldMover = playerScripts and playerScripts:FindFirstChild("GhostMover")
    if oldMover and oldMover:IsA("BaseScript") then
        oldMover.Enabled = false
    end

    local voice = game:GetService("VoiceChatService")
    local ok, message = pcall(function()
        voice.UseAudioApi = Enum.AudioApiRollout.Enabled
        voice.EnableDefaultVoice = false
        game:GetService("SoundService").DefaultListenerLocation = Enum.ListenerLocation.Camera
    end)
    if not ok then
        warn("Set the voice properties manually in Studio: " .. tostring(message))
    end

    print("Applied " .. tostring(#entries) .. " scripts. Previous sources: " .. backup:GetFullName())
    print("Enable microphone access in Experience Settings, then playtest the green entrance door and truck keyboard.")
end
`;

const escape = text => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const cdata = text => '<![CDATA[' + text.replaceAll(']]>', ']]]]><![CDATA[>') + ']]>';
const stringValue = (name, value) => `<Item class="StringValue"><Properties><string name="Name">${escape(name)}</string><string name="Value">${escape(value)}</string></Properties></Item>`;

let xml = '<roblox version="4"><Item class="Folder"><Properties><string name="Name">InvestigationPatch</string></Properties>';
xml += '<Item class="Folder"><Properties><string name="Name">Files</string></Properties>';

for (const file of files) {
    const destination = target(file);
    xml += `<Item class="ModuleScript"><Properties><string name="Name">${escape(destination.path.replaceAll('/', '.'))}</string><ProtectedString name="Source">${cdata(fs.readFileSync(file, 'utf8'))}</ProtectedString></Properties>`;
    xml += stringValue('TargetPath', destination.path) + stringValue('TargetClass', destination.kind) + '</Item>';
}

xml += '</Item><Item class="ModuleScript"><Properties><string name="Name">Apply</string>';
xml += `<ProtectedString name="Source">${cdata(installer)}</ProtectedString></Properties></Item></Item></roblox>`;

fs.mkdirSync('artifacts', { recursive: true });
fs.mkdirSync('.tools', { recursive: true });
fs.writeFileSync('artifacts/InvestigationPatch.rbxmx', xml);
fs.writeFileSync('.tools/ApplyInvestigation.luau', installer);
fs.writeFileSync('artifacts/InvestigationManifest.json', JSON.stringify(files.map(file => ({ file, ...target(file) })), null, 4));
console.log(`Packaged ${files.length} scripts into artifacts/InvestigationPatch.rbxmx`);
