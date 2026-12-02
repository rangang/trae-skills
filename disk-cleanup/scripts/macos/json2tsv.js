// json2tsv.js - convert the disk-cleanup JSON config to TSV using JXA.
// Always available on macOS via `osascript -l JavaScript`.
ObjC.import('Foundation');

function run(argv) {
    var path = argv[0];
    var data = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null);
    var text = ObjC.unwrap(data);
    var cfg = JSON.parse(text);
    var out = [];
    cfg.targets.forEach(function (t) {
        var paths = t.paths ? t.paths : (t.path ? [t.path] : []);
        var include = '';
        if (t.include) {
            include = Array.isArray(t.include) ? t.include.join(',') : t.include;
        }
        var recurse = t.recurse ? '1' : '0';
        out.push([t.name, t.risk, t.type, paths.join(';'), include, recurse, t.description || ''].join('\t'));
    });
    return out.join('\n');
}
