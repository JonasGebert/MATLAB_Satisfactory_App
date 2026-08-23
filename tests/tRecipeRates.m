classdef tRecipeRates < matlab.unittest.TestCase
    % Regressionsschutz fuer die Datenbasis.
    %   Jeder Sollwert hier stammt von der Wiki-Itemseite des jeweiligen Rezepts
    %   (Stand 2026-08-23, siehe _meta in data/recipes.json). Aendert jemand eine
    %   Menge oder Dauer, faellt genau dieser Test - nicht erst der Solver.

    properties
        Db satisfactory.data.Database
    end

    methods (TestClassSetup)
        function loadDb(tc)
            tc.Db = satisfactory.data.Database(satisfactory.data.Database.defaultDataDir());
        end
    end

    methods (Access = private)
        function verifyRates(tc, recipeId, expectedIn, expectedOut)
            % expectedIn/Out: cell {itemId, ratePerMinute; ...}
            r = tc.Db.recipe(recipeId);
            tc.checkSide(r.inputRates(),  expectedIn,  recipeId + " (Eingang)");
            tc.checkSide(r.outputRates(), expectedOut, recipeId + " (Ausgang)");
        end

        function checkSide(tc, actual, expected, label)
            tc.verifyEqual(numel(actual), size(expected, 1), ...
                "Andere Anzahl Positionen als erwartet: " + label);
            for k = 1:size(expected, 1)
                id   = string(expected{k, 1});
                rate = expected{k, 2};
                hit  = actual([actual.item] == id);
                tc.verifyNotEmpty(hit, label + ": Position '" + id + "' fehlt.");
                if ~isempty(hit)
                    tc.verifyEqual(hit(1).rate, rate, "AbsTol", 1e-9, ...
                        label + ": Rate fuer '" + id + "'.");
                end
            end
        end
    end

    methods (Test)
        % --- Barren -------------------------------------------------------
        function ingots(tc)
            tc.verifyRates("iron-ingot",   {"iron-ore", 30},   {"iron-ingot", 30});
            tc.verifyRates("copper-ingot", {"copper-ore", 30}, {"copper-ingot", 30});
            tc.verifyRates("caterium-ingot", {"caterium-ore", 45}, {"caterium-ingot", 15});
            tc.verifyRates("steel-ingot", {"iron-ore", 45; "coal", 45}, {"steel-ingot", 45});
        end

        function pureIngotAlternates(tc)
            % 7 Erz + 4 Wasser -> 13 Barren in 12 s
            tc.verifyRates("alt-pure-iron-ingot", ...
                {"iron-ore", 35; "water", 20}, {"iron-ingot", 65});
            % 6 Erz + 4 Wasser -> 15 Barren in 24 s
            tc.verifyRates("alt-pure-copper-ingot", ...
                {"copper-ore", 15; "water", 10}, {"copper-ingot", 37.5});
            % 2 Barren + 2 Kohle -> 3 Stahlbarren in 3 s
            tc.verifyRates("alt-solid-steel-ingot", ...
                {"iron-ingot", 40; "coal", 40}, {"steel-ingot", 60});
        end

        % --- Grundteile ---------------------------------------------------
        function basicParts(tc)
            tc.verifyRates("iron-plate",   {"iron-ingot", 30},  {"iron-plate", 20});
            tc.verifyRates("iron-rod",     {"iron-ingot", 15},  {"iron-rod", 15});
            tc.verifyRates("screw",        {"iron-rod", 10},    {"screw", 40});
            tc.verifyRates("wire",         {"copper-ingot", 15},{"wire", 30});
            tc.verifyRates("cable",        {"wire", 60},        {"cable", 30});
            tc.verifyRates("copper-sheet", {"copper-ingot", 20},{"copper-sheet", 10});
            tc.verifyRates("concrete",     {"limestone", 45},   {"concrete", 15});
            tc.verifyRates("steel-beam",   {"steel-ingot", 60}, {"steel-beam", 15});
            tc.verifyRates("steel-pipe",   {"steel-ingot", 30}, {"steel-pipe", 20});
            tc.verifyRates("quickwire",    {"caterium-ingot", 12}, {"quickwire", 60});
            tc.verifyRates("silica",       {"raw-quartz", 22.5},{"silica", 37.5});
            tc.verifyRates("quartz-crystal", {"raw-quartz", 37.5}, {"quartz-crystal", 22.5});
        end

        function screwAlternates(tc)
            % Gussschraube: 5 Barren -> 20 Schrauben in 24 s
            tc.verifyRates("alt-cast-screw", {"iron-ingot", 12.5}, {"screw", 50});
            % Stahlschraube: 1 Traeger -> 52 Schrauben in 12 s
            tc.verifyRates("alt-steel-screw", {"steel-beam", 5}, {"screw", 260});
        end

        % --- Baugruppen ---------------------------------------------------
        function assembledParts(tc)
            tc.verifyRates("reinforced-iron-plate", ...
                {"iron-plate", 30; "screw", 60}, {"reinforced-iron-plate", 5});
            tc.verifyRates("rotor", {"iron-rod", 20; "screw", 100}, {"rotor", 4});
            tc.verifyRates("stator", {"steel-pipe", 15; "wire", 40}, {"stator", 5});
            tc.verifyRates("motor", {"rotor", 10; "stator", 10}, {"motor", 5});
            tc.verifyRates("modular-frame", ...
                {"reinforced-iron-plate", 3; "iron-rod", 12}, {"modular-frame", 2});
            tc.verifyRates("encased-industrial-beam", ...
                {"steel-beam", 18; "concrete", 36}, {"encased-industrial-beam", 6});
            tc.verifyRates("circuit-board", ...
                {"copper-sheet", 15; "plastic", 30}, {"circuit-board", 7.5});
        end

        function stitchedIronPlateHasFractionalRate(tc)
            % 10 Platten + 20 Draht -> 3 Rahmen in 32 s = 5.625/min.
            % Solche krummen Raten sind der Grund, warum der Solver reellwertig
            % rechnet und die Gebaeudezahl erst danach ganzzahlig wird.
            tc.verifyRates("alt-stitched-iron-plate", ...
                {"iron-plate", 18.75; "wire", 37.5}, {"reinforced-iron-plate", 5.625});
        end

        % --- Oel und Aluminium, inklusive Nebenprodukte --------------------
        function oilChainWithByproducts(tc)
            tc.verifyRates("plastic", {"crude-oil", 30}, ...
                {"plastic", 20; "heavy-oil-residue", 10});
            tc.verifyRates("rubber", {"crude-oil", 30}, ...
                {"rubber", 20; "heavy-oil-residue", 20});
            tc.verifyRates("fuel", {"crude-oil", 60}, ...
                {"fuel", 40; "polymer-resin", 30});
            tc.verifyRates("residual-fuel", {"heavy-oil-residue", 60}, {"fuel", 40});
        end

        function aluminumChain(tc)
            tc.verifyRates("alumina-solution", {"bauxite", 120; "water", 180}, ...
                {"alumina-solution", 120; "silica", 50});
            % 1 s Taktzeit - der schnellste Zyklus in der Datenbasis
            tc.verifyRates("aluminum-scrap", {"alumina-solution", 240; "coal", 120}, ...
                {"aluminum-scrap", 360; "water", 120});
            tc.verifyRates("aluminum-ingot", {"aluminum-scrap", 90; "silica", 75}, ...
                {"aluminum-ingot", 60});
        end

        % --- Der Zyklus, der einen Rezeptbaum sprengt ---------------------
        function plasticRubberFormAcycle(tc)
            % Recycelter Kunststoff braucht Kautschuk, recycelter Kautschuk braucht
            % Kunststoff. Genau dieser Kreis ist der Grund fuer ADR-0002.
            p = tc.Db.recipe("alt-recycled-plastic");
            r = tc.Db.recipe("alt-recycled-rubber");
            tc.verifyTrue(any([p.inputRates().item] == "rubber"));
            tc.verifyTrue(any([r.inputRates().item] == "plastic"));
            tc.verifyEqual(p.outputRates().rate, 60, "AbsTol", 1e-9);
            tc.verifyEqual(r.outputRates().rate, 60, "AbsTol", 1e-9);
        end

        % --- Datenbasisumfang ---------------------------------------------
        function everyRecipeIsVerified(tc)
            mask = ~[tc.Db.Recipes.Verified];
            % [obj(leer).Id] liefert [] - strjoin darauf wuerde im Diagnosetext
            % fliegen, bevor die Pruefung ueberhaupt laeuft.
            unverified = string.empty(1, 0);
            if any(mask)
                unverified = [tc.Db.Recipes(mask).Id];
            end
            tc.verifyEmpty(unverified, ...
                "Ungeprueftes Rezept in der Datenbasis: " + strjoin(unverified, ", ") + ...
                " - erst gegen das Wiki pruefen, dann verified setzen.");
        end

        function alternatesAreLabelled(tc)
            % Alt-Rezepte tragen das Praefix alt-, Standardrezepte nicht.
            for r = tc.Db.Recipes
                if r.Alternate
                    tc.verifyTrue(startsWith(r.Id, "alt-"), ...
                        "Alt-Rezept ohne alt--Praefix: " + r.Id);
                else
                    tc.verifyFalse(startsWith(r.Id, "alt-"), ...
                        "Standardrezept mit alt--Praefix: " + r.Id);
                end
            end
        end
    end
end
