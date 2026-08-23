function s = readJson(path)
% READJSON  Liest eine UTF-8-JSON-Datei und liefert eine MATLAB-Struktur.
%   Einziger Ort im Projekt, der JSON von der Platte liest.
arguments
    path (1,1) string
end
if ~isfile(path)
    error("satisfactory:util:missingFile", "Datei nicht gefunden: %s", path);
end
txt = fileread(path);
try
    s = jsondecode(txt);
catch err
    error("satisfactory:util:badJson", "%s ist kein gueltiges JSON: %s", ...
        path, err.message);
end
end
