// Formats project Lua/Luau sources with tabs and blank lines before named functions.
const fs = require('node:fs');
const path = require('node:path');
const cp = require('node:child_process');
const root = path.resolve(__dirname, '..');
process.chdir(root);

// Mask literals and comments so their contents never receive whitespace edits.
function codeMask(source) {
    return source.replace(
        /--\[(=*)\[[\s\S]*?\]\1\]|\[(=*)\[[\s\S]*?\]\2\]|--[^\n]*|"(?:\\[\s\S]|[^"\\])*"|'(?:\\[\s\S]|[^'\\])*'|`(?:\\[\s\S]|[^`\\])*`/g,
        text => text.replace(/[^\n]/g, ' ')
    );
}

const files = cp.execFileSync('rg', ['--files', '-g', '*.luau', '-g', '*.lua'], { encoding: 'utf8' })
    .trim().split(/\r?\n/).filter(Boolean);

for (const file of files) {
    const source = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
    const lines = source.split('\n');
    const masked = codeMask(source).split('\n');
    const output = [];
    for (let index = 0; index < lines.length; index++) {
        const declaration = /^\s*(?:(?:local\s+)?function\s+[\w.:]+\s*\(|(?:local\s+)?[\w.:]+\s*=\s*function\s*\()/.test(masked[index]);
        if (declaration && output.length && output[output.length - 1].trim()) {
            // Keep documentation comments attached to the function they describe.
            let insertAt = output.length;
            while (insertAt > 0 && /^\s*--/.test(output[insertAt - 1])) insertAt--;
            if (insertAt > 0 && output[insertAt - 1].trim()) output.splice(insertAt, 0, '');
        }
        output.push(lines[index]);
    }
    const formatted = output.join('\n');
    const result = cp.spawnSync(path.join(root, '.tools', 'stylua', 'stylua.exe'),
        ['--syntax', 'Luau', '--verify', '--stdin-filepath', file, '-'],
        { input: formatted, encoding: 'utf8' });
    if (result.status === 0) {
        fs.writeFileSync(file, result.stdout);
    } else if (result.stderr.includes('Output AST may be different')) {
        // Keep the original tokens when StyLua cannot verify its rewrite.
        const maskLines = codeMask(formatted).split('\n');
        const indented = formatted.split('\n').map((line, index) => {
            const indent = line.match(/^[ \t]*/)[0];
            if (!maskLines[index].slice(indent.length).trim()) return line;
            return indent.replace(/ {4}/g, '\t') + line.slice(indent.length);
        }).join('\n');
        fs.writeFileSync(file, indented.replace(/\r?\n/g, '\r\n'));
        console.log('Preserved tokens; applied whitespace only: ' + file);
    } else {
        throw new Error(file + ': ' + (result.stderr || result.error || 'Formatting failed'));
    }
}

console.log(`Formatted ${files.length} scripts with tabs and spacing before functions.`);
