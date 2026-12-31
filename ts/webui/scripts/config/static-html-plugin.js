'use strict';

const fs = require('node:fs');
const { Compilation, sources } = require('webpack');

function render(template, files) {
    if (template.split('</head>').length !== 2 || template.split('</body>').length !== 2) {
        throw new Error('Expected exactly one head and body closing tag');
    }
    const styles = [];
    const scripts = [];
    for (const file of new Set(files)) {
        if (typeof file !== 'string' || !/^[A-Za-z0-9_~.-]+(?:\/[A-Za-z0-9_~.-]+)*$/.test(file)
            || file.split('/').some(part => part === '.' || part === '..')) {
            throw new Error('Unsafe entrypoint asset name');
        }
        if (file.endsWith('.css')) {
            styles.push('<link rel="stylesheet" href="./' + file + '">');
        } else if (file.endsWith('.js')) {
            scripts.push('<script defer src="./' + file + '"></script>');
        } else {
            throw new Error('Unexpected entrypoint asset type: ' + file);
        }
    }
    if (!scripts.length) {
        throw new Error('Missing JavaScript entrypoint');
    }
    return template.replaceAll('%PUBLIC_URL%', '.')
        .replace('</head>', styles.join('\n') + '\n</head>')
        .replace('</body>', scripts.join('\n') + '\n</body>');
}

class StaticHtmlPlugin {
    constructor(template) {
        this.template = template;
    }

    apply(compiler) {
        compiler.hooks.thisCompilation.tap('StaticHtmlPlugin', compilation => {
            compilation.fileDependencies.add(this.template);
            compilation.hooks.processAssets.tap({
                name: 'StaticHtmlPlugin',
                stage: Compilation.PROCESS_ASSETS_STAGE_OPTIMIZE_INLINE
            }, () => {
                const files = [...compilation.entrypoints.values()].flatMap(entry => entry.getFiles());
                for (const file of files) {
                    if (!compilation.getAsset(file)) {
                        throw new Error('Entrypoint asset missing: ' + file);
                    }
                }
                const template = fs.readFileSync(this.template, 'utf8');
                if (compilation.getAsset('index.html')) {
                    throw new Error('Duplicate index.html output');
                }
                compilation.emitAsset('index.html', new sources.RawSource(render(template, files)));
            });
        });
    }
}
module.exports = StaticHtmlPlugin;
module.exports.render = render;
