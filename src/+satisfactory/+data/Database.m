classdef Database < handle
    % DATABASE  Laedt und cached die kuratierten Spieldaten aus data/*.json.
    %   Einstiegspunkt fuer alles, was Spielwerte braucht. Kein anderer Code
    %   liest JSON-Dateien.
    %
    %   db = satisfactory.data.Database.instance();
    %   r  = db.recipe("iron-ingot");
    %   b  = db.building("smelter");

    properties (SetAccess = private)
        Items      (1,:) satisfactory.data.Item
        Buildings  (1,:) satisfactory.data.Building
        Recipes    (1,:) satisfactory.data.Recipe
        Resources  (1,:) satisfactory.data.ResourceNode
        Belts      (1,:) struct
        Pipes      (1,:) struct
        Miners     (1,:) struct   % building, baseRatePerMinute
        FluidExtractors (1,:) struct
        Clock      (1,1) struct
        DataDir    (1,1) string
    end

    methods (Static)
        function db = instance(dataDir)
            % INSTANCE  Singleton. Zweiter Aufruf mit anderem Pfad laedt neu.
            arguments
                dataDir (1,1) string = satisfactory.data.Database.defaultDataDir()
            end
            persistent cached
            if isempty(cached) || ~isvalid(cached) || cached.DataDir ~= dataDir
                cached = satisfactory.data.Database(dataDir);
            end
            db = cached;
        end

        function d = defaultDataDir()
            here = fileparts(mfilename("fullpath"));            % .../src/+satisfactory/+data
            root = fileparts(fileparts(fileparts(here)));        % Repo-Wurzel
            d = string(fullfile(root, "data"));
        end
    end

    methods
        function obj = Database(dataDir)
            arguments
                dataDir (1,1) string
            end
            obj.DataDir = dataDir;
            obj.loadAll();
        end

        function it = item(obj, id)
            it = obj.lookup(obj.Items, id, "Item");
        end

        function b = building(obj, id)
            b = obj.lookup(obj.Buildings, id, "Building");
        end

        function r = recipe(obj, id)
            r = obj.lookup(obj.Recipes, id, "Recipe");
        end

        function rs = recipesProducing(obj, itemId)
            % RECIPESPRODUCING  Alle Rezepte, die itemId als Ausgabe haben.
            arguments
                obj
                itemId (1,1) string
            end
            % string({...}) statt [...]: jsondecode liefert char, und [c1.item, c2.item]
            % wuerde zwei Namen zu einem langen char verkleben statt sie zu vergleichen.
            keep = arrayfun(@(r) any(string({r.Outputs.item}) == itemId), obj.Recipes);
            rs = obj.Recipes(keep);
        end

        function r = resource(obj, id)
            r = obj.lookup(obj.Resources, id, "Ressource");
        end

        function tf = isRaw(obj, id)
            arguments
                obj
                id (1,1) string
            end
            tf = any([obj.Resources.Id] == id);
        end

        function m = miner(obj, buildingId)
            % MINER  Grunddaten einer Miner-Stufe aus resources.json.
            arguments
                obj
                buildingId (1,1) string
            end
            idx = find(string({obj.Miners.building}) == buildingId, 1);
            if isempty(idx)
                error("satisfactory:data:unknownId", ...
                    "Miner '%s' steht nicht in der Datenbasis.", buildingId);
            end
            m = obj.Miners(idx);
        end

        function rs = enabledRecipes(obj, allowedAlternates)
            % ENABLEDRECIPES  Standardrezepte plus die freigeschalteten Alt-Rezepte.
            %   Die Datenbasis filtert nie selbst - der Aufrufer entscheidet.
            arguments
                obj
                allowedAlternates (1,:) string = string.empty
            end
            isStd = ~[obj.Recipes.Alternate];
            isOn  = ismember([obj.Recipes.Id], allowedAlternates);
            rs = obj.Recipes(isStd | isOn);
        end
    end

    methods (Access = private)
        function loadAll(obj)
            raw = @(f) satisfactory.util.readJson(fullfile(obj.DataDir, f));

            j = raw("items.json");
            obj.Items = arrayfun(@satisfactory.data.Item.fromStruct, ...
                satisfactory.util.toStructArray(j.items));

            j = raw("buildings.json");
            obj.Buildings = arrayfun(@satisfactory.data.Building.fromStruct, ...
                satisfactory.util.toStructArray(j.buildings));

            j = raw("recipes.json");
            obj.Recipes = arrayfun(@satisfactory.data.Recipe.fromStruct, ...
                satisfactory.util.toStructArray(j.recipes));

            j = raw("resources.json");
            obj.Resources = arrayfun(@satisfactory.data.ResourceNode.fromStruct, ...
                satisfactory.util.toStructArray(j.resources));
            obj.Clock = j.clock;
            obj.Miners = satisfactory.util.toStructArray(j.miners);
            obj.FluidExtractors = satisfactory.util.toStructArray(j.fluidExtractors);

            j = raw("logistics.json");
            obj.Belts = satisfactory.util.toStructArray(j.belts);
            obj.Pipes = satisfactory.util.toStructArray(j.pipes);
        end

        function x = lookup(~, collection, id, what)
            idx = find([collection.Id] == string(id), 1);
            if isempty(idx)
                error("satisfactory:data:unknownId", ...
                    "%s '%s' steht nicht in der Datenbasis.", what, id);
            end
            x = collection(idx);
        end
    end
end
