classdef LpSolver
    % LPSOLVER  Loest das aufgebaute LP mit linprog.
    %   Setzt die Optimization Toolbox voraus - siehe docs/adr/0002-lp-solver.md.

    methods (Static)
        function tf = isAvailable()
            % ISAVAILABLE  Prueft, ob linprog erreichbar ist.
            tf = ~isempty(which("linprog"));
        end

        function res = solve(problem) %#ok<STOUT,INUSD>
            % SOLVE  Ruft linprog und uebersetzt exitflag in verstaendliche Fehler.
            %   exitflag  1  Loesung gefunden
            %            -2  unzulaessig  -> meist fehlendes Rezept oder zu enge Node-Grenze
            %            -3  unbeschraenkt -> fehlende Senkenbeschraenkung
            % TODO(M2)
            error("satisfactory:solve:notImplemented", ...
                "LpSolver.solve ist noch nicht implementiert (M2).");
        end
    end
end
