function report = validateData(dataDir)
% VALIDATEDATA  Prueft die JSON-Datenbasis auf Konsistenz.
%   Regeln siehe docs/DATA_SCHEMA.md#validierung.
%   Ohne Ausgabeargument wirft die Funktion bei Fehlern; mit Ausgabeargument
%   liefert sie den Bericht und wirft nicht.
arguments
    dataDir (1,1) string = satisfactory.data.Database.defaultDataDir()
end

problems = string.empty;
db = satisfactory.data.Database(dataDir);

itemIds     = [db.Items.Id];
buildingIds = [db.Buildings.Id];
recipeIds   = [db.Recipes.Id];

% 1 - IDs eindeutig
problems = [problems, checkUnique(itemIds,     "items.json")];
problems = [problems, checkUnique(buildingIds, "buildings.json")];
problems = [problems, checkUnique(recipeIds,   "recipes.json")];

for r = db.Recipes
    % 2 - Item-Referenzen
    refs = [string({r.Inputs.item}), string({r.Outputs.item})];
    missing = setdiff(refs, itemIds);
    for m = missing
        problems(end+1) = sprintf("Rezept '%s' verweist auf unbekanntes Item '%s'.", r.Id, m); %#ok<AGROW>
    end

    % 3 - Gebaeude-Referenz
    if ~ismember(r.BuildingId, buildingIds)
        problems(end+1) = sprintf("Rezept '%s' verweist auf unbekanntes Gebaeude '%s'.", r.Id, r.BuildingId); %#ok<AGROW>
        continue
    end

    % 4 - Portzahl reicht fuer die Zutaten
    b = db.building(r.BuildingId);
    % Bewusst als Schleife: db.item(...).Form kettet einen Methodenaufruf mit
    % einem Property-Zugriff, was nicht in allen MATLAB-Versionen erlaubt ist.
    nSolid = 0;
    nFluid = 0;
    for k = 1:numel(r.Inputs)
        it = db.item(string(r.Inputs(k).item));
        if it.Form == "solid"
            nSolid = nSolid + 1;
        else
            nFluid = nFluid + 1;
        end
    end
    if nSolid > b.Ports.beltIn
        problems(end+1) = sprintf("Rezept '%s': %d feste Zutaten, '%s' hat nur %d Bandeingaenge.", ...
            r.Id, nSolid, b.Id, b.Ports.beltIn); %#ok<AGROW>
    end
    if nFluid > b.Ports.pipeIn
        problems(end+1) = sprintf("Rezept '%s': %d fluessige Zutaten, '%s' hat nur %d Rohreingaenge.", ...
            r.Id, nFluid, b.Id, b.Ports.pipeIn); %#ok<AGROW>
    end

    % 5 - plausible Mengen
    if r.DurationSec <= 0
        problems(end+1) = sprintf("Rezept '%s' hat durationSec <= 0.", r.Id); %#ok<AGROW>
    end
    amounts = [[r.Inputs.amount], [r.Outputs.amount]];
    if any(amounts <= 0)
        problems(end+1) = sprintf("Rezept '%s' hat eine Menge <= 0.", r.Id); %#ok<AGROW>
    end
end

% 6 - Ressourcen sind Rohstoff-Items
for res = db.Resources
    if ~ismember(res.Id, itemIds)
        problems(end+1) = sprintf("Ressource '%s' fehlt in items.json.", res.Id); %#ok<AGROW>
        continue
    end
    resItem = db.item(res.Id);
    if resItem.Category ~= "raw"
        problems(end+1) = sprintf("Ressource '%s' ist in items.json nicht als 'raw' gefuehrt.", res.Id); %#ok<AGROW>
    end
end

% 7 - jedes Item ist herstellbar oder Rohstoff
producible = [db.Resources.Id];
for r = db.Recipes
    producible = [producible, string({r.Outputs.item})]; %#ok<AGROW>
end
producible = unique(producible);

for r = db.Recipes
    needed = unique(string({r.Inputs.item}));
    orphan = setdiff(needed, producible);
    for o = orphan
        problems(end+1) = sprintf( ...
            "Item '%s' wird in Rezept '%s' gebraucht, aber von keinem Rezept hergestellt und ist kein Rohstoff.", ...
            o, r.Id); %#ok<AGROW>
    end
end

problems = unique(problems, "stable");
% problems muss in geschweifte Klammern: struct("f", <1xN>) baut sonst ein
% struct-ARRAY der Laenge N - und bei leerem problems ein 0x0-struct ohne .ok.
report = struct("problems", {problems}, "ok", isempty(problems), ...
    "unverifiedRecipes", sum(~[db.Recipes.Verified]), ...
    "unverifiedItems",   sum(~[db.Items.Verified]));

if nargout == 0
    if report.ok
        fprintf("Datenbasis in Ordnung. Ungeprueft: %d Rezepte, %d Items.\n", ...
            report.unverifiedRecipes, report.unverifiedItems);
        clear report
    else
        error("satisfactory:data:invalid", "%d Problem(e):\n  %s", ...
            numel(problems), strjoin(problems, newline + "  "));
    end
end
end

function p = checkUnique(ids, file)
p = string.empty;
[u, ~, idx] = unique(ids);
counts = accumarray(idx(:), 1);
dup = u(counts > 1);
for d = dup
    p(end+1) = sprintf("Doppelte ID '%s' in %s.", d, file); %#ok<AGROW>
end
end
