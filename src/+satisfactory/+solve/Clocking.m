classdef Clocking
    % CLOCKING  Nachbearbeitung: reellwertige Maschinen-Aequivalente zu echten
    %   Gebaeuden mit Takt.
    %
    %   Somersloops sind hier bereits entschieden - sie stecken als eigene
    %   Spalten im LP, siehe docs/adr/0003-takt-ausserhalb-des-lp.md. Dieser
    %   Schritt zaehlt nur nach, wie viele nach dem Aufrunden tatsaechlich
    %   verbaut werden.

    methods (Static)
        function result = apply(db, result, options)
            % APPLY  Ersetzt gebrochene Maschinenzahlen durch ganze Gebaeude mit Takt.
            %   Die Leistung wird dabei neu berechnet - Untertakten spart
            %   ueberproportional, das Ergebnis liegt also unter dem des LP.
            arguments
                db satisfactory.data.Database
                result (1,1) satisfactory.solve.SolveResult
                options.Strategy (1,1) string ...
                    {mustBeMember(options.Strategy, ["even" "fullPlusRemainder" "minBuildings"])} = "even"
            end

            minClock = satisfactory.model.Constants.MIN_CLOCK_PERCENT;
            maxBelt  = max([db.Belts.itemsPerMinute]);
            groups = struct("buildingId", {}, "recipeId", {}, "count", {}, ...
                            "clockPercent", {}, "sloops", {});
            totalPower = 0;
            sloopsBuilt = 0;

            for k = 1:numel(result.Buildings)
                entry = result.Buildings(k);
                bld   = db.building(entry.buildingId);
                rec   = db.recipe(entry.recipeId);
                base  = bld.nominalPowerMW();
                amp   = satisfactory.model.Somersloop.outputFactor(entry.sloops, bld.SomersloopSlots);
                parts = satisfactory.model.ClockSpeed.distribute(entry.count, options.Strategy);

                for j = 1:numel(parts)
                    clock = parts(j).clockPercent;
                    groups(end+1) = struct( ...
                        "buildingId",   entry.buildingId, ...
                        "recipeId",     entry.recipeId, ...
                        "count",        parts(j).count, ...
                        "clockPercent", clock, ...
                        "sloops",       entry.sloops); %#ok<AGROW>

                    sloopsBuilt = sloopsBuilt + parts(j).count * entry.sloops;

                    if clock < minClock
                        result = result.addWarning(sprintf( ...
                            "%s bei %.4g %% Takt - unter %d %% laesst sich nichts einstellen. Zielrate erhoehen oder Strategie wechseln.", ...
                            entry.recipeId, clock, minClock));
                        clock = minClock;
                    end

                    totalPower = totalPower + parts(j).count * amp^2 * ...
                        satisfactory.model.ClockSpeed.power(base, clock);

                    % Bandengpass: ein Gebaeude hat einen Ausgang.
                    perMachine = satisfactory.solve.Clocking.primaryOutputRate(rec, amp, clock);
                    it = db.item(rec.primaryOutput());
                    if it.Form == "solid" && perMachine > maxBelt
                        result = result.addWarning(sprintf( ...
                            "%s liefert %.4g Items/min je Gebaeude - mehr als das schnellste Band (%d/min) traegt.", ...
                            rec.NameDe, perMachine, maxBelt));
                    end
                end
            end

            result.Buildings      = reshape(groups, 1, []);
            result.TotalPowerMW   = totalPower;
            result.SomersloopsUsed = sloopsBuilt;

            if result.SomersloopBudget > 0 && sloopsBuilt > result.SomersloopBudget + 1e-9
                result = result.addWarning(sprintf( ...
                    "Nach dem Aufrunden auf ganze Gebaeude stecken %g Somersloops in der Anlage, geplant waren hoechstens %g. Ein Sloop ist unteilbar, das LP rechnet aber mit Teilmaschinen.", ...
                    sloopsBuilt, result.SomersloopBudget));
            end
        end
    end

    methods (Static, Access = private)
        function r = primaryOutputRate(recipe, amp, clockPercent)
            out = recipe.outputRates();
            r = out(1).rate * amp * clockPercent / 100;
        end
    end
end
