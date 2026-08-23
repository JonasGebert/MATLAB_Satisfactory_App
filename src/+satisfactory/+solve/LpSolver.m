classdef LpSolver
    % LPSOLVER  Loest das aufgebaute LP mit linprog.
    %   Setzt die Optimization Toolbox voraus - siehe docs/adr/0002-lp-solver.md.

    methods (Static)
        function tf = isAvailable()
            % ISAVAILABLE  Prueft, ob linprog erreichbar ist.
            tf = ~isempty(which("linprog"));
        end

        function res = solve(problem)
            % SOLVE  Ruft linprog und uebersetzt exitflag in verstaendliche Fehler.
            %   Rueckgabe: struct mit machines, extraction, sinks, objectiveValue.
            arguments
                problem (1,1) struct
            end

            if ~satisfactory.solve.LpSolver.isAvailable()
                error("satisfactory:solve:noOptimizationToolbox", ...
                    "linprog nicht gefunden. Der Ketten-Solver braucht die " + ...
                    "Optimization Toolbox - siehe docs/adr/0002-lp-solver.md.");
            end

            opts = optimoptions("linprog", "Display", "off");
            [z, fval, exitflag] = linprog(problem.f, problem.A, problem.b, ...
                problem.Aeq, problem.beq, problem.lb, problem.ub, opts);

            satisfactory.solve.LpSolver.checkExitflag(exitflag, problem);

            nC   = problem.nColumns;
            nRaw = problem.nRaw;
            res = struct( ...
                "machines",       z(1:nC), ...
                "extraction",     z(nC + (1:nRaw)), ...
                "sinks",          z(nC + nRaw + 1:end), ...
                "somersloopsUsed", sum(problem.columnSloops(:) .* z(1:nC)), ...
                "objectiveValue", fval, ...
                "exitflag",       exitflag);
        end
    end

    methods (Static, Access = private)
        function checkExitflag(exitflag, problem)
            switch exitflag
                case 1
                    return
                case 0
                    error("satisfactory:solve:iterationLimit", ...
                        "linprog hat das Iterationslimit erreicht, ohne zu konvergieren.");
                case -2
                    error("satisfactory:solve:infeasible", ...
                        "Keine zulaessige Loesung. Typische Ursachen: ein " + ...
                        "benoetigtes Rezept ist nicht freigeschaltet, oder eine " + ...
                        "Node-Obergrenze reicht fuer die Zielrate nicht aus. " + ...
                        "(%d Spalten, %d Rohstoffe im Problem.)", ...
                        problem.nColumns, problem.nRaw);
                case -3
                    error("satisfactory:solve:unbounded", ...
                        "Das Problem ist unbeschraenkt. Das heisst, ein Rezeptkreis " + ...
                        "erzeugt Material aus dem Nichts - ein Datenfehler, kein " + ...
                        "Nutzerfehler. tools/validateData.m laufen lassen.");
                otherwise
                    error("satisfactory:solve:failed", ...
                        "linprog ist mit exitflag %d abgebrochen.", exitflag);
            end
        end
    end
end
