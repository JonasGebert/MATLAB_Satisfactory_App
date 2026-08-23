classdef tDataIntegrity < matlab.unittest.TestCase
    % Faehrt tools/validateData.m als Test. Bricht die Datenbasis, bricht der Build.

    methods (Test)
        function dataIsConsistent(tc)
            report = validateData();
            tc.verifyTrue(report.ok, ...
                "Datenbasis inkonsistent:" + newline + strjoin(report.problems, newline));
        end

        function unverifiedCountIsVisible(tc)
            % Kein Fehler, nur Sichtbarkeit: ungepruefte Eintraege sollen auffallen.
            report = validateData();
            if report.unverifiedRecipes > 0
                tc.log(matlab.unittest.Verbosity.Terse, ...
                    sprintf("%d Rezepte sind noch nicht gegen das Wiki geprueft.", ...
                    report.unverifiedRecipes));
            end
            tc.verifyGreaterThanOrEqual(report.unverifiedRecipes, 0);
        end
    end
end
