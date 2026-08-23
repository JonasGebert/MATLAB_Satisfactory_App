% STARTUP  Pfade setzen und Voraussetzungen pruefen.
%   Aus der Repo-Wurzel aufrufen:  run('scripts/startup.m')

root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "src"));
addpath(fullfile(root, "tools"));

fprintf("Satisfactory-Planer: Pfade gesetzt (%s)\n", root);

if isempty(which("linprog"))
    warning("satisfactory:startup:noOptimToolbox", ...
        ["Die Optimization Toolbox (linprog) ist nicht verfuegbar. " ...
         "Foerder- und Datenfunktionen laufen, der Ketten-Solver nicht. " ...
         "Siehe docs/adr/0002-lp-solver.md."]);
end

v = version("-release");
if str2double(v(1:4)) < 2021
    warning("satisfactory:startup:oldMatlab", ...
        "MATLAB %s ist aelter als R2021b - uigridlayout und arguments-Bloecke " + ...
        "koennen fehlen.", v);
end

clear root v
