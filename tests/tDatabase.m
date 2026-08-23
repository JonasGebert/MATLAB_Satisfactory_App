classdef tDatabase < matlab.unittest.TestCase
    % Laden und Raten-Umrechnung der kuratierten Datenbasis.

    properties
        Db satisfactory.data.Database
    end

    methods (TestClassSetup)
        function loadDb(tc)
            tc.Db = satisfactory.data.Database(satisfactory.data.Database.defaultDataDir());
        end
    end

    methods (Test)
        function loadsAllFiles(tc)
            tc.verifyGreaterThan(numel(tc.Db.Items), 30);
            tc.verifyGreaterThan(numel(tc.Db.Recipes), 30);
            tc.verifyGreaterThan(numel(tc.Db.Buildings), 10);
            tc.verifyEqual(numel(tc.Db.Belts), 6);
            tc.verifyEqual(numel(tc.Db.Pipes), 2);
        end

        function ratesAreConvertedFromDuration(tc)
            % Eisenbarren: 1 Erz je 2 s = 30/min rein wie raus
            r = tc.Db.recipe("iron-ingot");
            tc.verifyEqual(r.inputRates().rate,  30, "AbsTol", 1e-12);
            tc.verifyEqual(r.outputRates().rate, 30, "AbsTol", 1e-12);
        end

        function cateriumIngotRates(tc)
            % 3 Erz je 4 s = 45/min ein, 1 Barren je 4 s = 15/min aus
            r = tc.Db.recipe("caterium-ingot");
            tc.verifyEqual(r.inputRates().rate,  45, "AbsTol", 1e-12);
            tc.verifyEqual(r.outputRates().rate, 15, "AbsTol", 1e-12);
        end

        function steelIngotIsTwoInputs(tc)
            r = tc.Db.recipe("steel-ingot");
            rates = r.inputRates();
            tc.verifyEqual(numel(rates), 2);
            tc.verifyEqual([rates.rate], [45 45], "AbsTol", 1e-12);
            tc.verifyEqual(r.outputRates().rate, 45, "AbsTol", 1e-12);
        end

        function byproductAppearsInOutputs(tc)
            % Kunststoff liefert schweres Oelrestprodukt als Nebenprodukt mit
            r = tc.Db.recipe("plastic");
            out = r.outputRates();
            tc.verifyEqual(numel(out), 2);
            tc.verifyTrue(any([out.item] == "heavy-oil-residue"));
        end

        function netRatesCancelSharedItems(tc)
            % Aluminiumschrott verbraucht keine, liefert aber Wasser
            r = tc.Db.recipe("aluminum-scrap");
            net = r.netRates();
            water = net([net.item] == "water");
            tc.verifyGreaterThan(water.rate, 0);
        end

        function unknownIdGivesClearError(tc)
            tc.verifyError(@() tc.Db.recipe("gibt-es-nicht"), "satisfactory:data:unknownId");
        end

        function alternatesAreOptIn(tc)
            std = tc.Db.enabledRecipes();
            tc.verifyFalse(any([std.Alternate]));

            withAlt = tc.Db.enabledRecipes("alt-cast-screw");
            tc.verifyTrue(any([withAlt.Id] == "alt-cast-screw"));
        end

        function fluidItemsCarryFluidUnit(tc)
            water = tc.Db.item("water");
            ore   = tc.Db.item("iron-ore");
            tc.verifyEqual(water.unit(), "m^3/min");
            tc.verifyEqual(ore.unit(), "Items/min");
        end
    end
end
